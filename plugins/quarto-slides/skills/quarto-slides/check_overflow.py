#!/usr/bin/env python3
"""Detect RevealJS slides whose content overflows the configured slide size
or whose images/diagrams are not displayed.

Drives a headless Chrome instance via the Chrome DevTools Protocol (no
Selenium/Playwright dependency beyond `websocket-client` + `requests`).
For each rendered <chapter>.html in a slides directory it:
  1. opens the file (needs internet access: MathJax loads from a CDN)
  2. waits for MathJax to finish typesetting all slides (MathJax v2's reveal.js
     plugin typesets the *entire* deck once on init, not lazily per slide, so
     a single fixed wait after page load is enough — no need to step through
     slides)
  3. reads Reveal.getConfig().width / .height
  4. actually NAVIGATES to every (h, v) slide index via Reveal.slide(h, v) and
     measures the scrollWidth/scrollHeight of the resulting `.present` slide.
     This is not optional: RevealJS sets `display: none` on every vertical
     sub-slide ("future"/"past" class) that isn't currently shown, which
     collapses its scrollHeight to 0. A naive bulk query of all <section>
     elements without navigating (an earlier version of this script did that)
     silently reports 0 overflow for every non-active vertical sub-slide, even
     if it badly overflows once actually presented — a real, previously-missed
     bug, not a hypothetical one. Top-level (horizontal) slides without
     vertical children stay `display: block` even when inactive, so bulk
     querying happened to work for those, which is what let this go unnoticed
     for a while.
  5. reports any slide whose scrollHeight exceeds the configured height
     (content "flows over" at the bottom) or whose scrollWidth exceeds the
     configured width (e.g. a long formula running off the right edge —
     easy to miss by eye since it just disappears past the slide boundary)
  6. reports images and diagrams that are not displayed: file missing or not
     loadable, rendered with (almost) zero size (typically an .r-stretch image
     on a slide that is too full), Mermaid blocks without an SVG or with a
     syntax error, figures embedded as PDF, missing background images and logo.
     This also has to happen per slide after navigating, because Reveal only
     loads images (data-src) once their slide comes near. It cannot see
     whether a loaded image has the right CONTENT (blank plot, cut-off labels).

Exit code: 0 = no findings, 1 = overflow, missing image or a file that could
not be checked.

Usage:
    python check_overflow.py <slides_dir> [file1.html file2.html ...]

If no files are given, all *.html files in <slides_dir> are checked.
Requires: `google-chrome` on PATH, and the `websocket-client` + `requests`
Python packages (pip install websocket-client requests; a throwaway venv is
fine since this script has no other project dependency).
"""
import json
import os
import subprocess
import signal
import sys
import time

import requests
import websocket

PORT = 9333
CHROME_PROFILE = "/tmp/chrome-overflow-check"


def start_chrome():
    proc = subprocess.Popen(
        [
            "google-chrome",
            "--headless=new",
            "--disable-gpu",
            f"--remote-debugging-port={PORT}",
            "--no-sandbox",
            "--window-size=1400,900",
            "--remote-allow-origins=*",
            f"--user-data-dir={CHROME_PROFILE}",
        ],
        stdout=subprocess.DEVNULL,
        stderr=subprocess.DEVNULL,
        # eigene Prozessgruppe, damit stop_chrome() alle Chrome-Kindprozesse
        # mit beendet
        start_new_session=True,
    )
    for _ in range(50):
        try:
            requests.get(f"http://127.0.0.1:{PORT}/json/version", timeout=1)
            break
        except Exception:
            time.sleep(0.2)
    return proc


def stop_chrome(proc):
    # Ohne das bliebe der Headless-Chrome nach jedem Lauf verwaist auf
    # PORT liegen, und spaetere Laeufe wuerden stillschweigend ihn nutzen.
    try:
        os.killpg(proc.pid, signal.SIGTERM)
        proc.wait(timeout=10)
    except (ProcessLookupError, subprocess.TimeoutExpired):
        try:
            os.killpg(proc.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass


def new_tab():
    return requests.put(f"http://127.0.0.1:{PORT}/json/new").json()


def close_tab(tab_id):
    requests.get(f"http://127.0.0.1:{PORT}/json/close/{tab_id}")


def eval_js(ws, expr, timeout=20):
    msg_id = int(time.time() * 1000) % 1000000
    ws.send(
        json.dumps(
            {
                "id": msg_id,
                "method": "Runtime.evaluate",
                "params": {
                    "expression": expr,
                    "returnByValue": True,
                    "awaitPromise": True,
                },
            }
        )
    )
    deadline = time.time() + timeout
    while time.time() < deadline:
        ws.settimeout(max(0.5, deadline - time.time()))
        try:
            raw = ws.recv()
        except Exception:
            break
        data = json.loads(raw)
        if data.get("id") == msg_id:
            return data
    return None


def check_file(slides_dir, fname):
    path = os.path.join(slides_dir, fname)
    url = "file://" + os.path.abspath(path)
    tab = new_tab()
    ws = websocket.create_connection(tab["webSocketDebuggerUrl"], timeout=20)
    try:
        ws.send(json.dumps({"id": 99, "method": "Page.enable"}))
        ws.recv()
        ws.send(json.dumps({"id": 100, "method": "Page.navigate", "params": {"url": url}}))
        deadline = time.time() + 15
        while time.time() < deadline:
            ws.settimeout(max(0.5, deadline - time.time()))
            try:
                raw = ws.recv()
            except Exception:
                break
            data = json.loads(raw)
            if data.get("method") == "Page.loadEventFired":
                break
        time.sleep(2.0)  # let reveal.js + mermaid.js finish rendering
        time.sleep(5.0)  # let MathJax (loaded from CDN) finish typesetting the whole deck
        script = r"""
(async function(){
  if (typeof Reveal === 'undefined') return JSON.stringify({error: 'no reveal'});
  var cfg = Reveal.getConfig();
  var h = cfg.height || 700;
  var w = cfg.width || 1050;
  var tops = document.querySelectorAll('.reveal .slides > section');
  var indices = [];
  tops.forEach(function(sec, i){
    var subs = sec.querySelectorAll(':scope > section');
    if (subs.length) {
      subs.forEach(function(_, j){ indices.push([i, j]); });
    } else {
      indices.push([i, null]);
    }
  });
  var results = [];
  var images = [];
  var nImages = 0;
  // Loads the URL separately: more reliable than naturalWidth, which can be 0
  // for intact SVG files without an intrinsic size.
  var probed = {};
  function probe(url) {
    if (!probed[url]) probed[url] = new Promise(function(resolve){
      var im = new Image();
      var t = setTimeout(function(){ resolve('timeout'); }, 8000);
      im.onload = function(){ clearTimeout(t); resolve('ok'); };
      im.onerror = function(){ clearTimeout(t); resolve('error'); };
      im.src = url;
    });
    return probed[url];
  }
  function short(url) {
    if (url.indexOf('data:') === 0) return url.slice(0, 40) + '...';
    try { return decodeURI(url).split('/').slice(-3).join('/'); } catch (e) { return url; }
  }
  // Deliberately hidden: speaker notes and inactive tabs
  function skip(el) {
    return el.closest('aside.notes') || el.closest('.tab-pane:not(.active), [role="tabpanel"][aria-hidden="true"], [role="tabpanel"][hidden]');
  }
  function tooSmall(el) {
    var r = el.getBoundingClientRect();
    return r.width < 3 || r.height < 3;
  }
  async function checkImg(el) {
    var url = el.currentSrc || el.src || el.getAttribute('data-src');
    if (!url) return {src: '(no src)', problem: 'no image source'};
    var state = await probe(new URL(url, document.baseURI).href);
    if (state !== 'ok') return {src: short(url), problem: state === 'timeout' ? 'timeout while loading' : 'file missing or not loadable'};
    // The slide's own <img> may still need a moment for its layout
    for (var i = 0; i < 20 && tooSmall(el); i++) await new Promise(function(r){ setTimeout(r, 50); });
    if (tooSmall(el)) return {src: short(url), problem: 'loaded, but displayed with zero size'};
    return null;
  }
  async function checkSlideImages(slide) {
    var found = [];
    var els = Array.from(slide.querySelectorAll('img')).filter(function(e){ return !skip(e); });
    nImages += els.length;
    (await Promise.all(els.map(checkImg))).forEach(function(p){ if (p) found.push(p); });
    slide.querySelectorAll('.mermaid, svg.mermaid-js').forEach(function(el){
      if (skip(el) || (el.parentElement && el.parentElement.closest('.mermaid, svg.mermaid-js'))) return;
      nImages++;
      var svg = el.tagName.toLowerCase() === 'svg' ? el : el.querySelector('svg');
      if (!svg) found.push({src: 'Mermaid', problem: 'diagram not rendered'});
      else if (/syntax error/i.test(svg.textContent)) found.push({src: 'Mermaid', problem: 'syntax error in diagram'});
      else if (tooSmall(svg)) found.push({src: 'Mermaid', problem: 'displayed with zero size'});
    });
    slide.querySelectorAll('embed, object').forEach(function(el){
      var url = el.getAttribute('src') || el.getAttribute('data-src') || el.getAttribute('data') || '';
      if (skip(el) || !/\.pdf([?#]|$)/i.test(url)) return;
      nImages++;
      found.push({src: short(url), problem: 'embedded as PDF instead of an image'});
    });
    var bg = slide.getAttribute('data-background-image');
    if (bg) {
      var urls = bg.indexOf('data:') === 0 ? [bg] : bg.split(',');
      for (var i = 0; i < urls.length; i++) {
        var u = urls[i].trim();
        if (!u || /gradient\(/.test(bg)) continue;
        nImages++;
        if (await probe(new URL(u, document.baseURI).href) !== 'ok') found.push({src: short(u), problem: 'background image missing or not loadable'});
      }
    }
    return found;
  }
  var logo = document.querySelector('img.slide-logo');
  if (logo) {
    nImages++;
    var lu = logo.currentSrc || logo.src || logo.getAttribute('data-src') || '';
    if (!lu || await probe(new URL(lu, document.baseURI).href) !== 'ok') images.push({top: 0, sub: 0, title: '(all slides)', src: 'logo ' + short(lu), problem: 'file missing or not loadable'});
  }
  for (var k = 0; k < indices.length; k++) {
    var idx = indices[k];
    if (idx[1] === null) { Reveal.slide(idx[0]); } else { Reveal.slide(idx[0], idx[1]); }
    await new Promise(function(r){ setTimeout(r, 60); });
    // NB: in a vertical stack, BOTH the outer <section class="stack present">
    // and the actual visible inner <section class="... present"> match
    // "section.present" -- document order puts the outer wrapper first, so a
    // plain querySelector() grabs the WRONG (outer, often fixed-height)
    // element and silently reports a bogus, often-repeated scrollHeight for
    // every sub-slide in that stack. Always take the LAST match (the
    // innermost/deepest one) instead.
    var presentMatches = document.querySelectorAll('.reveal .slides section.present');
    var present = presentMatches.length ? presentMatches[presentMatches.length - 1] : null;
    if (!present) continue;
    var sh = present.scrollHeight;
    var sw = present.scrollWidth;
    var h2 = present.querySelector('h1,h2,h3');
    var title = h2 ? h2.innerText : '(no title)';
    var subIdx = idx[1] === null ? 0 : idx[1];
    var entry = null;
    if (sh > h + 15) {
      entry = entry || {top: idx[0], sub: subIdx, title: title};
      entry.scrollHeight = Math.round(sh);
      entry.limitHeight = h;
    }
    if (sw > w + 15) {
      entry = entry || {top: idx[0], sub: subIdx, title: title};
      entry.scrollWidth = Math.round(sw);
      entry.limitWidth = w;
    }
    if (entry) results.push(entry);
    (await checkSlideImages(present)).forEach(function(p){
      images.push({top: idx[0], sub: subIdx, title: title, src: p.src, problem: p.problem});
    });
  }
  return JSON.stringify({height: h, width: w, count: indices.length, overflow: results, imageCount: nImages, images: images});
})()
"""
        res = eval_js(ws, script, timeout=180)
        if res is None:
            return {"file": fname, "error": "timeout"}
        val = res.get("result", {}).get("result", {}).get("value")
        if val is None:
            return {"file": fname, "error": str(res)}
        return {"file": fname, **json.loads(val)}
    finally:
        ws.close()
        close_tab(tab["id"])


def main():
    if len(sys.argv) < 2:
        print("Usage: check_overflow.py <slides_dir> [file1.html ...]", file=sys.stderr)
        sys.exit(1)
    slides_dir = sys.argv[1]
    files = sys.argv[2:]
    if not files:
        files = sorted(f for f in os.listdir(slides_dir) if f.endswith(".html"))

    proc = start_chrome()
    time.sleep(1)
    any_problem = False
    try:
        for h in files:
            if not os.path.exists(os.path.join(slides_dir, h)):
                print(f"MISSING {h}")
                any_problem = True
                continue
            r = check_file(slides_dir, h)
            n = len(r.get("overflow", []))
            missing = r.get("images", [])
            if n or missing or r.get("error"):
                any_problem = True
            print(
                f"{h}: slides={r.get('count')} overflow={n} "
                f"images={r.get('imageCount')} not_displayed={len(missing)} err={r.get('error')}"
            )
            for o in r.get("overflow", []):
                parts = []
                if "scrollHeight" in o:
                    parts.append(f"height {o['scrollHeight']}>{o['limitHeight']}")
                if "scrollWidth" in o:
                    parts.append(f"width {o['scrollWidth']}>{o['limitWidth']}")
                print(f"   -> slide {o['top']+1}.{o['sub']+1} '{o['title']}': " + ", ".join(parts))
            for m in missing:
                print(f"   -> slide {m['top']+1}.{m['sub']+1} '{m['title']}': IMAGE {m['src']}: {m['problem']}")
    finally:
        stop_chrome(proc)

    sys.exit(1 if any_problem else 0)


if __name__ == "__main__":
    main()

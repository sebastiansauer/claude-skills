#!/usr/bin/env python3
"""Ergaenzt Klartext-URL-Fussnoten an externen Prosa-Links, ausser:
- interne Domains (datenwerk.netlify.app, sebastiansauer.github.io)
- Video-Domains (youtube.com, youtu.be)
- Bild-/Badge-Links (Linktext ist selbst ein Bild: [![...](...)](url))
- Links, die bereits INNERHALB einer bestehenden Fussnote (^[...]) stehen
  -> dort wird der Linktext durch die sichtbare URL ersetzt statt eine
  zweite, verschachtelte Fussnote anzuhaengen (Sonderfall aus Schritt 4).

Respektiert Fenced-Code-Bloecke und Inline-Code (unveraendert gelassen).
"""
import re
import sys
from pathlib import Path

FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
EXCLUDE_DOMAINS = (
    "datenwerk.netlify.app", "sebastiansauer.github.io",
    "youtube.com", "youtu.be",
)

# Fussnote mit max. einer Ebene verschachtelter eckiger Klammern (deckt
# "^[Vgl. [Text](url) mehr]" ab).
FOOTNOTE_RE = re.compile(r"\^\[(?:[^\[\]]|\[[^\[\]]*\])*\]")
# Negativer Lookbehind (?<!\^) verhindert, dass die eigene oeffnende
# Klammer einer Fussnote ("^[") faelschlich als Link-Klammer erkannt wird,
# wenn im Fussnotentext ein verschachtelter Link vorkommt (z. B.
# "^[Wie Jonas [Name](url) erklaert]") -- ohne den Lookbehind wuerde die
# gierige Textgruppe faelschlich bis zur inneren schliessenden Klammer des
# Links durchgreifen und dabei die eigentliche Fussnotenklammer "verschlucken".
LINK_RE = re.compile(r"(?<!\^)(!?)\[([^\]\n]+)\]\((https?://[^\s\)]+)\)")


def is_excluded_domain(url):
    return any(d in url for d in EXCLUDE_DOMAINS)


def process_segment(segment):
    # 1. Spans bestehender Fussnoten ermitteln (Start/Ende-Offsets)
    footnote_spans = [m.span() for m in FOOTNOTE_RE.finditer(segment)]

    def in_footnote(pos):
        return any(s <= pos < e for s, e in footnote_spans)

    out = []
    last = 0
    n_appended = 0
    n_replaced = 0
    for m in LINK_RE.finditer(segment):
        is_image, text, url = m.group(1), m.group(2), m.group(3)
        if is_image:
            continue  # echtes Bild, keine Fussnote
        if is_excluded_domain(url):
            continue
        if "![" in text:
            continue  # Badge-Link (Bild als Linktext)
        if in_footnote(m.start()):
            # Bereits in Fussnote: Linktext durch sichtbare URL ersetzen
            out.append(segment[last:m.start()])
            out.append(f"{text} (<{url}>)")
            last = m.end()
            n_replaced += 1
            continue
        window = segment[m.end():m.end() + 400]
        url_bare = url.rstrip(".,;")
        if re.search(r"\^\[[^\]]*" + re.escape(url_bare[:40]), window):
            # Es gibt bereits eine Fussnote mit dieser URL im Anschluss
            # (direkt hinterm Link ODER erst am Satzende, wie beim
            # bisherigen manuellen Schritt-4-Muster) -- nicht doppelt
            # anhaengen.
            continue
        # Regulaerer Fall: URL-Fussnote direkt nach dem Link anhaengen
        out.append(segment[last:m.end()])
        out.append(f"^[<{url}>]")
        last = m.end()
        n_appended += 1
    out.append(segment[last:])
    return "".join(out), n_appended, n_replaced


def process_file(path: Path, dry_run: bool):
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines(keepends=True)
    in_fence = False
    out_lines = []
    buffer = []
    total_appended = 0
    total_replaced = 0

    def flush():
        nonlocal total_appended, total_replaced
        if not buffer:
            return
        segment = "".join(buffer)
        new_segment, a, r = process_segment(segment)
        total_appended += a
        total_replaced += r
        out_lines.append(new_segment)
        buffer.clear()

    for line in lines:
        if FENCE_RE.match(line):
            flush()
            in_fence = not in_fence
            out_lines.append(line)
            continue
        if in_fence:
            out_lines.append(line)
            continue
        buffer.append(line)
    flush()

    if (total_appended or total_replaced) and not dry_run:
        path.write_text("".join(out_lines), encoding="utf-8")
    return total_appended, total_replaced


def main(argv):
    dry_run = "--dry-run" in argv
    files = [a for a in argv if a != "--dry-run"]
    grand_a = grand_r = 0
    for f in files:
        a, r = process_file(Path(f), dry_run)
        if a or r:
            marker = "(dry-run) " if dry_run else ""
            print(f"{marker}{f}: {a} angehaengt, {r} ersetzt (verschachtelt)")
        grand_a += a
        grand_r += r
    print(f"Gesamt: {grand_a} angehaengt, {grand_r} ersetzt")


if __name__ == "__main__":
    main(sys.argv[1:])

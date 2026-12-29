#!/usr/bin/env python3
"""Findet Mermaid-/Dot-Diagramme (```{mermaid}```, ```{dot}```), deren
fig-width im PDF-Export ueber die verfuegbare Textbreite hinauslaeuft (bzw.
denen ganz eine fig-width fehlt) -- und schlaegt bei --fix eine zu grosse
fig-width auf den sicheren Maximalwert herunter.

Hintergrund: Anders als normale R/ggplot-Chunks (```{r}```, Ausgabe als
figure-pdf) respektieren Mermaid- und Dot-Chunks in Quarto/Pandoc die
globale "out-width"-Formatoption NICHT -- ihr PNG wird mit genau der in
fig-width (Zoll) angegebenen Breite fix in \\includegraphics[width=...]
eingebettet. Ist fig-width groesser als die tatsaechliche Textspalte,
laeuft die Abbildung im PDF rechts über den Seitenrand hinaus, ohne dass
es beim HTML-Rendern auffaellt (dort greift eine "svg.mermaid-js {
max-width: 100% }"-CSS-Regel, die es im PDF kein Aequivalent gibt).

Fehlt fig-width komplett (moeglich bei ```{dot}```-Chunks), faellt Quarto
auf eine engine-eigene Standardgroesse zurueck, die ebenfalls breiter als
die Textspalte sein kann (siehe fig-freunde-auswahl-Fall unten) -- das
kann dieses Skript nur melden, nicht automatisch fixen, weil die richtige
Breite vom nativen Seitenverhaeltnis des jeweiligen Diagramms abhaengt.

**Wie man --max-width fuer ein Projekt bestimmt:** Einmalig das Buch als
PDF rendern und die tatsaechliche Textbreite ausmessen -- am zuverlaessigsten
mit pdfplumber, weil bei "twoside"-Layouts linke/rechte Seite
unterschiedliche Raender haben (siehe unten stehendes Mini-Rezept). Fuer
das start-bayes-Projekt (Papierbreite 7in, Standard-geometry-Raender) sind
das ca. 4.93in -- deshalb hier der leicht defensivere Default von 4.5in.

    python3 -c "
    import pdfplumber, statistics
    pdf = pdfplumber.open('docs/Start-Bayes!.pdf')
    rights = [max(w['x1'] for w in p.extract_words())
              for p in pdf.pages if p.extract_words()]
    print(min(rights), statistics.median(rights))
    "

Nutzung:
    python3 check_diagram_width.py <datei_oder_verzeichnis> [...]
    python3 check_diagram_width.py --max-width 4.5 .
    python3 check_diagram_width.py --fix .   # kappt zu grosse fig-width-Werte

Ohne Argumente wird das aktuelle Verzeichnis rekursiv nach *.qmd und *.Rmd
durchsucht (unter Auslassung von _book, _freeze, *_cache, renv, .git,
node_modules). --fix aendert NUR vorhandene, zu grosse fig-width-Werte;
fehlende fig-width oder eine zu grosse fig-height wird nur gemeldet, nie
automatisch geschrieben (Seitenverhaeltnis-Risiko, s. Docstring oben).
"""

import re
import sys
from pathlib import Path

SKIP_DIRS = {"_book", "_freeze", "renv", ".git", "node_modules"}
DEFAULT_MAX_WIDTH = 4.5

# ```{mermaid}, ```{mermaid modulverlauf}, ```{dot}, ```{dot foo} ...
CHUNK_START_RE = re.compile(r"^\s*```\{(mermaid|dot)\b[^}]*\}\s*$")
CHUNK_END_RE = re.compile(r"^\s*```\s*$")

# Kommentarpraefix fuer Chunk-Optionen ist je Engine unterschiedlich:
# mermaid nutzt "%%|", dot nutzt "//|".
OPTION_RE = re.compile(r"^\s*(?:%%\||//\|)\s*(fig-width|fig-height|label)\s*:\s*(.+?)\s*$")


def is_cache_dir(p: Path) -> bool:
    return p.name in SKIP_DIRS or p.name.endswith("_cache")


def find_default_files(root: Path):
    for path in root.rglob("*"):
        if path.suffix not in (".qmd", ".Rmd"):
            continue
        if any(is_cache_dir(parent) for parent in path.parents):
            continue
        yield path


def parse_chunks(lines):
    """Liefert (start_idx, end_idx, engine, label, fig_width, fig_width_idx,
    fig_height) fuer jeden gefundenen mermaid/dot-Chunk."""
    chunks = []
    i = 0
    while i < len(lines):
        m = CHUNK_START_RE.match(lines[i])
        if not m:
            i += 1
            continue
        engine = m.group(1)
        start = i
        label = None
        fig_width = None
        fig_width_idx = None
        fig_height = None
        j = i + 1
        while j < len(lines) and not CHUNK_END_RE.match(lines[j]):
            om = OPTION_RE.match(lines[j])
            if om:
                key, val = om.group(1), om.group(2).strip().strip('"')
                if key == "label":
                    label = val
                elif key == "fig-width":
                    try:
                        fig_width = float(val)
                        fig_width_idx = j
                    except ValueError:
                        pass
                elif key == "fig-height":
                    try:
                        fig_height = float(val)
                    except ValueError:
                        pass
            j += 1
        end = j if j < len(lines) else len(lines) - 1
        chunks.append((start, end, engine, label, fig_width, fig_width_idx, fig_height))
        i = end + 1
    return chunks


def process_file(path: Path, max_width: float, fix: bool):
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines(keepends=True)
    chunks = parse_chunks(lines)

    findings = []
    changed = False
    for start, end, engine, label, fig_width, fig_width_idx, fig_height in chunks:
        lineno = start + 1
        tag = label or f"(ohne label, Zeile {lineno})"
        if fig_width is None:
            findings.append(
                f"  Zeile {lineno} [{engine}] {tag}: kein fig-width gesetzt "
                f"-- native Fallback-Breite kann trotzdem > {max_width}in sein, "
                f"manuell per Testrender pruefen"
            )
            continue
        if fig_width > max_width:
            extra = ""
            if fig_height is not None:
                extra = (
                    f" (fig-height={fig_height}in bleibt unveraendert -- bei "
                    f"--fix Seitenverhaeltnis pruefen, ob es noch passt)"
                )
            findings.append(
                f"  Zeile {lineno} [{engine}] {tag}: fig-width={fig_width}in "
                f"> {max_width}in{extra}"
            )
            if fix:
                old_line = lines[fig_width_idx]
                new_line = re.sub(
                    r"(fig-width\s*:\s*)[0-9.]+",
                    lambda m: f"{m.group(1)}{max_width}",
                    old_line,
                )
                lines[fig_width_idx] = new_line
                changed = True

    if changed:
        path.write_text("".join(lines), encoding="utf-8")

    return findings, changed


def main(argv):
    fix = "--fix" in argv
    args = [a for a in argv if a != "--fix"]

    max_width = DEFAULT_MAX_WIDTH
    if "--max-width" in args:
        idx = args.index("--max-width")
        max_width = float(args[idx + 1])
        args = args[:idx] + args[idx + 2:]

    files = []
    if args:
        for a in args:
            p = Path(a)
            if p.is_dir():
                files.extend(find_default_files(p))
            else:
                files.append(p)
    else:
        files.extend(find_default_files(Path(".")))

    total_findings = 0
    total_fixed = 0
    for f in sorted(set(files)):
        findings, changed = process_file(f, max_width, fix)
        if findings:
            marker = " (gefixt)" if changed else ""
            print(f"{f}{marker}:")
            for line in findings:
                print(line)
            total_findings += len(findings)
            if changed:
                total_fixed += 1

    print(
        f"Gesamt: {total_findings} Fund(e) in {len(set(files))} geprueften "
        f"Dateien (max-width={max_width}in, fix={'ja' if fix else 'nein'}, "
        f"{total_fixed} Datei(en) geschrieben)"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

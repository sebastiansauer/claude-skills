#!/usr/bin/env python3
"""Ersetzt einzelne, von Leerzeichen umgebene Bindestriche " - " (die als
Gedankenstrich gemeint sind) durch " -- ". Pandocs "smart"-Extension
(Quarto-Default, in _quarto.yml nirgends deaktiviert) wandelt "--" beim
Parsen in einen echten Halbgeviertstrich (En-Dash, U+2013) um:
- HTML: Writer gibt direkt das Unicode-Zeichen "–" aus.
- LaTeX (lualatex/xelatex): "--" bleibt im Quelltext stehen, die TeX-Engine
  setzt es per klassischer Ligatur als En-Dash-Glyph (kein manuelles Mapping
  noetig, per `pandoc -t latex` und echtem lualatex-Kompilat verifiziert).
"---" (drei Bindestriche) wuerde dagegen einen Geviertstrich (Em-Dash)
erzeugen und wird hier bewusst vermieden.

Geschuetzt werden:
- Fenced-Code-Bloecke (``` ... ```, inkl. ausfuehrbarer Chunks ```{r} ... ```)
- Inline-Code-Spans (`...`)
- Inline-/Display-Math ($...$, $$...$$) sowie rohe LaTeX-Mathe-Umgebungen
  ohne $-Delimiter (\\begin{aligned}...\\end{aligned}, \\begin{align}...,
  \\begin{cases}...) -- dort ist "-" ein LaTeX-Minus, kein Gedankenstrich,
  und darf nicht angefasst werden.

Nicht angefasst wird ausserdem:
- ein Bindestrich am Zeilenanfang (Markdown-Listenpunkt "- Text" oder eine
  Tabellen-Trennzeile "| ---- |"), weil die Regel ein Nicht-Leerzeichen/
  Nicht-Bindestrich-Zeichen unmittelbar VOR dem Leerzeichen vor dem
  Bindestrich verlangt;
- ein Ergaenzungsbindestrich mit Leerzeichen nur auf einer Seite (z. B.
  "bzw. -rechnung", "zwischen -10000 und ..."), weil nach dem Bindestrich
  mindestens ein Leerzeichen/Tab oder Zeilenumbruch verlangt wird;
- eine alleinstehende Tabellenzelle "| - |" (Platzhalter fuer "keine
  Angabe"), weil "|" unmittelbar vor/nach dem Bindestrich ausgeschlossen ist.

Nutzung:
    python3 fix_dash.py <datei_oder_verzeichnis> [...]
    python3 fix_dash.py --dry-run <datei_oder_verzeichnis> [...]

Ohne Argumente wird das aktuelle Verzeichnis rekursiv nach *.qmd und *.Rmd
durchsucht (unter Auslassung von _book, _freeze, *_cache, renv, .git,
node_modules).
"""

import re
import sys
from pathlib import Path

FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
SKIP_DIRS = {"_book", "_freeze", "renv", ".git", "node_modules"}

# Geschuetzte Spans: Inline-Code, Inline-/Display-Math ($...$, $$...$$) und
# rohe LaTeX-Mathe-Umgebungen ohne $-Delimiter (\begin{aligned}...\end{aligned}
# etc.) -- dort ist "-" ein LaTeX-Minus, kein Gedankenstrich.
PROTECT_RE = re.compile(
    r"(`[^`\n]*`"
    r"|\$\$[^$]*\$\$"
    r"|\$[^$\n]*\$"
    r"|\\begin\{[a-zA-Z*]+\}.*?\\end\{[a-zA-Z*]+\}"
    r")",
    re.DOTALL,
)

# Nur " - " (Leerzeichen VOR und NACH dem Bindestrich) gilt als
# Gedankenstrich. Ein Bindestrich mit Leerzeichen nur auf einer Seite ist
# ein Ergaenzungsbindestrich (z. B. "bzw. -rechnung", "-10000") und wird
# NICHT angefasst -- deshalb wird nach dem Bindestrich mindestens ein
# Leerzeichen/Tab oder ein Zeilenumbruch verlangt (keine Null-Wiederholung).
# "|" ist zusaetzlich ausgeschlossen, damit eine alleinstehende Tabellenzelle
# "| - |" (Platzhalter fuer "keine Angabe") unangetastet bleibt.
DASH_RE = re.compile(r"(?<=[^\s|-]) -((?:[ \t]+\n?[ \t]*|\n[ \t]*))(?=[^\s|-])")


def is_cache_dir(p: Path) -> bool:
    return p.name in SKIP_DIRS or p.name.endswith("_cache")


def find_default_files(root: Path):
    for path in root.rglob("*"):
        if path.suffix not in (".qmd", ".Rmd"):
            continue
        if any(is_cache_dir(parent) for parent in path.parents):
            continue
        yield path


def apply_dash(segment: str):
    parts = PROTECT_RE.split(segment)
    total = 0
    for i, part in enumerate(parts):
        if i % 2 == 1:
            continue  # geschuetzter Span (Code/Math), unveraendert
        parts[i], n = DASH_RE.subn(r" --\1", part)
        total += n
    return "".join(parts), total


def process_file(path: Path, dry_run: bool) -> int:
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines(keepends=True)
    in_fence = False
    total = 0
    out_lines = []
    buffer = []

    def flush_buffer():
        nonlocal total
        if not buffer:
            return
        segment = "".join(buffer)
        new_segment, n = apply_dash(segment)
        total += n
        out_lines.append(new_segment)
        buffer.clear()

    for line in lines:
        if FENCE_RE.match(line):
            flush_buffer()
            in_fence = not in_fence
            out_lines.append(line)
            continue
        if in_fence:
            out_lines.append(line)
            continue
        buffer.append(line)
    flush_buffer()

    if total and not dry_run:
        path.write_text("".join(out_lines), encoding="utf-8")
    return total


def main(argv):
    dry_run = "--dry-run" in argv
    args = [a for a in argv if a != "--dry-run"]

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

    grand_total = 0
    for f in sorted(set(files)):
        n = process_file(f, dry_run)
        if n:
            grand_total += n
            marker = "(dry-run) " if dry_run else ""
            print(f"{marker}{f}: {n} Ersetzung(en)")

    print(f"Gesamt: {grand_total} Ersetzung(en) in {len(set(files))} geprueften Dateien")
    return 0


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

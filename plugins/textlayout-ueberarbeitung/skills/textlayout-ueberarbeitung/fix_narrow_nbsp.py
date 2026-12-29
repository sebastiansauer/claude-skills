#!/usr/bin/env python3
"""Ersetzt Abkuerzungen wie "z.B." / "z. B." durch eine Variante mit
geschuetztem, schmalem Leerzeichen (U+202F NARROW NO-BREAK SPACE).

U+202F wird von Pandoc unveraendert an jeden Writer (HTML, LaTeX/PDF,
Typst) durchgereicht. Es ist deshalb die einzige Loesung, die in allen
drei Zielformaten gleichzeitig funktioniert, ohne Format-Weichen im
Quelltext:

- HTML: wird von allen gaengigen Browsern als schmales, nicht umbrechbares
  Leerzeichen dargestellt.
- LaTeX (lualatex/xelatex mit fontspec, UTF-8-nativ): das Zeichen hat nicht
  den TeX-Catcode 10 (Leerzeichen) wie ASCII-Space, wird also nicht als
  Trennstelle fuer den Zeilenumbruch behandelt, sondern als gewoehnliches
  Glyphen aus der aktuellen Schrift gesetzt (die meisten Textschriften
  enthalten ein schmales Glyph fuer U+202F).
- Typst: ebenfalls Unicode-nativ, verhaelt sich analog.

Ein Filter/eine Extension (z. B. "search-replace") ist NICHT noetig und
wuerde das Problem nicht loesen, weil ein reiner Text-Ersetzungsfilter vor
Pandoc keine formatspezifische Fallunterscheidung treffen kann, ohne fuer
mindestens ein Zielformat kaputten Rohtext zu erzeugen (siehe die
auskommentierte "search-replace:"-Sektion in _quarto.yml, die genau daran
gescheitert ist: "z.\\thinspace B." ist reines LaTeX und erscheint im
HTML-Output als sichtbarer Rohtext).

Das Skript ueberspringt Fenced-Code-Bloecke (``` ... ```, inkl.
ausfuehrbarer Chunks wie ```{r} ... ```) und Inline-Code-Spans (`...`)
vollstaendig, damit R-Code oder Variablennamen nicht veraendert werden.
Bereits vorhandene schmale Leerzeichen (U+202F) werden nicht erneut
angefasst (Idempotenz).

Nutzung:
    python3 fix_narrow_nbsp.py <datei_oder_verzeichnis> [...]
    python3 fix_narrow_nbsp.py --dry-run <datei_oder_verzeichnis> [...]

Ohne Argumente wird das aktuelle Verzeichnis rekursiv nach *.qmd und
*.Rmd durchsucht (unter Auslassung von _book, _freeze, *_cache, renv,
.git, node_modules).
"""

import re
import sys
from pathlib import Path

NARROW_NBSP = " "

# Mehrteilige deutsche Abkuerzungen, die zwischen den Teilen ein
# geschuetztes, schmales Leerzeichen bekommen sollen. Jeder Eintrag ist
# eine Buchstaben-/Teil-Sequenz OHNE Punkte (die werden automatisch
# ergaenzt) -- Gross-/Kleinschreibung genau wie in der Zielschreibweise,
# also z. B. ("o", "Ä") fuer "o. Ä." (das grossgeschriebene Substantiv
# "Ähnliche(s)"), aber ("d", "h") fuer "d. h." (beides klein).
#
# Zusaetzlich wird automatisch eine Variante mit grossgeschriebenem
# ERSTEN Buchstaben erzeugt (Satzanfang), z. B. "Z.B." -> "Z. B.".
ABBREVIATIONS = [
    ("z", "B"),          # zum Beispiel
    ("d", "h"),           # das heisst
    ("u", "a"),           # und andere / unter anderem
    ("o", "Ä"),           # oder Ähnliche(s)
    ("u", "Ä"),           # und Ähnliche(s)
    ("z", "T"),           # zum Teil
    ("u", "U"),           # unter Umstaenden
    ("i", "d", "R"),      # in der Regel
    ("z", "Zt"),          # zur Zeit
    ("z", "Z"),           # zur Zeit (Kurzform)
    ("s", "o"),           # siehe oben
    ("s", "u"),           # siehe unten
    ("u", "v", "m"),      # und vieles mehr
    ("u", "dgl"),         # und dergleichen
    ("v", "a"),           # vor allem
    ("m", "E"),           # meines Erachtens
]


def build_patterns(abbreviations):
    patterns = []
    for parts in abbreviations:
        for variant in (parts, (parts[0][0].upper() + parts[0][1:],) + parts[1:]):
            escaped = [re.escape(p) for p in variant]
            body = r"\.( )?".join(escaped) + r"\."
            regex = re.compile(r"\b" + body)
            repl = f".{NARROW_NBSP}".join(variant) + "."
            patterns.append((regex, repl))
    return patterns


# Nur ASCII-Leerzeichen als optionalen Trenner matchen, NICHT \s -- sonst
# wuerde ein bereits gesetztes U+202F erneut matchen (ist in Python-\s
# als Whitespace klassifiziert) und die Ersetzung waere zwar idempotent,
# aber unnoetig.
PATTERNS = build_patterns(ABBREVIATIONS)

FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
INLINE_CODE_SPLIT_RE = re.compile(r"(`[^`]*`)")

SKIP_DIRS = {"_book", "_freeze", "renv", ".git", "node_modules"}


def is_cache_dir(p: Path) -> bool:
    return p.name in SKIP_DIRS or p.name.endswith("_cache")


def find_default_files(root: Path):
    for path in root.rglob("*"):
        if path.suffix not in (".qmd", ".Rmd"):
            continue
        if any(is_cache_dir(parent) for parent in path.parents):
            continue
        yield path


def apply_patterns(segment: str) -> tuple[str, int]:
    count = 0
    for pattern, repl in PATTERNS:
        segment, n = pattern.subn(repl, segment)
        count += n
    return segment, count


def process_line(line: str) -> tuple[str, int]:
    parts = INLINE_CODE_SPLIT_RE.split(line)
    total = 0
    for i, part in enumerate(parts):
        if i % 2 == 1:
            continue  # Inline-Code-Span, unveraendert lassen
        parts[i], n = apply_patterns(part)
        total += n
    return "".join(parts), total


def process_file(path: Path, dry_run: bool) -> int:
    text = path.read_text(encoding="utf-8")
    lines = text.splitlines(keepends=True)
    in_fence = False
    total = 0
    out_lines = []
    for line in lines:
        if FENCE_RE.match(line):
            in_fence = not in_fence
            out_lines.append(line)
            continue
        if in_fence:
            out_lines.append(line)
            continue
        new_line, n = process_line(line)
        total += n
        out_lines.append(new_line)
    if total and not dry_run:
        path.write_text("".join(out_lines), encoding="utf-8")
    return total


def main(argv: list[str]) -> int:
    dry_run = "--dry-run" in argv
    args = [a for a in argv if a != "--dry-run"]

    files: list[Path] = []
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

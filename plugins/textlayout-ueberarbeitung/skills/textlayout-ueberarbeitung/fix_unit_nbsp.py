#!/usr/bin/env python3
"""Setzt ein schmales, geschuetztes Leerzeichen (U+202F NARROW NO-BREAK
SPACE) zwischen einer Zahl und einer nachfolgenden Masseinheit, z. B.
"500 g" / "500g" -> "500<NNBSP>g", "3%" -> "3<NNBSP>%".

Gleiche Begruendung wie bei fix_narrow_nbsp.py (Schritt 1 des Skills):
U+202F wird von Pandoc unveraendert an jeden Writer (HTML, LaTeX/PDF,
Typst) durchgereicht und dort jeweils als schmales, nicht umbrechbares
Leerzeichen dargestellt/gesetzt -- ohne Format-Weiche im Quelltext.

Erfasste Einheiten (siehe UNITS unten): %, kg, mg, g, km, cm, mm, m, l,
ml, h, min, kcal, °C. Absichtlich NICHT erfasst: "s" (Sekunde) -- zu
hohe Kollisionsgefahr mit der Abkuerzung "s." (siehe) und mit
englischen Dekaden-Schreibweisen wie "1970s".

Sicherheitsregeln gegen Fehltreffer:
- Der Zahl muss ein Wortgrenzen-Zeichen vorausgehen (kein Buchstabe/keine
  Ziffer/kein Unterstrich direkt davor) -- verhindert z. B. einen
  Fehltreffer auf "7m" mitten in der URL-Zeichenfolge ".../77wn7m".
- Der Einheit darf kein weiterer Wortbestandteil folgen (kein Buchstabe/
  keine Ziffer direkt danach) -- verhindert z. B. einen Treffer auf "m"
  in "7 Meter".
- Fenced-Code-Bloecke (``` ... ```, auch ausfuehrbare Chunks), Inline-Code
  (`...`) und Inline-/Display-Mathe ($...$, $$...$$) werden komplett
  uebersprungen -- dort stehen einzelne Buchstaben wie "g", "m", "l", "h"
  haeufig als Variablennamen (z. B. "g=11 Gitterwerte", "N=9"), nicht als
  Einheit.
- Geschweifte Attribut-Klammern ({...}) werden ebenfalls komplett
  uebersprungen -- Bild-/Div-/Span-Attribute wie
  "{width=75%}"/"{width=\"50%\" fig-align=\"center\"}" sind Pandoc-Syntax,
  keine Prosa; ein NNBSP darin wuerde "width=75%" in ungueltiges/anderes
  "width=75 %" veraendern (verifiziert als echter Fehltreffer beim
  Testlauf dieses Skripts).
- Markdown-Links ([Text](url)) und spitze Autolinks (<https://...>) werden
  komplett uebersprungen (Text UND Ziel-URL) -- eine Zahl-Buchstabe-Folge
  in einem URL-Slug kann zufaellig wie eine Einheit aussehen, z. B. der
  Slug ".../wskt-mtcars-1l/..." ("1l" wie ein Liter-Wert). Verifiziert als
  echter Fehltreffer beim Testlauf: ohne diese Ausnahme wurde daraus
  ".../wskt-mtcars-1 l/..." und der Link kaputt gemacht.
- Rohe HTML-Tags (<iframe ...>, <br>, <div ...> etc.) werden ebenfalls
  komplett uebersprungen -- ein HTML-Attribut wie
  '<iframe width="100%" ...>' wuerde sonst zu '<iframe width="100 %" ...>'
  veraendert. Verifiziert als echter Fehltreffer beim ersten Anwendungslauf
  gegen dieses Buch (Datei children/text.qmd).
  BEKANNTE LUECKE: Diese Maskierung ist zeilenbasiert (wie das gesamte
  Skript) und erkennt daher NUR Tags, deren "<" und ">" auf derselben
  Zeile stehen. Ein Tag, dessen Attribute ueber mehrere Zeilen umbrochen
  sind (z. B. "<iframe width=\"100%\" ...\n  src=\"...\"></iframe>"),
  wird NICHT erkannt und die "%"/Einheit auf der ersten Zeile trotzdem
  veraendert -- genau das ist beim ersten Testlauf in children/text.qmd
  passiert (dort per Hand rueckgaengig gemacht, Datei ohnehin nicht im
  aktiven Buch eingebunden). Bei einem mehrzeiligen HTML-Tag mit Einheit/
  Prozent im Attribut vor dem Lauf von Hand pruefen oder die Zeilen
  vorher zusammenfassen.
- Idempotent: ein bereits vorhandenes U+202F wird nicht erneut angefasst
  (der optionale Trenner im Muster matcht nur ein literales ASCII-
  Leerzeichen, nicht generisches \\s, das auch U+202F selbst umfassen
  wuerde).

Nutzung:
    python3 fix_unit_nbsp.py <datei_oder_verzeichnis> [...]
    python3 fix_unit_nbsp.py --dry-run <datei_oder_verzeichnis> [...]

Ohne Argumente wird das aktuelle Verzeichnis rekursiv nach *.qmd und
*.Rmd durchsucht (unter Auslassung von _book, _freeze, *_cache, renv,
.git, node_modules).
"""

import re
import sys
from pathlib import Path

NARROW_NBSP = " "

# Reihenfolge wichtig: laengere/spezifischere Einheiten vor ihren
# Praefixen/Teilmengen (kg vor g, cm/mm/km vor m), sonst wuerde z. B.
# "5 kg" faelschlich schon bei "g" gematcht und "5 k" + "g" auseinandergerissen.
UNITS = [
    "kg", "mg", "kcal",
    "cm", "mm", "km", "ml", "min",
    "°C",
    "m", "l", "g", "h",
    "%",
]

_unit_alt = "|".join(re.escape(u) for u in UNITS)

# (?<!\w) vor der Zahl: verhindert Treffer, wenn direkt davor ein
# Buchstabe/Ziffer/Unterstrich steht (z. B. mitten in einer ID/URL).
# ( ?) matcht NUR ein literales ASCII-Leerzeichen (optional), nicht \s,
# damit ein bereits gesetztes U+202F nicht erneut angefasst wird.
# (?!\w) nach der Einheit: verhindert Treffer auf blossen Praefixen
# ("m" in "Meter", "h" in "heute").
UNIT_RE = re.compile(
    r"(?<!\w)(\d+(?:[.,]\d+)*)( ?)(" + _unit_alt + r")(?!\w)"
)

FENCE_RE = re.compile(r"^\s*(`{3,}|~{3,})")
INLINE_SPLIT_RE = re.compile(
    r"(`[^`]*`|\${1,2}[^$]*\${1,2}|\{[^}]*\}"
    r"|\[[^\]]*\]\([^)]*\)|<https?:[^>]*>|</?[a-zA-Z][^>]*>)"
)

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


def process_line(line: str) -> tuple[str, int]:
    parts = INLINE_SPLIT_RE.split(line)
    total = 0
    for i, part in enumerate(parts):
        if i % 2 == 1:
            continue  # Inline-Code-Span oder Mathe, unveraendert lassen
        new_part, n = UNIT_RE.subn(
            lambda m: m.group(1) + NARROW_NBSP + m.group(3), part
        )
        parts[i] = new_part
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

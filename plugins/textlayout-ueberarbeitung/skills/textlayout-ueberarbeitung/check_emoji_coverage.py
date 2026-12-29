#!/usr/bin/env python3
"""Prueft, ob alle im Buchtext verwendeten Emoji-Sequenzen von der in
specifics/style.tex registrierten luaotfload-Fallback-Schrift (Noto Color
Emoji) abgedeckt sind -- d. h. ob ein echter lualatex-Kompilierlauf keine
"Missing character"-Meldungen fuer sie produziert (siehe Schritt 2 in
SKILL.md).

Das Skript liest den `luaotfload.add_fallback(...)`-Block direkt aus
specifics/style.tex (statt ihn hier zu duplizieren), damit der Check
automatisch mit der tatsaechlichen Konfiguration synchron bleibt, auch
wenn die Fallback-Schrift dort spaeter geaendert wird.

Nutzung:
    python3 check_emoji_coverage.py [--style-tex PFAD] [--mainfont NAME] [pfad ...]

Ohne Pfad-Argumente wird das aktuelle Verzeichnis rekursiv nach *.qmd und
*.Rmd durchsucht (unter Auslassung von _book, _freeze, *_cache, renv,
.git, node_modules). --style-tex Default: specifics/style.tex relativ zum
aktuellen Verzeichnis.

Voraussetzung: lualatex muss im PATH sein (LuaHBTeX, wie im Projekt als
pdf-engine konfiguriert).

Exit-Code 0: alle gefundenen Emoji-Sequenzen werden von der Fallback-
Schrift abgedeckt. Exit-Code 1: mindestens eine Sequenz fehlt oder das
Setup (lualatex/style.tex/Fallback-Font) ist kaputt.
"""

import re
import subprocess
import sys
import tempfile
import unicodedata
from pathlib import Path

EMOJI_RE = re.compile(
    "["
    "\U0001F1E6-\U0001F1FF"  # Flaggen (Regional Indicator)
    "\U0001F300-\U0001FAFF"  # Emoji-Hauptbloecke
    "☀-➿"          # Misc Symbols / Dingbats
    "←-⇿"          # Pfeile
    "⬀-⯿"          # weitere Symbole/Pfeile
    "️"                 # Variation Selector-16
    "‍"                 # ZWJ
    "]+"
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


def collect_emoji(files):
    found = {}
    for f in files:
        try:
            text = f.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        for m in EMOJI_RE.finditer(text):
            found.setdefault(m.group(0), []).append(str(f))
    return found


def extract_fallback_block(style_tex: Path) -> str:
    text = style_tex.read_text(encoding="utf-8")
    marker = text.find("\\directlua")
    while marker != -1:
        brace_start = text.find("{", marker)
        depth = 0
        i = brace_start
        while i < len(text):
            if text[i] == "{":
                depth += 1
            elif text[i] == "}":
                depth -= 1
                if depth == 0:
                    break
            i += 1
        block = text[marker:i + 1]
        if "add_fallback" in block:
            return block
        marker = text.find("\\directlua", i + 1)
    raise ValueError(f"Kein \\directlua-Block mit 'add_fallback' in {style_tex} gefunden")


def build_tex(fallback_block: str, emoji_list: list[str], mainfont: str) -> str:
    body_lines = []
    for i in range(0, len(emoji_list), 15):
        body_lines.append(" ".join(emoji_list[i:i + 15]))
    body = "\n\n".join(body_lines)
    return f"""\\documentclass{{article}}
\\usepackage{{fontspec}}
\\usepackage[margin=1cm]{{geometry}}

{fallback_block}

\\setmainfont{{{mainfont}}}[RawFeature={{fallback=emojifallback}}]

\\begin{{document}}
\\obeylines
{body}
\\end{{document}}
"""


def main(argv: list[str]) -> int:
    args = list(argv)
    style_tex = Path("specifics/style.tex")
    if "--style-tex" in args:
        idx = args.index("--style-tex")
        style_tex = Path(args[idx + 1])
        del args[idx:idx + 2]

    # "Lato" statt einer der tatsaechlichen Buch-Textschriften (Lora/Roboto),
    # weil diese auf Entwicklungsmaschinen oft nicht installiert sind --
    # jede Textschrift ohne eigene Emoji-Glyphen verhaelt sich fuer diesen
    # Zweck gleich. Bekannte Falle: manche Schriften (z. B. Latin Modern
    # Roman) haben KEIN eigenes Glyph fuer ZWJ (U+200D) und schicken es
    # dadurch faelschlich in den Fallback, wo Noto Color Emoji ebenfalls
    # kein eigenstaendig druckbares ZWJ-Glyph hat -- false positive. Mit
    # --mainfont die tatsaechliche Projektschrift testen, falls installiert.
    mainfont = "Lato"
    if "--mainfont" in args:
        idx = args.index("--mainfont")
        mainfont = args[idx + 1]
        del args[idx:idx + 2]

    if not style_tex.exists():
        print(f"FEHLER: {style_tex} nicht gefunden.")
        return 1

    files: list[Path] = []
    if args:
        for a in args:
            p = Path(a)
            files.extend(find_default_files(p)) if p.is_dir() else files.append(p)
    else:
        files.extend(find_default_files(Path(".")))
    files = sorted(set(files))

    found = collect_emoji(files)
    if not found:
        print(f"Keine Emoji-Sequenzen in {len(files)} geprueften Dateien gefunden.")
        return 0
    print(f"{len(found)} eindeutige Emoji-Sequenz(en) in {len(files)} Dateien gefunden.")

    fallback_block = extract_fallback_block(style_tex)
    tex_source = build_tex(fallback_block, sorted(found), mainfont)

    with tempfile.TemporaryDirectory(prefix="emoji-coverage-") as tmp:
        tmp_path = Path(tmp)
        tex_file = tmp_path / "coverage.tex"
        tex_file.write_text(tex_source, encoding="utf-8")
        result = subprocess.run(
            ["lualatex", "-interaction=nonstopmode", "-halt-on-error=false", tex_file.name],
            cwd=tmp_path,
            capture_output=True,
            text=True,
        )
        log = result.stdout + result.stderr
        log_file = tmp_path / "coverage.log"
        if log_file.exists():
            log += "\n" + log_file.read_text(encoding="utf-8", errors="replace")

        missing_cps = sorted(set(re.findall(r"Missing character: There is no (\S+) \(U\+([0-9A-Fa-f]+)\)", log)))

    if not missing_cps:
        print("OK: alle gefundenen Emoji-Sequenzen werden von der Fallback-Schrift abgedeckt "
              "(keine 'Missing character'-Meldung im lualatex-Log).")
        return 0

    print(f"FEHLT: {len(missing_cps)} Codepoint(s) nicht in der Fallback-Schrift gefunden:")
    for char, cp in missing_cps:
        try:
            name = unicodedata.name(char)
        except (ValueError, TypeError):
            name = "?"
        affected = [e for e in found if any(c == char or ord(c) == int(cp, 16) for c in e)]
        print(f"  U+{cp.upper()} {name}  (in: {', '.join(affected[:3])}{' …' if len(affected) > 3 else ''})")
    return 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

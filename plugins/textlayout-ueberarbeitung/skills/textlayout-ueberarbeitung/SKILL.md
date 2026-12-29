---
name: textlayout-ueberarbeitung
description: "Mikrotypografie- und Layout-Überarbeitung des Buchtexts in Quarto-Buchprojekten, konsistent für HTML, LaTeX/PDF und Typst: schmale geschützte Leerzeichen (z. B., Zahl+Einheit), Gedankenstriche, Emojis im PDF, Links als Fußnote, statistische Symbole als LaTeX, Abstand vor $\\square$, deutsche Anführungszeichen im PDF, zu breite Mermaid-/Dot-Diagramme, Okabe-Ito-Farben für S/W-Druck, Abbildungen als eingebettetes PDF im HTML. Benutze ihn, wenn der Nutzer Formatierung, Layout, Typografie, Diagrammbreite oder Druckfarben im Buch überarbeiten will."
---

# Text-Formatierung & Layout-Überarbeitung (Buchtext)

Dieser Skill sammelt Mikrotypografie-/Layout-Korrekturen am Buchtext, die
**gleichzeitig in allen drei Zielformaten** des Projekts funktionieren
müssen: HTML, LaTeX-PDF (lualatex, siehe `render-book.R`) und Typst. Jeder
Schritt wird als eigener, klar abgegrenzter Abschnitt geführt — neue Schritte
werden unten ergänzt, bestehende nicht rückwirkend verändert, außer der
Nutzer korrigiert sie ausdrücklich.

**Format-Falle, die dieser Skill grundsätzlich vermeidet:** Eine reine
Text-Ersetzung vor Pandoc (z. B. über eine `search-replace`-Extension) kann
keine Fallunterscheidung nach Zielformat treffen. Eine Ersetzung wie
`z.B.` → `z.\thinspace B.` ist reines LaTeX und erscheint im HTML- und
Typst-Output als sichtbarer Rohtext statt als Leerzeichen. Das Projekt hat
genau das bereits ausprobiert und wieder verworfen — siehe die
auskommentierte `search-replace:`-Sektion nahe dem Anfang von `_quarto.yml`.
Deshalb: **immer eine Lösung wählen, die als literaler Unicode-Text im
Quelltext steht und von Pandoc unverändert an jeden Writer durchgereicht
wird**, nie eine format-spezifische Syntax (LaTeX-Befehle, HTML-Entities,
Typst-Funktionen) direkt im Fließtext.

## Schritt 1: Geschütztes, schmales Leerzeichen bei mehrteiligen Abkürzungen

**Lösung:** Abkürzungen wie `z.B.` / `z. B.` werden im Quelltext durch
`z.<NNBSP>B.` ersetzt, wobei `<NNBSP>` das Unicode-Zeichen U+202F
(NARROW NO-BREAK SPACE) ist — ein echtes Zeichen im Fließtext, kein
LaTeX-Befehl und keine HTML-Entity.

Das gilt nicht nur für `z.B.`, sondern für alle mehrteiligen deutschen
Abkürzungen dieses Musters. In `fix_narrow_nbsp.py` sind aktuell folgende
Abkürzungen als `ABBREVIATIONS`-Liste hinterlegt (jeweils inkl.
Satzanfangs-Variante mit großgeschriebenem erstem Buchstaben, z. B.
`Z.B.` → `Z. B.`):

| Abkürzung | ausgeschrieben |
|---|---|
| z.B. | zum Beispiel |
| d.h. | das heißt |
| u.a. | und andere / unter anderem |
| o.Ä. | oder Ähnliche(s) |
| u.Ä. | und Ähnliche(s) |
| z.T. | zum Teil |
| u.U. | unter Umständen |
| i.d.R. | in der Regel |
| z.Zt. / z.Z. | zur Zeit |
| s.o. / s.u. | siehe oben / siehe unten |
| u.v.m. | und vieles mehr |
| u.dgl. | und dergleichen |
| v.a. | vor allem |
| m.E. | meines Erachtens |

Mehrteilige Abkürzungen wie `i.d.R.` bekommen zwischen **jedem** Teil ein
NNBSP (`i.<NNBSP>d.<NNBSP>R.`), nicht nur zwischen den ersten beiden
Teilen.

Warum das format-übergreifend funktioniert:

- **HTML:** alle gängigen Browser stellen U+202F als schmales,
  nicht-umbrechbares Leerzeichen dar.
- **LaTeX/PDF (lualatex, UTF-8-nativ mit fontspec):** U+202F hat nicht den
  TeX-Catcode 10 (Leerzeichen) wie ein ASCII-Space, wird von TeX also nicht
  als Umbruchstelle behandelt, sondern als normales Glyph aus der aktuellen
  Schrift gesetzt. Gängige Textschriften enthalten ein schmales Glyph für
  diesen Codepoint.
- **Typst:** ebenfalls Unicode-nativ, verhält sich analog — kein
  Format-Override nötig.

**Umsetzung (Skript, respektiert Code-Chunks/Inline-Code):**

Manuelles Suchen-und-Ersetzen ist riskant, weil `z.B.` auch innerhalb von
R-Code-Chunks, Inline-Code (`` `...` ``) oder Code-Kommentaren auftauchen
könnte und dort nicht angefasst werden darf. Deshalb `fix_narrow_nbsp.py`
verwenden (liegt neben dieser Datei):

```bash
# Vorschau ohne zu schreiben:
python3 <pfad-zu-diesem-skill>/fix_narrow_nbsp.py --dry-run .

# Tatsächlich anwenden (Standard: rekursiv über *.qmd/*.Rmd im
# aktuellen Verzeichnis, überspringt _book/_freeze/*_cache/renv/.git):
python3 <pfad-zu-diesem-skill>/fix_narrow_nbsp.py .
```

Das Skript:

- überspringt Fenced-Code-Blöcke (` ``` `, inkl. ausführbarer Chunks wie
  ` ```{r} `) und Inline-Code-Spans (`` `...` ``) vollständig,
- ist idempotent — bereits vorhandene U+202F-Stellen werden nicht erneut
  angefasst, ein zweiter Lauf liefert 0 Ersetzungen,
- deckt alle Abkürzungen aus der Tabelle oben ab, jeweils sowohl in
  Satzmitte als auch mit großgeschriebenem erstem Buchstaben am
  Satzanfang.

**Nach dem Lauf:**

1. `git diff --stat` prüfen, ob die Änderungen plausibel über die
   erwarteten Kapitel/Dateien verteilt sind (keine Treffer in `_freeze/`,
   `R-code-for-all-chapters/` o. Ä.).
2. Stichprobenartig 2–3 geänderte Stellen im Diff ansehen, um
   sicherzustellen, dass kein Code-Chunk versehentlich getroffen wurde.
3. HTML rendern (`quarto render --to html`, ggf. nur eines der betroffenen
   Kapitel) und im Editor/Diff kontrollieren, dass das Leerzeichen nicht
   umgebrochen wird — bei sehr wenigen aktivierten Formaten (aktuell nur
   `html` in `_quarto.yml` aktiv, `pdf`/Typst sind bei Bedarf separat zu
   aktivieren) reicht das HTML-Rendering als Stichprobe; ist ein
   PDF- oder Typst-Format aktiv, dort zusätzlich stichprobenartig prüfen.
4. **Nicht** die auskommentierte `search-replace:`-Sektion in `_quarto.yml`
   reaktivieren — sie ist durch diesen Skill obsolet und würde bei
   HTML/Typst wieder kaputten Rohtext erzeugen.

## Schritt 2: Farbige Emoji-Darstellung im LaTeX-PDF

**Ausgangslage:** Der Buchtext enthält literale Unicode-Emoji (57
unterschiedliche Sequenzen im eigentlichen Buchtext, Stand der Umsetzung —
auch Mehrzeichen-ZWJ-Sequenzen wie 🧑‍🏫), teils in `##`-Überschriften (landen
im PDF als hyperref-Bookmarks/TOC-Einträge) und teils in R-Code-Kommentaren
innerhalb von Chunks (landen in der `Highlighting`/`Verbatim`-Umgebung).
`mainfont`/`sansfont`/`monofont` (Lora/Lato/Roboto) enthalten keine
Emoji-Glyphen, HTML zeigt sie über die System-Emoji-Schrift des Browsers
trotzdem korrekt an — nur das LaTeX/PDF-Backend brauchte eine Lösung.

**Lösung:** In `specifics/style.tex` wird per `\directlua` eine
luaotfload-Fallback-Schriftklasse `emojifallback` registriert, die auf
`Noto Color Emoji` zeigt (lokal installiert, `mode=harf` aktiviert
HarfBuzz-Shaping für Farbglyphen). Aktiviert wird sie NICHT global,
sondern pro Schrift über `mainfontoptions`/`sansfontoptions`/
`monofontoptions: ["RawFeature={fallback=emojifallback}"]` in den
`pdf`/`titlepage-pdf`-Formatblöcken von `_quarto.yml` (aktuell wie der Rest
dieser Blöcke auskommentiert, da PDF-Output derzeit nicht aktiv ist —
beim Aktivieren einfach mit auskommentieren).

**Bewusst NICHT verwendet:** ein LuaTeX-`process_input_buffer`-Callback,
der Emoji-Zeichenfolgen im rohen Eingabepuffer erkennt und in
`\begingroup\emojifont ... \endgroup` einwickelt. Das rendert zwar auch
ZWJ-Sequenzen als ein sauber fusioniertes Glyph statt mehrerer
Einzelsymbole (getestet, funktioniert isoliert einwandfrei) — greift aber
VOR jeder TeX-Verarbeitung in den rohen Zeilentext ein und beschädigt
dadurch nachweislich sowohl PDF-Bookmark-Strings (`hyperref`/
`\pdfstringdef` in Überschriften) als auch den catcode-sensitiven Inhalt
von `Highlighting`/`Verbatim`-Umgebungen (Code-Kommentare mit Emoji). Der
reine Glyph-Fallback über `luaotfload.add_fallback` greift dagegen erst
beim Shaping der bereits fertig verarbeiteten Glyphen und wirkt deshalb
kontextunabhängig überall korrekt — Kompromiss: ZWJ-Emoji (Person + Beruf
+ Geschlecht) erscheinen dabei als mehrere nebeneinanderstehende
Einzelsymbole statt als ein fusioniertes Emoji, bleiben inhaltlich aber
eindeutig erkennbar. Für dieses Buch mit vielen Personen-ZWJ-Emoji als
didaktische Marker ein akzeptierter Trade-off zugunsten von Robustheit.

**Verifikation — Coverage-Check-Skript (bei jeder neuen/geänderten
Emoji-Nutzung im Buch erneut laufen lassen):**

`check_emoji_coverage.py` (liegt neben dieser Datei) automatisiert genau
das, was bei der Erstumsetzung manuell gemacht wurde:

```bash
python3 <pfad-zu-diesem-skill>/check_emoji_coverage.py
```

- extrahiert alle literalen Emoji-Sequenzen aus `*.qmd`/`*.Rmd` im
  aktuellen Verzeichnis (rekursiv, **inklusive** Code-Chunks/-Kommentaren —
  anders als `fix_narrow_nbsp.py` in Schritt 1 ist hier kein Ausschluss
  von Fenced-Code-Blöcken nötig, weil es nicht um Text-Ersetzung geht,
  sondern nur um Glyph-Abdeckung),
- liest den `luaotfload.add_fallback(...)`-Block direkt aus
  `specifics/style.tex` aus (bleibt dadurch automatisch synchron, auch
  wenn die Fallback-Schrift dort später geändert wird),
- kompiliert damit ein Minimaldokument via `lualatex` und wertet das Log
  auf `Missing character`-Meldungen aus,
- meldet pro fehlendem Codepoint den Unicode-Namen und Beispieldateien.

  Standard-Testschrift ist `Lato` (mit `--mainfont NAME` änderbar), **nicht**
  `mainfont: Lora` aus `_quarto.yml` — Lora/Roboto sind auf vielen
  Entwicklungsmaschinen (auch dieser) nicht installiert. Lato genügt für den
  Zweck, weil jede Textschrift ohne eigene Emoji-Glyphen sich gleich
  verhält. **Falle, auf die man dabei stoßen kann:** manche Schriften (z. B.
  `Latin Modern Roman`) haben kein eigenes Glyph für ZWJ (U+200D) und
  schicken es dadurch fälschlich in den Fallback, wo `Noto Color Emoji`
  ebenfalls kein eigenständig druckbares ZWJ-Glyph hat → falscher Treffer
  „U+200D fehlt". Das ist kein echtes Coverage-Problem, sondern ein
  Artefakt der gewählten Testschrift — mit `Lato` (oder einer anderen
  regulären Textschrift, die ZWJ selbst abfängt) tritt es nicht auf.

- **Wichtige Falle bei der Dateisuche, die die Erstumsetzung selbst
  hereingelegt hat:** ein naiver `glob.glob("**/*.qmd", recursive=True)`
  ohne Ausschluss von `renv/` findet in diesem Projekt auch 457
  Vignette-Dateien fremder R-Pakete (`renv/library/.../doc/*.qmd`) — diese
  enthielten selbst Emoji und haben die ursprüngliche Zählung (139
  „Buch"-Emoji-Sequenzen) verfälscht; nach korrektem Ausschluss von
  `renv/`, `_book/`, `_freeze/`, `.git/`, `node_modules/` sind es tatsächlich
  57. `check_emoji_coverage.py` schließt diese Verzeichnisse standardmäßig
  aus — bei Nutzung in einem anderen Projekt mit anderem Paketmanager
  (`node_modules/`, `venv/`, …) die Ausschlussliste im Skript
  (`SKIP_DIRS`) bei Bedarf ergänzen.

**Zusätzlich bei größeren Änderungen** (z. B. neuer Fallback-Mechanismus,
nicht nur neue Emoji): einmal in einem realistischeren Testdokument (mit
`hyperref`, `fvextra`/`Highlighting`-Umgebung, einer Überschrift mit Emoji)
kompilieren und die gerenderte Seite **visuell** prüfen (z. B.
`pdftoppm -png` + Bild ansehen) — der Coverage-Check allein sieht nur
fehlende Glyphen, keine Bookmark-/Verbatim-Beschädigung durch einen
fehlerhaften Fallback-Mechanismus.

## Schritt 3: Gedankenstrich statt kurzem Bindestrich

**Ausgangslage:** Der Buchtext verwendet an vielen Stellen einen von
Leerzeichen umgebenen kurzen Bindestrich (`-`) als Gedankenstrich (z. B.
„Kausale Interpretation - und damit Entscheidungen"). Typografisch korrekt
ist hier ein Halbgeviertstrich (En-Dash, `–`, U+2013) — **nicht** der
längere Geviertstrich (Em-Dash, `—`, U+2014), der im Deutschen für diesen
Zweck unüblich ist.

**Lösung:** Im Quelltext wird `--` (zwei Bindestriche) statt eines
einzelnen `-` gesetzt. Das ist reine Pandoc-Markdown-Syntax (die
`smart`-Extension, in Quarto standardmäßig aktiv und in `_quarto.yml`
nirgends deaktiviert) und **kein** format-spezifischer Rohtext — anders als
etwa `z.\thinspace B.` in Schritt 1 funktioniert das deshalb gleichermaßen
in allen Zielformaten, ohne Format-Weiche:

- **HTML:** Pandoc gibt direkt das Unicode-Zeichen `–` aus.
- **LaTeX/PDF (lualatex):** `--` bleibt im Quelltext stehen; die TeX-Engine
  setzt es über die klassische Ligatur als En-Dash-Glyph — verifiziert
  sowohl per `pandoc -t latex` (Ausgabe enthält weiterhin `--`) als auch per
  echtem lualatex-Kompilat + visueller Kontrolle des gerenderten PDFs.
- `---` (drei Bindestriche) würde einen Em-Dash erzeugen und wird bewusst
  vermieden.

**Umsetzung (Skript, respektiert Code-Chunks/Inline-Code/Mathe):**

```bash
# Vorschau ohne zu schreiben:
python3 <pfad-zu-diesem-skill>/fix_dash.py --dry-run .

# Tatsächlich anwenden:
python3 <pfad-zu-diesem-skill>/fix_dash.py .
```

Das Skript wandelt nur ein von Leerzeichen umgebenes `-` (`word - word`) um
und lässt in Ruhe:

- Fenced-Code-Blöcke und Inline-Code (wie in Schritt 1),
- Inline-/Display-Math (`$...$`, `$$...$$`) sowie rohe LaTeX-Mathe-Umgebungen
  ohne `$`-Delimiter (`\begin{aligned}...\end{aligned}` u. Ä.) — dort ist
  `-` ein LaTeX-Minus, kein Gedankenstrich (Falle, auf die die
  Erstumsetzung gestoßen ist: eine `\begin{aligned}`-Umgebung ohne
  `$`-Delimiter wurde zunächst nicht erkannt und ein Rechenausdruck wie
  `Pr(S_1B) + Pr(S_2B) - Pr(...)` fälschlich umgewandelt),
- Bindestriche am Zeilenanfang (Listenpunkte `- Text`, Tabellen-Trennzeilen
  `| ---- |`),
- Ergänzungsbindestriche mit Leerzeichen nur auf einer Seite (`bzw.
  -rechnung`, `zwischen -10000 und ...`) — hier wird mindestens ein
  Leerzeichen/Zeilenumbruch direkt NACH dem Bindestrich verlangt,
- alleinstehende Tabellenzellen `| - |` (Platzhalter für „keine Angabe").

**Nach dem Lauf:** wie in Schritt 1 `git diff --stat` und stichprobenartig
den Diff ansehen, dann HTML rendern (`quarto render --to html`) und
optional ein PDF-Kompilat stichprobenartig visuell prüfen.

## Schritt 4: Druckfreundliche Links (URL als Fußnote)

**Ausgangslage:** Links wie `[Hier](url) finden Sie ...` sind am Bildschirm
(HTML, auch PDF) praktisch — man klickt einfach. Im gedruckten Buch (Papier)
ist der Linktext aber eine Sackgasse: Weder ist die Zieladresse sichtbar,
noch ist sie abtippbar. Das gilt nicht nur für generische Linktexte wie
"Hier"/"hier", sondern für **jeden** externen Prosa-Link — auch ein
beschreibender Linktext wie `[App der Brown University](url)` verrät einem
Papierleser nicht die tatsächliche Adresse.

**Lösung:** Die URL zusätzlich als Fußnote in Klartext (`<url>`) anhängen,
direkt hinter dem Link (nicht erst am Satzende):

```markdown
[Hier](https://example.com/seite)^[<https://example.com/seite>] finden Sie einen Überblick.
```

Das ist reine Pandoc-Markdown-Syntax (keine Format-Weiche nötig, funktioniert
in HTML und LaTeX/PDF gleich):

- **HTML:** Der Link bleibt klickbar, die Fußnote fällt als kleine
  hochgestellte Zahl kaum auf.
- **LaTeX/PDF:** Der Link wird weiterhin als Hyperlink gesetzt (klickbar im
  PDF-Viewer), zusätzlich erscheint die Fußnote am Seitenende mit der
  Klartext-URL — genau das, was ein Papierleser zum Abtippen braucht.

(Die Erstumsetzung hatte die Fußnote noch ans Satzende statt direkt an den
Link gehängt, s. `git log`-Historie; das Automatik-Skript unten setzt sie
direkt hinter den Link, das ist eindeutiger bei mehreren Links im selben
Satz und lässt sich zuverlässig automatisieren.)

**Was bewusst KEINE Fußnote bekommt:**

- **Interne Begleit-Domains des Autors:** `datenwerk.netlify.app` und
  `sebastiansauer.github.io` (das "Datenwerk" — Blog-/Post-Sammlung mit
  Vertiefungsmaterial desselben Autors, sehr häufig als lange Linklisten am
  Kapitelende verwendet). Diese Verweise sind Teil des Autoren-Ökosystems um
  das Buch herum und werden hier wie interne Links behandelt.
  **Nicht** intern (bekommen also die Fußnote) sind dagegen
  `statistik1.netlify.app` (das separate Begleitbuch "Statistik 1"),
  `hinweisbuch.netlify.app` und `qm2-tutorium.netlify.app`.
- **Video-Links:** Domains `youtube.com` / `youtu.be` — eine URL zu einem
  YouTube-Video ist für den Papierdruck ohnehin nicht sinnvoll abtippbar/
  nutzbar.
- **Bild-/Badge-Links:** Links, deren "Linktext" selbst ein Bild ist (z. B.
  `[![DOI](badge.svg)](url)`), haben keinen sichtbaren Lesetext, an den eine
  Fußnote andocken könnte.

**Sonderfälle, auf die die Erstumsetzung gestoßen ist:**

- Steckt der Link bereits *innerhalb* einer bestehenden Fußnote (z. B.
  `^[s. Details [hier](url).]` oder `^[Wie Jonas [Name](url) erklärt, ...]`),
  bringt eine zweite, verschachtelte Fußnote nichts — dort stattdessen den
  Linktext direkt durch die sichtbare URL ersetzen:
  `^[s. Details unter Name (<url>) erklärt, ...]`.
- Hat der Satz mit dem Link bereits eine *andere* Fußnote (z. B. eine
  Erklärung), zusätzlich eine zweite, eigene Fußnote mit der URL setzen
  (`...^[<url>] ^[andere Fußnote...]`) — zwei direkt aufeinanderfolgende
  `^[...]`-Fußnoten sind gültiges Pandoc-Markdown und werden getrennt
  nummeriert.
- Hat der Link schon eine eigene URL-Fußnote direkt danach oder etwas
  später im selben Satz (z. B. aus einem früheren Lauf), nicht doppelt
  anhängen.

**Umsetzung (Skript, respektiert Fenced-Code-Blöcke/Inline-Code):**

`add_link_footnotes.py` (liegt neben dieser Datei) automatisiert die drei
obigen Regeln (interne Domains/Video/Badge ausschließen,
verschachtelte Fußnoten auflösen statt duplizieren, bereits vorhandene
Fußnoten nicht doppelt setzen):

```bash
# Vorschau ohne zu schreiben:
python3 <pfad-zu-diesem-skill>/add_link_footnotes.py --dry-run datei1.qmd datei2.qmd ...

# Tatsächlich anwenden:
python3 <pfad-zu-diesem-skill>/add_link_footnotes.py datei1.qmd datei2.qmd ...
```

Anders als `fix_narrow_nbsp.py`/`fix_dash.py`/`fix_square_space.py` nimmt
dieses Skript explizit eine Dateiliste entgegen statt selbst rekursiv zu
suchen — weil hier vorher entschieden werden muss, welche Dateien
überhaupt zum **aktiven** Buch gehören (s. u.), nicht jede `*.qmd`-Datei im
Repo.

**Wichtige Falle bei der Regex-Erkennung von Links:** Ein einfaches
`\[([^\]\n]+)\]\(url\)`-Muster erkennt einen Link fälschlich schon an der
öffnenden Klammer `^[` einer umgebenden Fußnote, wenn deren Text einen
verschachtelten Link enthält (z. B. `^[Wie Jonas [Name](url) erklärt]`) —
die gierige Textgruppe frisst dann bis zur inneren schließenden Klammer und
"verschluckt" dabei die eigentliche Fußnotenklammer beim Wiederaufbau des
Texts. Der Fix ist ein negativer Lookbehind `(?<!\^)` vor der öffnenden
Klammer des Links, s. `LINK_RE` in `add_link_footnotes.py`.

**Welche Dateien gehören zum aktiven Buch:** `_quarto.yml`s `book.chapters`
ist die Quelle der Wahrheit (s. CLAUDE.md) — auskommentierte Kapitel (z. B.
`# - 0700-ppv.qmd`) und `slides/*.qmd` gehören NICHT zum aktiven Render.
Per `{{< include ... >}}` eingebundene `children/*.qmd`-Dateien gehören
dazu, andere `children/*.qmd`-Dateien (nirgends per `include` referenziert)
sind tote Dateien und können ignoriert werden — mit
`grep -rn "{{< include" *.qmd` prüfen, welche `children/`-Dateien
tatsächlich eingebunden sind.

Um auch beschreibende (nicht nur "hier"-artige) Linktexte zu finden, reicht
ein einfacher `grep '\[[Hh]ier\]'` nicht mehr aus — alle externen Links in
den aktiven Dateien durchsuchen:

```bash
grep -rn '\[[^]]*\](https\?://' --include="*.qmd" <aktive-dateien>
```

**Nach dem Lauf:** `git diff` durchsehen, für alle geänderten Dateien
`pandoc datei.qmd -f markdown -t markdown -o /dev/null` auf neue
Syntaxfehler prüfen (bestehende `Div ... unclosed`-Warnungen sind meist
vorbestehend — mit `git show HEAD:datei.qmd | pandoc ...` gegenchecken, ob
die Warnung schon vor der eigenen Änderung da war), dann
`quarto render --to html` und im Render nachsehen, dass die neuen
Fußnoten als eigene, korrekt nummerierte Fußnoten erscheinen.

## Schritt 5: Statistische Symbole als LaTeX-Mathe statt Unicode

**Ausgangslage:** An manchen Stellen im Buchtext stehen statistische
Formeln/Hypothesen mit Unicode-Sonderzeichen statt LaTeX-Mathe, z. B.
„H₀: μ = 100" (mit Unicode-Subskript-Null `₀` und griechischem `μ` als
literale Zeichen, außerhalb von `$...$`). Das funktioniert zwar in HTML
meist einigermaßen (abhängig von Schriftabdeckung), ist aber inkonsistent
zum Rest des Buchs (das griechische Buchstaben und Subskripte sonst
durchgängig als `$\mu$`, `$\pi$`, `$\mu_1$` etc. in LaTeX-Mathe setzt, s.
z. B. `tbl-kennwerte` in `0250-inferenz.qmd`) und im LaTeX/PDF-Export
potenziell fragil (Unicode-Subskriptziffern wie `₀`/`₁`/`₂` sind eigene
Codepoints, keine automatische Tiefstellung, und hängen von
Font-Coverage/Fallback ab wie in Schritt 2 beschrieben).

**Lösung:** Solche Fundstellen in reguläre Inline-Mathe umwandeln:

- `H₀` → `H_0` (innerhalb `$...$`)
- Unicode-Subskriptziffern (`₀ ₁ ₂ ₃ ₄ ...`) → LaTeX-Subskript `_0 _1 _2 …`
- griechische Unicode-Buchstaben (`μ β ρ π σ` …) → LaTeX-Makros `\mu \beta
  \rho \pi \sigma` …
- Hochstellungen wie `²` in diesem Kontext (Varianz `σ²`) → `^2`

Beispiel (`0250-inferenz.qmd`, Liste der Nullhypothesen):

```markdown
A) H₀: μ = 100
```
wird zu
```markdown
A) $H_0: \mu = 100$
```

Ganze Zeile/Ausdruck in `$...$` einschließen (nicht nur die
Sonderzeichen), damit z. B. `μ₁ = μ₂` als zusammenhängender Mathe-Ausdruck
`$\mu_1 = \mu_2$` gesetzt wird statt als Mischung aus Text und
Einzel-Mathe-Schnipseln.

**Umsetzung:** Kein Automatik-Skript (Fundstellen sind selten und
kontextabhängig, z. B. ob bereits Mathe-Delimiter vorhanden sind).
Fundstellen suchen mit:

```bash
grep -rn '[₀₁₂₃₄₅₆₇₈₉]\|[μβρσπ]' --include="*.qmd" . | grep -v '\$'
```

(zweiter `grep -v '\$'` filtert Zeilen heraus, die bereits in
`$...$`-Mathe stehen — dort sind griechische Buchstaben als LaTeX-Makro
zu erwarten, keine Unicode-Literale).

**Nach dem Lauf:** `quarto render --to html` fürs betroffene Kapitel und
im Render prüfen, dass die Mathe-Ausdrücke korrekt gesetzt sind (kursiv,
kein sichtbarer `$`-Rohtext).

## Schritt 6: Leerzeichen vor dem Aufgaben-Ende-Marker "$\square$"

**Ausgangslage:** Das Buch markiert das Ende von Aufgaben/Beispielen/
Definitionen mit `$\square$`. An vielen Stellen steht dieser Marker direkt
ohne Leerzeichen hinter dem letzten Satzzeichen, z. B.
`...begnügen.$\square$` statt `...begnügen. $\square$`. Das ist nicht nur
typografisch inkonsistent (der Rest des Buchs setzt meist ein Leerzeichen
davor), sondern potenziell riskant für Pandoc: Wenn unmittelbar davor
bereits Inline-Mathe endet (`...=2/7$$\square$` bzw. `$P(...)$.$\square$`
knapp danach), können zwei direkt aneinanderstoßende `$`-Delimiter als
`$$`-Display-Math-Grenze fehlinterpretiert werden statt als zwei getrennte
Inline-Mathe-Spans.

**Lösung:** Vor jedem `$\square$`, dem kein Leerzeichen vorausgeht, ein
Leerzeichen einfügen.

**Umsetzung (Skript, respektiert Inline-Code):**

```bash
# Vorschau ohne zu schreiben:
python3 <pfad-zu-diesem-skill>/fix_square_space.py --dry-run .

# Tatsächlich anwenden:
python3 <pfad-zu-diesem-skill>/fix_square_space.py .
```

Das Skript ist idempotent (bereits korrekt gesetzte `$\square$` mit
vorhandenem Leerzeichen bleiben unverändert) und lässt Fenced-Code-Blöcke
sowie Inline-Code-Spans in Ruhe wie die Skripte aus Schritt 1/3. Anders als
bei Schritt 3 (Gedankenstrich) muss hier **kein** Mathe-Ausschluss
gemacht werden — der Marker `$\square$` selbst ist immer Mathe, ein
Leerzeichen davor ist nie ein LaTeX-Minus-Fall.

**Verifikation nach dem Lauf:**

```bash
grep -rnP '\S\$\\square\$' --include="*.qmd" --include="*.Rmd" . \
  | grep -vE '_book/|_freeze/|renv/|\.git/'
```

sollte leer sein (kein `$\square$` mehr ohne vorangehendes Leerzeichen).
Danach wie üblich `git diff --stat` prüfen und `quarto render --to html`
für ein betroffenes Kapitel.

## Schritt 7: Deutsche Anführungszeichen — nur LaTeX/PDF, HTML bewusst ausgenommen

**Ausgangslage:** Gerade Anführungszeichen `"..."` im Quelltext werden von
Pandocs `smart`-Extension automatisch in typografische Zeichen umgewandelt
— aber **immer im englischen Stil** (“…”), unabhängig von `lang: de`. Das
gilt für HTML-Output grundsätzlich (verifiziert auch am Begleitbuch
"Statistik1" desselben Autors: dort sind nur 7 Stellen buchweit von Hand
mit echten „…"-Zeichen geschrieben, der große Rest zeigt trotz `lang: de`
ebenfalls englische Anführungszeichen im gerenderten HTML — das Projekt
hat das Problem also NICHT wirklich gelöst, anders als zunächst vermutet).

**Bewusste Entscheidung für dieses Projekt:** Nutzer-Vorgabe war explizit,
für HTML auf eine Lösung zu verzichten (ein Such-Ersetzen-Skript für
Prosa-Anführungszeichen wäre riskant, weil `"` im Quelltext auch für
Attribute wie `{width="50%"}`, Link-Titel `(url "Titel")`, YAML-
Frontmatter und R-Chunk-Optionen steht, die NICHT angefasst werden
dürfen) — und **nur** die LaTeX/PDF-Ausgabe zu fixen, wo es einen
sauberen, risikofreien Mechanismus ohne Text-Ersetzung gibt.

**Lösung (nur LaTeX/PDF):** Pandocs Metadaten-Variable `csquotes: true`
lässt den LaTeX-Writer Anführungszeichen als `\enquote{...}` statt als
literale Unicode-Zeichen ausgeben (verifiziert: `pandoc --variable
csquotes=true` wandelt `"Text"` zu `\enquote{Text}`). Das LaTeX-Paket
`csquotes` erkennt über die von `lang: de` automatisch geladene
babel-Sprache den korrekten Stil und rendert `\enquote{}` dann als
„Text" statt "Text".

**Umsetzung in diesem Projekt:** Beide PDF-Formatblöcke in `_quarto.yml`
(`titlepage-pdf:` und `pdf:`) enthielten `csquotes: true` bereits als
auskommentierte Zeile (Teil der insgesamt deaktivierten PDF-Blöcke,
s. CLAUDE.md: PDF-Output ist aktuell nicht aktiv). `specifics/style.tex`
lädt bereits `\usepackage{csquotes}` (unconditional, nicht auskommentiert)
— das Paket alleine hat aber KEINEN Effekt ohne die
`csquotes: true`-Variable, die Pandoc erst dazu bringt, `\enquote{}`
statt literaler Zeichen auszugeben. Ergänzt wurden nur erklärende
Kommentare an beiden Stellen (in `_quarto.yml` bei beiden `csquotes:
true`-Zeilen, in `specifics/style.tex` beim `\usepackage{csquotes}`) —
keine funktionale Änderung, da die PDF-Blöcke weiterhin deaktiviert
bleiben; die Lösung greift automatisch, sobald der PDF-Build reaktiviert
wird.

**Falle für andere Projekte:** `\usepackage[german, provide=*]{babel}`
NICHT zusätzlich manuell in `style.tex`/`include-in-header` laden, wenn
`lang:` in `_quarto.yml` gesetzt ist — Quarto hängt dafür bereits
automatisch `\usepackage[...]{babel}` mit der richtigen Sprachoption ins
Template (s. `latex.common`-Template, `$if(lang)$`-Block); ein zweites,
manuelles Laden kollidiert. In diesem Projekt ist die babel-Zeile in
`style.tex` deshalb bereits auskommentiert.

## Schritt 8: Geschütztes, schmales Leerzeichen zwischen Zahl und Maßeinheit

**Ausgangslage:** Im Buchtext stehen Zahl-Einheit-Paare wie „500 g",
„45kg", „155 cm", „95%" uneinheitlich — mal mit normalem Leerzeichen,
mal ganz ohne, mal (selten) schon mit Schmalzeichen. Typografisch korrekt
ist ein schmales, geschütztes Leerzeichen zwischen Zahl und Einheit,
und zwar **genau eines** — kein normales (breites) Leerzeichen zusätzlich
oder statt des schmalen.

**Lösung:** Dasselbe Muster wie in Schritt 1: das Unicode-Zeichen U+202F
(NARROW NO-BREAK SPACE) literal im Quelltext zwischen Zahl und Einheit
setzen, `500g`/`500 g` → `500<NNBSP>g`. Funktioniert aus denselben
Gründen format-übergreifend (HTML/LaTeX/Typst), s. Begründung in Schritt 1.

**Erfasste Einheiten** (in `fix_unit_nbsp.py` als `UNITS`-Liste
hinterlegt, Reihenfolge wichtig — längere/spezifischere Einheiten vor
ihren Präfixen, sonst würde z. B. „5 kg" schon bei „g" zerrissen):

| Einheit | Bedeutung |
|---|---|
| kg | Kilogramm |
| mg | Milligramm |
| kcal | Kilokalorie |
| cm | Zentimeter |
| mm | Millimeter |
| km | Kilometer |
| ml | Milliliter |
| min | Minute |
| °C | Grad Celsius |
| m | Meter |
| l | Liter |
| g | Gramm |
| h | Stunde |
| % | Prozent |

**Bewusst NICHT erfasst:** `s` (Sekunde) — zu hohe Kollisionsgefahr mit
der Abkürzung „s." (siehe, z. B. „... 2/3, s. @lst-bayes1") und mit
englischen Dekaden-Schreibweisen wie „1970s". Wer im eigenen Projekt
Sekunden als Einheit zuverlässig braucht, müsste das kontextabhängig von
Hand prüfen statt automatisiert zu ersetzen.

**Ebenfalls bewusst NICHT erfasst: Platzhalter-Buchstaben statt Ziffern
vor der Einheit**, z. B. „x%"/„x %" in generischer Beispielprosa wie
„Die Wahrscheinlichkeit von A ist x %" (gemeint: ein beliebiger
Prozentwert, kein konkreter). `UNIT_RE` verlangt zwingend `\d+` vor der
Einheit — ein einzelner Buchstabe wird nie getroffen. Eine Erweiterung
auf „ein Buchstabe vor %" wurde geprüft und verworfen: Testlauf gegen
dieses Buch zeigt echte Fehltreffer auf den R-Pipe-Operator `%>%`
(„d %>%" — das „d" davor ist ein Objektname, keine Zahl) und auf
Prozent-kodierte URL-Zeichenfolgen wie „bayes-in-f%C3%BCnf-minuten"
(der Buchstabe direkt vor „%" ist dort Teil des URL-Slugs). Solche
Stellen von Hand korrigieren, nicht automatisiert.

**Sicherheitsregeln gegen Fehltreffer** (alle beim Testlauf gegen dieses
Buch verifiziert, s. u.):

- Der Zahl muss ein Wortgrenzen-Zeichen vorausgehen (kein Buchstabe/keine
  Ziffer/kein Unterstrich direkt davor) — verhindert z. B. einen Treffer
  auf „7m" mitten in der Zeichenfolge einer Bild-URL wie
  `.../77wn7m`.
- Der Einheit darf kein weiterer Wortbestandteil folgen — verhindert
  einen Treffer auf „m" in „Meter" oder „h" in „heute".
- Geschweifte Attribut-Klammern (`{...}`) werden komplett übersprungen —
  Pandoc-Attribute wie `{width="50%"}`/`{width=75%}` sind Syntax, keine
  Prosa; ein NNBSP darin würde `width="50%"` in ein anderes,
  möglicherweise kaputtes `width="50 %"` verändern. **Echter Fehltreffer
  beim ersten Testlauf gegen dieses Buch**, mit diesem Ausschluss
  behoben.
- Markdown-Links (`[Text](url)`) und spitze Autolinks (`<https://...>`)
  werden komplett übersprungen (Text UND Ziel-URL) — eine
  Zahl-Buchstabe-Folge in einem URL-Slug kann zufällig wie eine Einheit
  aussehen. **Ebenfalls ein echter Fehltreffer beim ersten Testlauf:**
  der Slug `.../wskt-mtcars-1l/...` wurde ohne diesen Ausschluss zu
  `.../wskt-mtcars-1 l/...` zerrissen.
- Fenced-Code-Blöcke, Inline-Code (`` `...` ``) und Inline-/Display-Mathe
  (`$...$`, `$$...$$`) werden übersprungen wie in Schritt 1/3/6 — dort
  stehen einzelne Buchstaben wie `g`, `m`, `l`, `h` häufig als
  Variablennamen (`g=11 Gitterwerte`, `N=9`), nicht als Einheit.
- Rohe HTML-Tags (`<iframe ...>`, `<br>`, `<div ...>` etc.) werden ebenfalls
  übersprungen — ein Attribut wie `<iframe width="100%" ...>` würde sonst
  zu `<iframe width="100 %" ...>`. **Bekannte Lücke:** Diese Maskierung ist
  zeilenbasiert; ein Tag, dessen `<` und `>` über mehrere Zeilen verteilt
  sind, wird nicht erkannt. Genau das passierte beim ersten Testlauf in
  `children/text.qmd` (mehrzeiliges `<iframe ...>`), von Hand rückgängig
  gemacht — die Datei ist ohnehin nicht ins aktive Buch eingebunden. Vor
  einem Lauf kurz nach mehrzeiligen HTML-Tags mit Einheiten/Prozent
  suchen: `grep -rn '<[a-zA-Z][^>]*$' --include="*.qmd" --include="*.Rmd" .`

**Falle, auf die man beim NNBSP-Zeichen selbst stoßen kann:** Das
Zeichen U+202F sieht in den meisten Editoren/Terminals identisch zu
einem normalen Leerzeichen aus. Bei der Ersteinrichtung dieses Skripts
ist genau das passiert — die `NARROW_NBSP`-Konstante wurde versehentlich
mit einem normalen ASCII-Leerzeichen (U+0020) statt U+202F geschrieben,
was beim ersten Lauf unbemerkt blieb (das Skript "funktionierte"
sichtbar), aber die Idempotenz brach: ein zweiter Lauf über bereits
"korrigierten" Text fand erneut exakt dieselbe Trefferzahl, weil gar
kein Schmalzeichen gesetzt worden war. **Nach jeder Änderung an diesem
Skript zwingend prüfen:**

```bash
python3 -c "print([hex(ord(c)) for c in open('fix_unit_nbsp.py', encoding='utf-8').read().split('NARROW_NBSP = \"')[1].split('\"')[0]])"
```
sollte `['0x202f']` ausgeben, nicht `['0x20']`.

**Umsetzung (Skript, respektiert Code-Chunks/Inline-Code/Mathe/Attribute/Links):**

```bash
# Vorschau ohne zu schreiben:
python3 <pfad-zu-diesem-skill>/fix_unit_nbsp.py --dry-run .

# Tatsächlich anwenden:
python3 <pfad-zu-diesem-skill>/fix_unit_nbsp.py .
```

Ist idempotent (ein zweiter Lauf über bereits korrigierten Text liefert
0 Ersetzungen — das ist nach der oben beschriebenen Falle die
wichtigste Regressionsprobe für dieses Skript).

**Nach dem Lauf:** wie in Schritt 1 `git diff --stat` prüfen, ob die
Änderungen plausibel über die erwarteten Kapitel verteilt sind, dann
stichprobenartig 3–5 geänderte Stellen im Diff ansehen (insbesondere
Bild-Attribute `{width=...}` und Links in der Nähe von Zahlen, da genau
dort beim Testlauf echte Fehltreffer auftraten), Idempotenz-Probe
(zweiter Lauf, 0 Ersetzungen erwartet), dann `quarto render --to html`
für ein betroffenes Kapitel.

## Schritt 9: Mermaid-/Dot-Diagramme laufen im PDF rechts über den Rand

**Ausgangslage:** Normale R/ggplot-Chunks (```` ```{r} ````) landen im
LaTeX/PDF-Export als `figure-pdf`-Vektorgrafik und respektieren die globale
Formatoption `out-width` (z. B. `out-width: 75%` in `_quarto.yml`) — Pandoc
setzt sie mit `\includegraphics[width=0.75\linewidth,...]`, die Grafik
skaliert also immer relativ zur tatsächlichen Textspaltenbreite.
`{mermaid}`- und `{dot}`-Chunks dagegen ignorieren `out-width` komplett:
Ihr fertig gerendertes PNG wird mit der in `fig-width` angegebenen
**absoluten Zoll-Breite** fix eingebettet
(`\includegraphics[width=5in,...]`). Ist `fig-width` größer als die
tatsächliche Textspalte, läuft die Abbildung im PDF sichtbar rechts über
den Seitenrand — ohne dass das beim HTML-Rendern auffällt, weil dort eine
CSS-Regel (`svg.mermaid-js { max-width: 100% }`) das SVG responsive
skaliert; ein PDF-Äquivalent dazu gibt es nicht. Fehlt `fig-width` ganz
(v. a. bei `{dot}`-Chunks gesehen), fällt die jeweilige Engine auf eine
eigene Standardgröße zurück, die ebenso breit sein kann.

**Wie man die verfügbare Textbreite für ein Projekt bestimmt:** Buch
einmal als PDF rendern, dann mit `pdfplumber` die tatsächliche
Wort-rechts-Kante messen — bei `twoside`-Layouts (übliches Buch-Layout)
haben linke/rechte Seiten unterschiedliche Ränder, deshalb nach
Seiten-Parität trennen:

```python
import pdfplumber, statistics
pdf = pdfplumber.open("docs/Start-Bayes!.pdf")
odd  = [max(w["x1"] for w in p.extract_words())
        for i, p in enumerate(pdf.pages) if (i + 1) % 2 and p.extract_words()]
even = [max(w["x1"] for w in p.extract_words())
        for i, p in enumerate(pdf.pages) if not (i + 1) % 2 and p.extract_words()]
print("odd:", statistics.median(odd), " even:", statistics.median(even))
```

Für start-bayes (Papierbreite 7in, Standard-`geometry`-Ränder ohne
explizite `margin:`-Angabe) ergibt das ≈ 4,93in Textbreite — der Skill
verwendet deshalb defensiv **4.5in** als sicheren Maximalwert.

**Lösung (mechanischer Teil):** `fig-width` jedes `{mermaid}`/`{dot}`-Chunks
auf ≤ der ermittelten Textbreite kappen.

**Umsetzung (Scan-Skript, meldet und kann den einfachen Fall fixen):**

```bash
# Nur melden (Default):
python3 <pfad-zu-diesem-skill>/check_diagram_width.py .

# Eigene Textbreite statt 4.5in:
python3 <pfad-zu-diesem-skill>/check_diagram_width.py --max-width 4.93 .

# Zu große fig-width-Werte automatisch auf max-width kappen:
python3 <pfad-zu-diesem-skill>/check_diagram_width.py --fix .
```

Das Skript findet alle `{mermaid}`/`{dot}`-Chunks (per Kommentarpräfix
`%%|` bzw. `//|` für die jeweilige Chunk-Option-Syntax) und meldet:

- vorhandene `fig-width` > `max-width` (bei `--fix` automatisch gekappt —
  rein mechanisch, ohne Seitenverhältnis-Risiko, weil nur der Zahlenwert
  ersetzt wird),
- fehlende `fig-width` (wird **nicht** automatisch gesetzt — die richtige
  Breite hängt vom nativen Seitenverhältnis des jeweiligen Diagramms ab,
  s. Fallstrick unten; hier ist ein Testrender + visuelle Prüfung nötig).

**Nur gegen aktive Buch-Dateien laufen lassen** (wie in Schritt 4
beschrieben) — `slides/*.qmd` haben ein eigenes, viel breiteres
Foliendeck-Format und dürfen nicht gegen die Buch-Textbreite geprüft
werden; per `{{< include ... >}}` nirgends eingebundene `children/*.qmd`
sind tote Dateien.

**Fallstrick, auf den ein `{dot}`-Chunk ohne `fig-width` stoßen kann**
(hier bei `fig-freunde-auswahl`, ein nativ quadratisches
Graphviz-`twopi`-Diagramm): Wird nur `fig-width` gesetzt, aber
`fig-height` bleibt bei ihrem alten/impliziten Wert stehen, wird das Bild
**nicht proportional skaliert**, sondern gestaucht/gestreckt — anders als
bei R/ggplot-Chunks scheint die Dot-Engine `fig-width` und `fig-height`
unabhängig voneinander zu behandeln, nicht im festen Seitenverhältnis.
Nach jeder `fig-width`-Änderung an einem `{dot}`-Chunk das native
Seitenverhältnis des PNGs prüfen (`python3 -c "from PIL import Image;
print(Image.open(pfad).size)"`) und `fig-height` bei Bedarf passend
mitsetzen.

**Zweiter, unabhängiger Fallstrick — Mermaid schneidet rechte Knoten
manchmal ab, auch wenn `fig-width` längst passt:** Bei `fig-tot-wskt2`
(Kapitel `0500-Globusversuch.qmd`) blieben die rechten Kreis-Knoten
(`((0.030))` etc.) im PDF abgeschnitten, obwohl `fig-width` bereits auf
4.5in (und zur Probe auch auf 6in) gesetzt war — das Problem lag nicht an
`fig-width`/`out-width`, sondern daran, dass Mermaids eigene
PNG-Export-Boundingbox zu knapp um den Diagramm-Inhalt zugeschnitten
wird: der native PNG-Inhalt reichte bis auf ca. 1px an den Bildrand,
unabhängig vom `fig-width`-Wert (verifiziert durch Messen der
Content-Bounding-Box im PNG selbst, nicht erst nach der
LaTeX-Einbettung — `python3 -c "from PIL import Image; import numpy as np;
a=np.array(Image.open(pfad).convert('L')); t=a<250;
print(np.where(t.any(axis=0))[0].max(), a.shape[1])"`, Ergebnis nahezu
identisch). Betraf hier speziell Kreis-Knoten (`((...))`) ganz am rechten
Rand des Flowcharts — deren Rand-Stroke scheint bei der
Bounding-Box-Berechnung nicht vollständig berücksichtigt zu werden.

**Lösung:** Vor der Diagrammdefinition eine Mermaid-`init`-Direktive mit
zusätzlichem Innenabstand einfügen:

```
%%{init: {'flowchart': {'diagramPadding': 30, 'padding': 30}}}%%
flowchart LR
  ...
```

Das ist eine mermaid.js-eigene Konfigurationszeile (kein Quarto-/
Pandoc-Mechanismus) und wirkt in HTML **und** PDF identisch, weil beide
Ziele dieselbe Mermaid-Rendering-Pipeline durchlaufen. Kein
Automatik-Fix im Skript dafür — das Skript kann nur `fig-width` gegen die
Textbreite prüfen, nicht erkennen, ob der native PNG-Inhalt am eigenen
Bildrand klebt. Dafür bleibt der Weg: PDF rendern, per pdfplumber/PIL wie
oben die Content-Bounding-Box des erzeugten PNGs gegen dessen eigene
Canvas-Größe prüfen (nicht nur die LaTeX-Platzierung auf der Seite), bei
Diagrammen mit Knoten/Kanten ganz am Rand (v. a. runde `((...))`-Knoten)
besonders wachsam sein.

**Nach dem Lauf:** PDF rendern (`quarto render --to titlepage-pdf`, ggf.
nur die betroffenen Kapitel), betroffene Seite(n) per `pdftoppm -png`
extrahieren und **visuell** ansehen — die reine `fig-width`-Zahl im
erzeugten `.tex` (`grep 'label{fig-XXX}' -B6 Start-Bayes\!.tex`) reicht
nicht als alleiniger Beleg, weil sie den zweiten Fallstrick (Mermaids
eigenes Clipping) nicht abdeckt.

## Schritt 10: Okabe-Ito-Farbkontrast für Schwarz-weiß-Druck

**Ausgangslage:** Viele ggplot2-Diagramme im Buch nutzen `scale_color_okabeito()`/
`scale_fill_okabeito()` (Paket `see`) für die farbenblind-sichere
Okabe-Ito-Palette. Deren **Standardreihenfolge** weist bei zwei Kategorien
aber zuerst `orange` (Index 1) und `light blue` (Index 2) zu — diese beiden
sind zwar farbtontrennbar, haben aber eine **fast identische Helligkeit**
und werden deshalb im **Graustufendruck** (Schwarz-weiß-PDF/Print) kaum
unterscheidbar. Betroffen waren u. a. Abb. 2.9, 6.2, 10.15, 12.7, 12.13,
14.7 sowie ein ROPE-Diagramm (`fig-rope-m101`) und die drei
Titanic-Balkendiagramme (`R-Code/titanic_plots.R`).

**Lösung:** `order = c(...)` an `scale_color_okabeito()`/
`scale_fill_okabeito()` übergeben, um Farben mit besserem
Hell-Dunkel-Kontrast statt der Standardreihenfolge zu wählen. Die Indizes
der Palette (Reihenfolge in `see::okabeito_colors()`):

| Index | Name | Hex |
|---|---|---|
| 1 | orange | `#E69F00` |
| 2 | light blue | `#56B4E9` |
| 3 | green | `#009E73` |
| 4 | amber | `#F5C710` |
| 5 | blue | `#0072B2` |
| 6 | red | `#D55E00` |
| 7 | purple | `#CC79A7` |
| 8 | grey | `#999999` |
| 9 | black | `#000000` |

**Im Projekt verwendete Kombinationen** (jeweils mit Kommentar im Code
begründet, s. `git log`-Historie der Commits `b2b93df`/`df8a2e0`/
`a3fdb3c`/`cbc3b77`):

- **2 Kategorien (Standardfall):** `order = c(5, 4)` → Blau/Amber. Das ist
  die in den meisten Diagrammen verwendete Kombination.
- **2 Kategorien, binäre Ja/Nein-Semantik mit Betonung** (Titanic-Plots,
  `Survived` ja/nein; sowie `R-Code/kausalstudie1.R`, `fig-studie-a`,
  Status "überlebt"/"nicht überlebt"): `order = c(9, 1)` → Schwarz/Orange,
  bewusst abweichend von der Standardkombination gewählt.
- **3 Kategorien:** `order = c(5, 7, 4)` → Blau/Lila/Amber.
- **4 Kategorien:** `order = c(5, 3, 8, 4)` → Blau/Grün/Grau/Amber.

Welche konkrete Kombination im Einzelfall passt, hängt von der Anzahl der
Kategorien und ggf. einer inhaltlichen Betonung ab — es gibt keine einzige
"richtige" `order=`-Kombination, aber die Leitregel ist: **niemals die
Standardreihenfolge (die mit Index 1 beginnt) unangetastet für ein
Diagramm belassen, das auch in Graustufen lesbar sein muss** — Index 1
(orange) und Index 2 (light blue) sind der Fall, der immer schlecht
kontrastiert.

**Kommentierung im Code:** Jede geänderte `order=`-Zeile bekommt einen
kurzen erklärenden Kommentar direkt darüber, z. B.:

```r
# order = c(5, 4): Blau/Amber statt Orange/Hellblau, da Letztere im
# Graustufendruck fast identisch hell sind (schlechter S/W-Kontrast)
scale_fill_okabeito(order = c(5, 4))
```

**Umsetzung:** Kein Automatik-Skript (die passende `order=`-Kombination
hängt von der Kategorienzahl und ggf. inhaltlicher Betonung ab, ist also
keine rein mechanische Ersetzung). Fundstellen suchen mit:

```bash
grep -rn 'scale_\(color\|fill\)_okabeito()' --include="*.qmd" --include="*.R" .
```

(Treffer ohne `order = c(...)`-Argument sind Kandidaten für diesen Fix.
`1200-abschluss.qmd` (`fig-post-m3`, 2 Kategorien → `order = c(5, 4)`),
`0600-Post.qmd` (`fig-eti-hdi`, 2 Kategorien → `order = c(5, 4)`),
`0400-Verteilungen.qmd` (`fig-sort3`/`p_urn` über den globalen
`scale_colour_discrete`-Override sowie die explizite Stelle bei `p_urn`,
je 2 Kategorien T/N → `order = c(5, 4)`) und `0900-lineare-modelle.qmd`
(`plot_condition`, 4 Kategorien `as.factor(weight)` →
`order = c(5, 3, 8, 4)`) sind umgestellt.

**Bewusst NICHT umgestellt:** die globalen `scale_colour_discrete <-
function(...) scale_color_okabeito()`-Overrides in `0300-Wskt.qmd` und
`0350-wskt2.qmd` sowie in `0200-zielarten.qmd` — dort greift der Override
aktuell für kein einziges gerendertes Diagramm (alle `aes(color = ...)`-
Stellen in diesen Kapiteln nutzen entweder literale Hex-/Namensfarben oder
haben bereits eine eigene, explizite `scale_color_okabeito(order = ...)`-
Zeile). Ein pauschales `order = c(5, 4)` im globalen Override wäre hier
riskant, weil er *jedes* zukünftige Diagramm mit Default-Farbskala in
diesem Kapitel treffen würde — auch eines mit mehr als zwei Kategorien,
für die zwei Farben nicht reichen. Vor einer erneuten Bearbeitung diese
Liste per obigem `grep` aktualisieren, da sie mit der Zeit veraltet.)

**Nach dem Fix:** betroffenes Kapitel rendern
(`quarto render --to html`), Diagramm ansehen und zusätzlich **in
Graustufen** prüfen, ob sich die Flächen/Punkte klar unterscheiden — z. B.
Screenshot nehmen und mit einem Bildbearbeitungstool in Graustufen
konvertieren, oder direkt die Hex-Werte aus der Tabelle oben auf
Luminanz vergleichen (Blau `#0072B2` und Amber `#F5C710` liegen weit
auseinander, Orange `#E69F00` und Hellblau `#56B4E9` fast identisch).

## Schritt 11: Feste Okabe-Ito-Farben für Diagramme mit bis zu drei Farben

**Ausgangslage:** Ergänzend zu Schritt 10 (Kategorienfarben über
`scale_color_okabeito(order = ...)`) gibt es viele einzelne
Datendiagramme mit nur einer oder wenigen Vergleichsfarben, die *nicht*
über `scale_*_okabeito()` laufen, sondern Farben direkt hart codieren
(`color = "blue"`, `fill = "orange"`, benannte R-Farben wie `"skyblue3"`).
Solche Ad-hoc-Farben sind oft weder graustufendruck- noch
farbsehschwäche-sicher, und — schlimmer — innerhalb desselben Diagramms
manchmal zwei Blautöne für zwei inhaltlich verschiedene Elemente
(Regressionsgerade *und* Residuen-Segmente), die sich dadurch kaum
unterscheiden.

**Lösung:** Für Diagramme mit bis zu drei Farben (plus optional Schwarz)
werden drei feste, bereits in `_common.R` definierte Okabe-Ito-Farben mit
fester **semantischer** Zuordnung verwendet, statt benannter R-Farben
oder beliebiger Hex-Werte:

| Variable (`_common.R`) | Hex | Bedeutung |
|---|---|---|
| `beta1col` | `#0072B2` (Blau) | Steigung/Regressionsgerade ($\beta_1$), bzw. deren Post-Verteilung |
| `beta0col` | `#D55E00` (Vermillion) | Achsenabschnitt ($\beta_0$), sofern getrennt vom Steigungs-Element eingefärbt |
| `errorcol` | `#009E73` (Grün) | Fehler-/Residuen-/Streuungs-Element ($\sigma$, Residuen-Segmente, Fehlerterm) |

Die drei Variablen existierten in `_common.R` bereits (Zeilen 58–63),
wurden aber kaum verwendet — `beta0col` war im gesamten Buch bislang
ungenutzt, `errorcol` nur an drei Stellen in `0250-inferenz.qmd`. Wichtig:
`beta0col` wird nur gesetzt, wenn ein Diagramm den Achsenabschnitt
tatsächlich als **eigenes, separat eingefärbtes** Element zeigt (z. B.
ein einzelner Punkt/Segment für den Intercept neben der Geraden) — für
eine normale Regressionsgerade als Ganzes (Steigung *und*
Achsenabschnitt in einem Linienzug) ist `beta1col` korrekt, auch wenn
formal auch $\beta_0$ mit hineinspielt.

**Bereits umgesetzt** (Commit-Historie s. `git log` zu `0800-gauss.qmd`,
`0900-lineare-modelle.qmd`, `1000-metrische-AV.qmd`):

- `1000-metrische-AV.qmd`: alle 12 `geom_abline(color = "blue")`-Stellen
  (Regressionsgeraden in `m10.2`, `m10.7`, `m10.8`, `m10.12a–d`,
  `m13a–d`, `m14`) → `beta1col`. Die 4 davon begleitenden
  `geom_segment(color = "skyblue3")`-Residuen-Stellen (`m10.12a/b`,
  `m13a/b`) → `errorcol` — behebt zugleich einen echten
  Kontrastfehler (zwei kaum unterscheidbare Blautöne in einem Diagramm).
- `0900-lineare-modelle.qmd`: Regressionsgerade in `fig-kung-zentiert-
  regr-line` (`color = "blue"`) → `beta1col`; die zwei Post-Verteilungs-
  Dichteplots `fig-m_kung_starkes_beta1-post` ($\beta_1$) und
  `fig-m_kung_starkes_beta1-post2` ($\sigma$) teilten sich zuvor
  fälschlich dieselbe Farbe `fill = "orange"` — jetzt `beta1col` bzw.
  `errorcol`.
- `0800-gauss.qmd`: rein kosmetisch (Farbwerte waren bereits korrekt, nur
  über die generischen Variablen `blue`/`green` statt der semantischen
  Namen gesetzt) — `geom_line(color = blue)` (μ-Prior) → `beta1col`,
  `geom_line(color = green)` (σ-Prior) → `errorcol`.

**Bewusst NICHT angefasst** (niedrige Priorität / kein echtes
Kontrastproblem, s. Audit): einzelne Akzentfarben ohne Kategorienvergleich
(z. B. einzelne rote Annotationslinien in `0300-Wskt.qmd`/`0600-Post.qmd`,
graue Referenzlinien in `0200-zielarten.qmd`), einzelne
`fill = "blue", alpha = 0.2`-Flächen für schattierte KI-artige Bereiche
(`1000-metrische-AV.qmd` L448, `1050-Schaetzen-Testen.qmd` L585) sowie
DAG-Diagramme (`1180-kausalatome.qmd`, `scale_color_manual(...)`) — DAGs
sind strukturelle, keine Daten-Diagramme und fallen nicht unter diesen
Schritt.

**Umsetzung:** Kein Automatik-Skript (welche Farbe semantisch zu
`beta0col`/`beta1col`/`errorcol` passt, hängt vom Diagramminhalt ab, ist
also keine rein mechanische Ersetzung). Fundstellen für neue/weitere
Diagramme suchen mit:

```bash
grep -rn 'color = "\|fill = "\|scale_.*_manual(' --include="*.qmd" --include="*.R" .
```

und pro Fundstelle prüfen: (a) ist es überhaupt ein Datendiagramm mit
1–3 Vergleichsfarben (kein DAG, keine reine Einzel-Akzentfarbe ohne
Vergleich), (b) passt eine der drei Rollen (Steigung/Achsenabschnitt/
Fehler) semantisch, sonst auf das volle Okabe-Ito-Set aus Schritt 10
zurückgreifen (`scale_*_okabeito(order = ...)`).

**Nach dem Fix:** wie in Schritt 10 betroffenes Kapitel rendern
(`quarto render <kapitel>.qmd --to html`) und das Diagramm ansehen; bei
mehreren Farben im selben Diagramm zusätzlich in Graustufen prüfen, dass
sich die Elemente klar unterscheiden.

## Schritt 12: Abbildungen erscheinen im HTML als eingebettetes PDF (schwarzer Viewer-Rahmen + Scrollbalken)

**Symptom:** Im gerenderten HTML zeigt eine (oder alle) Abbildungen statt
eines normalen Bilds einen dunklen Rahmen mit eigener Symbolleiste und
Scrollbalken um sich herum — der Browser rendert dort sein eingebautes
PDF-Viewer-Widget, weil die Abbildung tatsächlich als PDF eingebettet
wurde (`<embed src="....pdf">` statt `<img src="....png">` im erzeugten
HTML).

**Ursache:** `_common.R` (sourced via `.Rprofile` bei R-Start) setzte
global `knitr::opts_chunk$set(dev = "cairo_pdf")` — gedacht nur für den
PDF/KDP-Export (Base-14-Schriftproblem des Standard-`pdf()`-Devices),
aber ohne Formatbedingung, sodass derselbe Wert auch für den HTML-Export
griff. `_quarto.yml` hat für genau diesen Zweck bereits einen korrekten,
format-gebundenen Mechanismus (`format.titlepage-pdf.knitr.opts_chunk.dev:
cairo_pdf`, nur für das PDF-Format), der beim Dokument-Setup nach dem
R-Start eingemischt wird und daher zuverlässig nur für PDF wirkt — der
globale `_common.R`-Eintrag lief dem aber vor und traf zusätzlich auch
HTML.

**Fix, Teil 1 (falscher Grafikdevice):** die `dev =`-Zeile ersatzlos aus
`_common.R`s `opts_chunk$set()`-Aufruf entfernen; das PDF-Format regelt
sich vollständig über den bereits vorhandenen `_quarto.yml`-Mechanismus.

**Fix, Teil 2 (Cache-Verschmutzung zwischen Formaten):** Selbst nach Teil 1
kann derselbe Fehler zurückkommen, wenn **beide** Formate (html und
titlepage-pdf) in **einem** Render-Lauf erzeugt werden (`quarto render`
ohne `--to`, oder `quarto::quarto_render()` ohne `output_format`): Quarto
führt den R-Code jedes Kapitels dann nur **einmal** aus und teilt das
Ergebnis zwischen den Formaten — dabei setzt sich der Kontext des in
`_quarto.yml` zuerst gelisteten Formats durch (hier `titlepage-pdf`, vor
`html`), wodurch `knitr::is_latex_output()` fälschlich `TRUE` liefert,
selbst während die HTML-Ausgabe erzeugt wird. `dev`/`cache.extra` sind
zudem globale `opts_chunk`-Defaults, kein chunk-lokal gesetzter Wert —
sie zählen nicht zuverlässig in den knitr-Cache-Hash hinein, sodass ein
später erneut gerenderter, eigentlich anderer Format-Durchlauf die
Abbildungen des zuerst gelaufenen Formats aus dem Cache unverändert
übernimmt. Ergänzend deshalb `cache.extra = knitr::is_latex_output()` in
`_common.R`s `opts_chunk$set()` (erzwingt pro Format einen eigenen
Cache-Eintrag) — **das allein reicht aber laut Testlauf in diesem Projekt
nicht aus**, wenn html und titlepage-pdf tatsächlich in einem
gemeinsamen `quarto render`-Aufruf laufen (der Effekt der
Format-Verwechslung bei der Code-Ausführung selbst bleibt bestehen,
unabhängig vom Cache). Robuste Lösung: HTML und PDF in **getrennten**
Render-Aufrufen erzeugen (s. `render.R`: zwei separate
`quarto::quarto_render(..., output_format = ...)`-Aufrufe statt einem
gemeinsamen), nicht die bare CLI `quarto render` ohne `--to` für den
vollen Buch-Build verwenden.

**Falle beim Umstellen auf getrennte Render-Aufrufe:** Ein Buchprojekt-
Render räumt `output-dir` (hier `docs/`) standardmäßig zu Beginn jedes
eigenen Aufrufs auf. Bei zwei nacheinander laufenden
`quarto_render()`-Aufrufen löscht der **zweite** Aufruf (PDF) sonst die
gerade vom **ersten** Aufruf (HTML) erzeugten `*.html`-Dateien wieder,
bevor er seinerseits nur die PDF-Datei erzeugt — Ergebnis: `docs/`
enthält am Ende nur noch das PDF, keine HTML-Kapitel mehr. Fix: dem
zweiten (und jedem weiteren) Aufruf `quarto_args = "--no-clean"`
mitgeben (CLI-Äquivalent: `quarto render --to <format> --no-clean`).

**Nach einem Fix an `_common.R`/`render.R`:** Cache für **alle** Kapitel
löschen (`rm -rf *_cache *_files`, oder gezielt für die betroffenen
Kapitel), dann neu rendern und buchweit prüfen:

```bash
grep -lc '<embed src.*\.pdf' docs/*.html
```

sollte keine Treffer liefern. Bei einem einzelnen Kapitel reicht
`quarto render <kapitel>.qmd --to html` und eine Sichtkontrolle im
Browser; bei Verdacht auf das Cache-Verschmutzungsproblem (Teil 2) hilft
nur ein Test mit dem tatsächlichen Mehrformat-Befehl (`quarto render`
ohne `--to`, bzw. `Rscript render.R`), da das Problem bei
Einzeldatei-/Einzelformat-Renders (`--to html` allein) nicht auftritt.

## Weitere Schritte

Noch nicht umgesetzt. Bei Bedarf hier als "Schritt 13", "Schritt 14", …
ergänzen. Fehlt eine weitere mehrteilige Abkürzung mit demselben
NNBSP-Muster (Schritt 1), genügt es, sie in der `ABBREVIATIONS`-Liste in
`fix_narrow_nbsp.py` zu ergänzen (Tupel aus Teilen ohne Punkte, siehe
Kommentare dort) — kein neues Skript nötig. Fehlt eine weitere
Maßeinheit (Schritt 8), genügt es, sie in der `UNITS`-Liste in
`fix_unit_nbsp.py` an der richtigen Stelle (vor ihren Präfixen/
Teilmengen) zu ergänzen.

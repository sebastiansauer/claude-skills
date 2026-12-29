---
name: quarto-slides
description: Erstellt oder aktualisiert ein RevealJS-Foliendeck (Quarto) aus einem Kapitel eines beliebigen Quarto-Buchprojekts. Benutze diesen Skill, wenn der Nutzer "Folien für Kapitel X erstellen", "Foliendeck aktualisieren/neu erstellen" (z. B. weil sich Bilder/Text im Kapitel geändert haben), "Überlauf auf Folien prüfen/beheben" oder "Bilder/Diagramme werden auf Folien nicht angezeigt" verlangt.
---

# Quarto-Foliendecks aus Buchkapiteln erstellen

Dieser Skill destilliert ein Kapitel eines Quarto-Buchprojekts (ein `.qmd`, das in
`_quarto.yml` unter `book.chapters` gelistet ist) zu einem eigenständigen RevealJS-Foliendeck.
Er ist projektunabhängig — Buchtitel, Autor, Sprache, Datei- und Pfadkonventionen werden aus dem
jeweiligen Zielprojekt ermittelt, nicht fest angenommen.

## 0. Projekt-Konventionen ermitteln (immer zuerst)

- **Buchtitel & Autor:** aus `_quarto.yml` (`book: title:`, `book: author:`), notfalls aus dem
  YAML-Header eines bereits vorhandenen Kapitels.
- **Kapitelreihenfolge & -namen:** `book.chapters` in `_quarto.yml` ist die Autorität, nicht der
  Dateiname — Nummernpräfixe (z. B. `0200-thema.qmd`) sind unter Umständen nicht die tatsächliche
  Lesereihenfolge.
- **Zielverzeichnis für Folien:** existiert bereits ein `slides/`-Verzeichnis mit einem oder
  mehreren Decks? Falls ja: dessen YAML-Header, CSS-Referenz, Logo-/Bild-/Bibliographie-Pfade
  1:1 als Vorlage für Schritt 1 übernehmen (nicht neu erfinden) — Konsistenz zwischen den Decks
  hat Vorrang vor der Vorlage in diesem Skill. Falls `slides/` noch nicht existiert: neu anlegen
  (`slides/<kapitelname>.qmd`, ggf. `slides/index.qmd` als erstes/Stil-Referenzdeck) und Pfade zu
  Logo/CSS/Bibliographie relativ zu `slides/` auflösen (typischerweise ein `../`-Präfix).
- **Sprache (`lang:`):** aus einem bestehenden Kapitel-YAML-Header übernehmen, nicht annehmen.
- **Zusatz-Assets:** Logo-Bild, projektweites CSS, Bibliographie (`.bib`) und Zitationsstil
  (`.csl`) im Repo suchen (`_quarto.yml`, vorhandene Kapitel-YAML-Header) statt Pfade zu raten.
  Existiert nichts davon, das jeweilige YAML-Feld einfach weglassen.
- **Interaktionselemente/Übungsaufgaben-System:** manche Bücher haben ein eigenes
  Quiz-/Aufgaben-System (z. B. R/exams-Chunks, `webexercises`, eigene Shortcodes). Vor Schritt 2
  kurz prüfen, welches System das Zielprojekt nutzt, um es korrekt auszuschließen (siehe
  Schritt 2, Punkt 3).
- Bei mehreren Kapiteln gleichzeitig: für jedes Kapitel einen eigenen Agent (Tool `Agent`,
  `run_in_background`, mehrere parallel in einer Nachricht) mit einem vollständig
  selbst-enthaltenen Prompt starten, der die in Schritt 0 ermittelten Projekt-Konventionen sowie
  die Regeln aus diesem Skill (Schritte 1–5) enthält — deutlich schneller als sequenziell.

## 1. YAML-Header-Template

```yaml
---
title: "<Buchtitel>"
subtitle: "<Kapiteltitel>"
author: "<Autor>"
lang: <im Zielprojekt verwendete Sprache, z. B. de/en>
format:
  revealjs:
    theme: default
    lightbox: true
    slide-number: true
    chalkboard: true
    incremental: false
    toc: false
    logo: <relativer Pfad zum Logo, falls vorhanden — sonst Feld weglassen>
    footer: "<Buchtitel> — <Kapiteltitel>"
    css: <relativer Pfad zum projektweiten Stylesheet, falls vorhanden — sonst Feld weglassen>
    html-math-method:
      method: mathjax
      url: "https://cdn.jsdelivr.net/npm/mathjax@3/es5/tex-chtml-full.js"
mermaid:
  theme: neutral
bibliography: <relativer Pfad zur .bib-Datei, falls vorhanden — sonst Feld weglassen>
csl: <relativer Pfad zur .csl-Datei, falls vorhanden — sonst Feld weglassen>
---
```

Alle `<...>`-Platzhalter durch die in Schritt 0 ermittelten Projektwerte ersetzen. Existiert ein
Feld im Zielprojekt nicht (kein Logo, keine Bibliographie, kein eigenes CSS), das Feld
ersatzlos weglassen statt einen Fantasiepfad einzusetzen.

`lang:` sorgt dafür, dass unbetitelte Callouts (z. B. `callout-important`) automatisch die
passende Quarto-Standardübersetzung bekommen ("Wichtig"/"Important", "Hinweis"/"Note" …) — keine
eigenen Titel für diese Fälle erfinden.

**`html-math-method` (MathJax v3 statt v2):** Quartos RevealJS-Format lädt für Formeln standardmäßig
MathJax **v2** (Hub-API, `TeX-AMS_HTML-full`-Konfiguration). Diese Kombination unterstützt Befehle
wie `\textcolor{}{}` bzw. `\color{}{}` (aus dem `color`-Paket) NICHT — sie werden dann als
unverarbeiteter Rohtext angezeigt (sichtbares `\textcolor` statt farbiger Formel), UND der lange
Rohtext kann dabei die Folie horizontal sprengen. Nutzt das Buch selbst (normales `html`-Format)
bereits MathJax **v3** (`tex-chtml-full.js`, an `\textcolor`/`\color` im Buchtext oder an einem
entsprechenden `html-math-method`-Eintrag im Buch-YAML erkennbar), sollten die Foliendecks
per obiger `html-math-method`-Override im YAML-Header auf dieselbe v3-Engine umschalten. Ein rein
CSS-basierter Nachbesserungsversuch (z. B. eine globale Regel für die MathJax-Ausgabe)
funktioniert hier NICHT, siehe die Erläuterung zu Formel-Font-Size weiter unten — das Problem liegt
an der fehlenden TeX-Extension, nicht an der Darstellungsgröße. Enthalten Buchkapitel farbige
Formeln (`\textcolor`, `\color`), immer mit v3-Override arbeiten, auch wenn ein einzelnes Kapitel
aktuell keine farbigen Formeln enthält — falls später welche ergänzt werden, funktionieren sie
dann direkt. Enthält das Buch grundsätzlich keine farbigen Formeln, kann dieser Override
entfallen.

`theme: default` ist Quartos helles/weißes RevealJS-Theme — falls das Zielprojekt bereits eine
andere Theme-Konvention für Folien hat (z. B. aus einem vorhandenen `slides/`-Deck ersichtlich),
diese stattdessen übernehmen. `lightbox: true` aktiviert Klick-zum-Vergrößern für alle Bilder
(über glightbox) — funktioniert in RevealJS genauso wie im HTML-Buch, falls das Buch das auch
nutzt.

**Achtung — Nebenwirkung von `lightbox: true`:** Quarto wandelt dadurch jedes Bild mit Alt-Text in
eine vollständige `<figure>` mit sichtbarer `<figcaption>` unter dem Bild um (statt eines simplen
`<img>`). Das kostet auf eng bemessenen Folien zusätzlichen vertikalen Platz und kann leicht neue
Überlauf-Folien erzeugen. Gegenmaßnahme: im projektweiten CSS (falls vorhanden) bzw. sonst in
einem eigenen, per `css:` eingebundenen Stylesheet folgende Regel ergänzen:

```css
.reveal .slides figcaption { display: none; }
.reveal .slides .quarto-figure { margin-bottom: 0; }
```

Die Caption bleibt dabei im `title`-Attribut erhalten und wird beim Aufklappen der Lightbox
weiterhin angezeigt. Trotzdem nach JEDER Neuerstellung/Aktualisierung eines Decks den
Überlaufcheck (Abschnitt 4) laufen lassen, da einzelne besonders bild- oder textlastige Folien
trotz dieser Abfederung noch überlaufen können (dann nach der Reihenfolge in
Abschnitt 4 beheben).

**Bilder ohne Bildunterschrift werden sonst linksbündig:** Ein Markdown-Bild mit Caption
(`![Text](...)`) bekommt von Quarto automatisch die zentrierende Hülle `.quarto-figure-center`.
Ein Bild **ohne** Caption (`![](...)`) bekommt diese Hülle NICHT und landet als reines
`<p><img></p>` bzw. `<p><a><img></a></p>` linksbündig auf der Folie. Gegenmaßnahme (im gleichen
Stylesheet wie oben ergänzen):

```css
.reveal .slides p:has(> img), .reveal .slides p:has(> a > img) { text-align: center; }
```

Diese Regel zentriert gezielt nur Absätze, die ausschließlich aus einem (oder mehreren
nebeneinander gesetzten) Bild(ern) bestehen — Side-by-side-Bildpaare/-tripel im selben Absatz
(z. B. `![](a.png) ![](b.png)`) bleiben dadurch als Gruppe zusammen und werden gemeinsam
zentriert, statt auseinandergerissen zu werden. Beim Einfügen neuer Bilder ist daher **kein**
manuelles `fig-align="center"` nötig — nur bei Bildern, die absichtlich NICHT zentriert werden
sollen, auf diese Regel achten.

**Titel-/Coverbild:** Hat das Buch ein Cover- oder Logo-Bild, das großformatig nur auf der
allerersten Inhaltsfolie eines Referenz-/Übersichtsdecks gezeigt werden soll (nicht auf jeder
Kapitel-Startfolie) — dieses Muster nur dort einmalig einbinden, in allen anderen Kapiteldecks
NICHT wiederholen; das kleine Logo erscheint über `logo:` ohnehin dauerhaft in der Fußzeile.

## 2. Inhalt destillieren

1. Lies das Quellkapitel vollständig (bei > 1000 Zeilen mit `offset` in mehreren `Read`-Aufrufen).
2. Übernimm die grobe Gliederung (`##`-Überschriften) als Folienstruktur — didaktisch verdichtet,
   **keine 1:1-Textkopie**. Sachverhalte möglichst als Schema oder Diagramm statt als
   Aufzählung darstellen (Schritt 2c). Faustregel: ca. 1 Folie pro 30–50 Zeilen Quelltext, mehr bei sehr
   dichten Kapiteln mit vielen Fallbeispielen (dann ggf. zusätzliche `#`-Section-Divider-Folien
   pro Fallbeispiel/Unterthema). Für jeden `##`-Abschnitt des Buchkapitels außerdem eine
   Abschnitts-Trennfolie einfügen — siehe Schritt 2a.
3. **Nicht übernehmen:** projektspezifische Quiz-/Übungsaufgaben-Infrastruktur (siehe Schritt 0 —
   z. B. R/exams-Chunks, `webexercises`-Blöcke, entsprechende Überschriften wie
   "Quiz-Aufgaben"/"Exercises" und die zugehörigen Datei-/Variablenlisten). Das gilt generell,
   nicht nur für die technische Infrastruktur: **Aufgaben-/Übungsabschnitte jeder Art
   (Reflexionsaufgaben, Aufgaben mit ausformulierten Musterlösungen, Diskussionsfragen o. Ä.,
   typischerweise unter Überschriften wie "Aufgaben"/"Übungen"/"Exercises") werden grundsätzlich
   nicht auf Folien übernommen** — Folien sind für die Vermittlung des Stoffs gedacht, nicht für
   Selbststudium/Übung. Gleiches gilt für optionale Vertiefungs-/Enrichment-Abschnitte am
   Kapitelende (z. B. "Vertiefung", weiterführende Links, Videos, externe Umfragen), sofern sie
   nicht explizit vom Nutzer gewünscht werden.
4. **Code-Chunks nicht ausführen lassen** (kein ausführbares Chunk-Format wie `{r}`/`{python}`
   verwenden — reine Text-/Codeblöcke stattdessen). Für Abbildungen, die im Original durch die
   Notebook-Engine erzeugt wurden: zuerst prüfen, ob bereits vorgerenderte Bilder im Repo liegen
   (typisches Quarto/knitr-Muster: `<kapitel>_files/figure-html/`; bei anderen Engines
   entsprechend anders benannt — im Zweifel `ls` im Kapitelverzeichnis) und diese direkt per
   Markdown-Bild mit relativem Pfad einbinden. Feste Bilder aus einem Asset-Verzeichnis (z. B.
   `img/`) analog mit relativem Pfad übernehmen.
5. **Mermaid-Diagramme NICHT als ` ```{mermaid} `-Block auf Folien übernehmen**, sondern vorab
   als PNG rendern und als Bild einbinden. Grund: In RevealJS misst Mermaid die Knotentexte,
   während Reveal die Folie per CSS-Transform skaliert — die Textfelder (`foreignObject`) werden
   dadurch zu klein berechnet, Beschriftungen erscheinen abgeschnitten ("Sta" statt "Start"),
   im Browser wie im decktape-PDF. Weder `mermaid-format: svg` (Quarto misst beim Vorrendern
   ebenfalls in der skalierten Folie) noch `htmlLabels: false` (wirkt in Mermaid 11 nur auf
   Kantenlabels) beheben das. Vorgehen:
   - Diagrammquelltext (ohne `%%|`-Chunk-Optionen, `%%{init: …}%%` darf bleiben) als
     `slides/mermaid/<deck>-<slug>.mmd` ablegen.
   - Rendern mit `slides/render_mermaid.sh` (Vorlage: `<pfad-zu-diesem-skill>/render_mermaid.sh`
     ins Projekt kopieren, falls noch nicht vorhanden; Mermaid-CLI-Version dort an die in Quarto
     gebündelte Mermaid-Version anpassen: `grep -o 'version:"1[0-9.]*"'
     $(quarto --paths | tail -1)/formats/html/mermaid/mermaid.min.js`). Ergebnis:
     `slides/mermaid/<name>.png` in 3-facher Auflösung; KaTeX-Formeln (`$$…$$` in Labels) und
     `classDef`-Farben funktionieren dort.
   - Einbinden als `![](mermaid/<name>.png){width="…"}`. Breite: ca. 1,8 × natürliche Breite
     (PNG-Breite / 3) in px, höchstens `100%`; steht das Bild in einem Breiten-Wrapper
     (`::: {style="width: X%; margin: 0 auto;"}`), `width="100%"` und die Größe über den Wrapper
     steuern.
   - Bei Änderung eines Diagramms: `.mmd` bearbeiten, `render_mermaid.sh`, Deck neu rendern.
   - Falls das Projekt die Folien per `rsync` veröffentlicht: `*.mmd` dort ausschließen.
6. **Mathe-Formeln** ($…$, $$…$$) unverändert übernehmen. Lange `$$…$$`-Anzeigeformeln, die auf
   der Folie über den Rand hinauslaufen würden, entweder in
   `\begin{aligned} … &= … \\ &= … \end{aligned}` umbrechen, oder — wenn die Formel sich nicht
   sinnvoll umbrechen lässt (eine einzelne lange Zeile ohne natürlichen Bruchpunkt) — direkt beim
   Schreiben in einen Font-Size-Wrapper packen (siehe Abschnitt 4, Punkt 5). Bei bekanntermaßen
   langen Formeln lieber gleich mitdenken statt erst beim Überlaufcheck zu reagieren.
7. **Definitionen/Sätze** (z. B. `:::{#def-…}` / `:::{#thm-…}`-Crossref-Blöcke im Buch) als eigene
   Folie mit dem Label als Überschrift übernehmen, formatiert als
   `:::{.callout-note title="Definition: XYZ"} … :::` bzw. `title="Satz: XYZ"` — ohne
   Quarto-Crossref-ID-Syntax (`{#def-…}` weglassen, das Deck ist kein Buchkapitel und muss nicht
   querverweisbar sein).
8. **Interne Crossrefs** (`@sec-…`, `@fig-…`, `@tbl-…`, `@def-…`, `@thm-…`), die innerhalb der
   Foliendatei nicht auflösbar sind, durch normalen Text ersetzen oder weglassen — sonst meldet
   der Render "Unable to resolve crossref".
9. Zitationen (`@key`) können unverändert übernommen werden (gleiche `bibliography`).

## 2a. Abschnitts-Trennfolien für `##`-Buchabschnitte (Pflicht)

Jeder `##`-Abschnitt des Buchkapitels (die oberste Gliederungsebene, z. B. "Einstieg",
"Fazit") bekommt im Foliendeck eine eigene, reine Titel-Folie direkt vor der ersten zu diesem
Abschnitt gehörenden Inhaltsfolie:

```markdown
# <Buchabschnittstitel> {.center}
```

- **Nur** die Überschrift, kein weiterer Inhalt. `{.center}` zentriert sie horizontal **und**
  vertikal (RevealJS zentriert Folien standardmäßig nur horizontal, nicht vertikal — ohne
  `{.center}` klebt der Titel oben).
- Als Titeltext den `##`-Überschrifttext aus dem Buchkapitel wortwörtlich übernehmen (keine
  Umformulierung), damit die Gliederung im Deck der Buchgliederung entspricht.
- `# ` (Ebene 1) ist das Muster für Trennfolien; manche Decks nutzen es ggf. schon
  feiner-granular für Fallbeispiele/Unterthemen innerhalb eines `##`-Abschnitts. Solche bereits
  vorhandenen `#`-Trennfolien beibehalten; zusätzlich für jeden `##`-Buchabschnitt, der noch
  keine eigene Trennfolie hat, eine neue ergänzen. Liegt eine bestehende Trennfolie bereits exakt
  an einer `##`-Abschnittsgrenze, keine zweite/doppelte Trennfolie danebensetzen.
- **Dopplung vermeiden:** Trägt die erste Inhaltsfolie eines Abschnitts zufällig exakt denselben
  Titel wie der `##`-Buchabschnitt (z. B. weil die Folienüberschrift 1:1 übernommen wurde), diese
  Inhaltsfolien-Überschrift leicht umformulieren (am tatsächlichen Folieninhalt orientiert), damit
  Trennfolie und die direkt folgende Inhaltsfolie nicht denselben Text zeigen.
- Der ganz erste `##`-Abschnitt eines Kapitels bekommt ebenfalls eine Trennfolie, auch wenn sie
  dadurch direkt nach der automatisch generierten Titelfolie (aus dem YAML-Header) kommt.
- Buchabschnitte VOR dem allerersten `#`-Divider (z. B. Lernziele/Begleitmaterial aus einer
  einleitenden Meta-Sektion, falls diese doch als Inhaltsfolien übernommen werden) bekommen keine
  Trennfolie und zeigen einfach weiter den generischen Deck-Footer (`footer:` aus dem
  YAML-Header) — kein Sonderfall nötig, ergibt sich automatisch aus Schritt 2b.

**Fußzeile pro Folie auf den aktuellen Abschnittstitel setzen:** Jede Trennfolie bekommt
zusätzlich das Attribut `footer=false` (z. B. `# Einstieg {.center footer=false}`), und jede
Inhaltsfolie des jeweiligen Abschnitts bekommt am Ende ihres Inhalts (vor der nächsten
Überschrift) einen Block

```markdown
::: footer
<Buchabschnittstitel>
:::
```

mit demselben wortwörtlichen Titel wie die zugehörige Trennfolie. So zeigt die Fußzeile auf
jeder Inhaltsfolie, in welchem Buchabschnitt man sich gerade befindet, ohne dass die Trennfolie
selbst (die den Titel schon großflächig zentriert zeigt) ihn zusätzlich in der Fußzeile
wiederholt. Das Skript `<pfad-zu-diesem-skill>/add_section_footers.py <slides/kapitel.qmd>`
übernimmt das automatisiert für ein ganzes Deck (Logik: Level-1-Überschriften markieren den
aktuellen Abschnittstitel und bekommen `footer=false`, jede folgende Level-2-Überschrift bis zur
nächsten Level-1-Überschrift bekommt den `::: footer :::`-Block angehängt; Code-Fences ` ``` `
werden dabei übersprungen, damit `#`-Kommentarzeilen in Code-Chunks nicht als Überschrift
fehlinterpretiert werden) — danach wie gewohnt neu rendern und den Überlaufcheck laufen lassen,
da die zusätzlichen Footer-Divs auf einzelnen engen Folien minimal Platz kosten können.

**Fußzeile auf den Buchabschnitt verlinken (Standard, wenn das Buch veröffentlicht ist):** Dasselbe
Skript mit der Adresse des Kapitels aufrufen, dann wird aus dem Titel ein Link auf den Abschnitt:

```bash
python3 <pfad-zu-diesem-skill>/add_section_footers.py slides/<kapitel>.qmd --buch-url https://<buch-url>/<kapitel>.html
```

- Die Anker liest das Skript aus der veröffentlichten Seite. Ist das Kapitel dort noch nicht
  aktuell, zusätzlich `--buch-html <kapitel>.html` mit dem lokal gerenderten Kapitel angeben.
- Heißt eine Folie wie ein Unterkapitel des Abschnitts, geht der Link auf dieses Unterkapitel,
  sonst auf den Abschnitt. Folien vor der ersten Trennfolie verlinken das Kapitel.
- Genauer zuordnen mit dem Attribut `buch="<anker>"` an der Folie
  (`## Likelihood berechnen {buch="berechnung-der-likelihood"}`) oder an der Trennfolie, dann gilt
  es für den ganzen Abschnitt. Für Folien, die klar zu einem Unterkapitel gehören, setzen.
- **Warnungen abarbeiten:** Fehlt ein Abschnitt oder Anker im Buch, meldet das Skript ihn.
  Passenden Abschnitt im Kapitel suchen und `buch="..."` setzen. Gibt es keinen, bleibt der
  Kapitellink.
- Das Skript ist wiederholbar: Es ersetzt selbst gesetzte Fußzeilen, auch reine Texttitel, und
  lässt von Hand geschriebene andere stehen. Nach Änderungen an Überschriften erneut aufrufen.

Ist die dynamische Fußzeile im Zielprojekt nicht gewünscht (nicht explizit vom Nutzer verlangt),
diesen Teilschritt weglassen und nur die Trennfolien selbst einfügen (ohne `footer=false` und
ohne `::: footer :::`-Blöcke).

## 2b. Badge „zentral" übertragen (Pflicht)

Trägt eine Buchüberschrift das Attribut `{.zentral}` (Badge „zentral" hinter der Überschrift,
Filter `specifics/zentral.lua`), übernimm es auf die Folie(n) des Abschnitts:

- **Trennfolie** (`# Titel {.center footer=false}`) bekommt `{.center footer=false .zentral}`,
  sofern der markierte Buchabschnitt eine `##`-Trennfolie hat; dann kein Badge auf den Inhaltsfolien.
- **Inhaltsfolien** (Abschnitt ohne eigene Trennfolie, z. B. ein `###`-Buchabschnitt): nur die
  erste passende Inhaltsfolie bekommt `{.zentral}` (z. B. `## Titel {.smaller .zentral}`),
  nicht jede Folie, sonst wird das Badge inflationär.
- Bei `###`-Buchabschnitten, die auf einer Folie landen: `{.zentral}` an die Folienüberschrift.
- Das Attribut im Buchkapitel ist die einzige Quelle. Beim Aktualisieren eines Decks die Menge der
  markierten Folien mit dem Kapitel abgleichen (Markierung ergänzen oder entfernen).
- Filter und Styling kommen aus dem Projekt (in Start:Bayes: `slides/_quarto.yml` und
  `slides/start-bayes.scss`). Kennt das Projekt `{.zentral}` nicht, entfällt dieser Schritt.

## 2c. Diagramm vor Aufzählung (Pflicht)

Vor dem Schreiben von Aufzählungspunkten für jede Inhaltsfolie prüfen, ob ein Schema oder
Diagramm den Sachverhalt zeigen kann. Welche Darstellung zu welchem Zusammenhang passt und wie
Schemata aussehen sollen, steht im Skill `folien-design`, Abschnitt 2a
(eigenes Plugin; falls installiert, vorher lesen). Für Decks aus Buchkapiteln gilt
zusätzlich:

- **Reihenfolge der Quellen:** zuerst eine Abbildung oder ein Diagramm des Kapitels übernehmen
  (Schritt 2, Punkt 4 und 5), erst danach ein eigenes Schema zeichnen.
- **Inhaltstreue:** Eigene Schemata zeigen nur Beziehungen, die im Kapitel stehen, mit den
  Begriffen und der Notation des Kapitels.
- **Rendern:** eigene Mermaid-Schemata wie in Schritt 2, Punkt 5 als PNG, immer mit `fig-alt`.
- **ggplot2-Schemata:** Da Decks keinen Code ausführen, ein Skript `slides/abbildungen/<deck>.R`
  anlegen, das PNGs daneben speichert (`ggsave`, ca. 7.5 Zoll breit). Nicht in Ordner legen,
  deren Inhalt den Cache des Buchs steuert (in Start:Bayes z. B. `R-Code/`, `funs/`).
- **Sichtprüfung:** jede Folie mit neuem Schema als Bild ansehen; abgeschnittene Beschriftungen
  im Bild findet `check_overflow.py` nicht.
- **Text bleibt** bei Lernzielen, Definitionen und Sätzen (Schritt 2, Punkt 7), Formeln, Zitaten
  und losen Sammlungen ohne inneren Zusammenhang.
- **Beim Aktualisieren eines bestehenden Decks** nur neue oder inhaltlich geänderte Folien
  umstellen. Weitere geeignete Folien im Bericht nennen, nicht ungefragt umbauen.

## 3. Rendern & Fehler beheben

```bash
cd slides && quarto render <kapitel>.qmd
```

Render muss fehler- und warnungsfrei durchlaufen (insbesondere keine
"Unable to resolve crossref"-Meldungen).

## 4. Überlauf prüfen (Pflichtschritt)

RevealJS zeigt überlaufenden Folieninhalt nicht automatisch mit Scrollbalken an — zu viel Inhalt
"fließt unten über" (vertikal) oder läuft rechts aus der Folie hinaus (horizontal, typisch bei
langen `$$…$$`-Formeln). Beides ist mit bloßem Lesen des Quelltexts nicht zuverlässig erkennbar
und muss automatisiert per Headless-Chrome geprüft werden (`check_overflow.py` misst sowohl
`scrollHeight` als auch `scrollWidth` jeder Folie gegen die konfigurierte Foliengröße):

```bash
# einmalig, z. B. in einem Scratch-Verzeichnis:
python3 -m venv /tmp/quarto-slides-venv
/tmp/quarto-slides-venv/bin/pip install --quiet websocket-client requests

# Prüfung (aus dem Projekt-Root heraus aufrufen, slides/ ist der Ordner mit dem gerenderten
# Deck). Braucht Internet (MathJax lädt vom CDN) und wartet bewusst mehrere Sekunden, bis
# MathJax das gesamte Deck fertig gesetzt hat — das ist kein Hänger, sondern nötig, damit
# Formelbreiten überhaupt korrekt gemessen werden können.
/tmp/quarto-slides-venv/bin/python \
  <pfad-zu-diesem-skill>/check_overflow.py slides/ <kapitel>.html
```

**Verlässlichkeit des Checkers:** `check_overflow.py` navigiert aktiv zu JEDER einzelnen Folie
(`Reveal.slide(h, v)`) statt alle `<section>`-Elemente pauschal im DOM abzufragen, und misst
gezielt das *innerste* `.present`-Element. Beides ist nötig, weil zwei subtile Bugs einen
Großteil der vertikalen Unter-Folien (Section-Divider-Stapel) sonst faktisch nie prüfen
(RevealJS setzt bei inaktiven Vertikal-Folien `display:none`, und bei aktiven Stapeln landet die
`.present`-Klasse auf ZWEI Elementen gleichzeitig — dem äußeren Stapel-Container und der
eigentlichen Folie — wodurch ein naiver `querySelector` das falsche, oft mit fixer Höhe
versehene äußere Element gemessen hätte). Meldet der Checker verdächtig viele identische Werte
für verschiedene Folien: erster Verdacht ist ein falsch gegriffenes Element, nicht ein echter
Überlauf — mit einem gezielten Einzel-Slide-Dump (siehe Kommentare im Skript) gegenprüfen, bevor
man blind Fixes anwendet.

Exit-Code 0 = keine überlaufende Folie und kein fehlendes Bild (Abschnitt 4a). Ausgabe zeigt pro überlaufender Folie Foliennummer, Titel,
und ob `height` (vertikal) und/oder `width` (horizontal) betroffen ist. Je nach Ursache in dieser
Reihenfolge beheben, danach neu rendern + erneut prüfen:

**Vertikaler Überlauf (`height`) — zu viel Inhalt insgesamt:**

Grundsatz wie in `folien-design`: erst kürzen, dann teilen, erst danach die Schrift verkleinern.
Bilder verkleinern und Spalten bilden ist vorher erlaubt, solange alles lesbar bleibt.

1. **Text kürzen:** Punkte straffen, Erläuterungen in `::: {.notes}` verschieben. Nichts
   stillschweigend streichen, Gekürztes im Bericht nennen.
2. **Bildbreiten reduzieren** (`{width="X%"}`), bei vorgerenderten Mermaid-PNGs (s. Schritt 2,
   Punkt 5) `width` am Bild bzw. am umgebenden Breiten-Wrapper. Beschriftungen im Bild müssen
   lesbar bleiben.
3. **Zwei-Spalten-Layout** für Folien mit klar trennbaren Blöcken (z. B. Diagramm + Definitionen):
   ```markdown
   :::: {.columns}
   ::: {.column width="40%"}
   <erster Block>
   :::
   ::: {.column width="60%"}
   <zweiter Block>
   :::
   ::::
   ```
4. **Folie teilen**, wenn sie danach immer noch zu voll ist.
5. **Letztes Mittel: `{.smaller}` auf die Überschrift** (`## Titel {.smaller}`), wenn der Inhalt
   zusammenbleiben muss (z. B. eine Definition im Wortlaut). Bereits vorhandenes `{.smaller}` in
   bestehenden Decks nicht ungefragt entfernen.

**Horizontaler Überlauf (`width`) — meist eine zu lange `$$…$$`-Formel oder ein langer
Inline-Term ($…$) in einem Bullet ohne Umbruchmöglichkeit:**

1. Lässt sich die Formel sinnvoll umbrechen: `\begin{aligned} … &= … \\ &= … \end{aligned}`
   verwenden.
2. Lässt sie sich nicht umbrechen (eine einzelne lange Zeile): **die Formel selbst in einen
   Font-Size-Wrapper packen**, direkt um das `$$…$$` (bzw. um die ganze Bullet-Zeile bei
   Inline-Formeln):
   ```markdown
   ::: {style="font-size: 0.7em;"}
   $$Pr(\ldots) = \ldots$$
   :::
   ```
   Je nach Länge 0.6–0.75em wählen und danach mit dem Checker verifizieren.

   **Wichtig — was NICHT funktioniert:** Eine globale CSS-Regel, die nachträglich auf die von
   MathJax erzeugten `.MathJax_Display`-Elemente zielt, hat **keine Wirkung**. MathJax v2
   (HTML-CSS-Output, von Quarto/RevealJS standardmäßig verwendet, falls kein v3-Override gesetzt
   ist) berechnet beim Typesetting einmalig absolute Pixelgrößen für die inneren
   Glyph-Elemente: eine spätere Änderung der `font-size` am äußeren Container — egal ob per CSS
   oder per JS — wird von den bereits gesetzten Kindelementen ignoriert (getestet und
   bestätigt). Der Font-Size-Wrapper funktioniert nur, weil er schon **vor** dem Rendern um den
   rohen `$$…$$`-Quelltext steht, sodass MathJax die reduzierte Schriftgröße direkt beim
   Typesetting berücksichtigt. Nachträgliches Verkleinern nach dem Rendern ist keine Option.
3. Als zusätzliches Sicherheitsnetz kann im projektweiten (oder deck-eigenen) CSS ergänzt werden:
   ```css
   .reveal .slides .MathJax_Display { overflow-x: auto; max-width: 100%; }
   ```
   Das verhindert nur, dass eine durchgerutschte Formel *unsichtbar* über den Rand hinausläuft
   (zeigt notfalls einen Scrollbalken) — ersetzt aber nicht den Font-Size-Wrapper als eigentliche
   Lösung.

Wiederhole Render + Überlaufprüfung, bis der Exit-Code 0 ist und keine Folie mehr overflowt.

## 4a. Prüfen, ob Bilder und Diagramme angezeigt werden (Pflichtschritt)

Ein fehlerfreier Render heißt nicht, dass die Bilder auf den Folien auch zu sehen sind. Nach jedem
Rendern prüfen, immer an den **gerenderten** Folien, nicht am Quelltext.

**1. Automatisch:** `check_overflow.py` (Aufruf wie in Abschnitt 4) prüft auf jeder Folie mit und
meldet Treffer als `IMAGE <Datei>: <Problem>`. In der Zusammenfassung muss `not_displayed=0` stehen.
Außerdem `images=` mit der erwarteten Zahl vergleichen: Ist sie zu klein, fehlt ein Bild schon im
HTML, das kann das Skript nicht als Fehler erkennen.

| Meldung | Übliche Ursache und Abhilfe |
|---|---|
| `file missing or not loadable` | Pfad relativ zu `slides/` falsch (`../` vergessen), Groß-/Kleinschreibung, PNG nicht erzeugt (`render_mermaid.sh`, `slides/abbildungen/<deck>.R`) oder `<kapitel>_files/` gelöscht, etwa durch einen anderen Render. Datei erzeugen oder Pfad korrigieren |
| `displayed with zero size` | Meist `.r-stretch`: Quarto streckt das einzige Bild einer Folie auf den Restplatz, bei voller Folie bleibt keiner. `{.nostretch}` an die Folienüberschrift und feste `width`, sonst Text kürzen oder Folie teilen |
| `diagram not rendered`, `syntax error in diagram` | Mermaid-Block auf der Folie: als PNG vorrendern (Schritt 2, Punkt 5) |
| `embedded as PDF instead of an image` | Abbildung als PDF erzeugt: PNG oder SVG verwenden |
| `timeout while loading` | Externes Bild nicht erreichbar: lokal ablegen |
| nur `height …` (Überlauf), keine `IMAGE`-Zeile | Das Bild ist geladen, liegt aber unter dem Folienrand und ist deshalb nicht zu sehen: wie Überlauf beheben (Abschnitt 4) |

**2. Mit eigenen Augen:** Das Skript erkennt nicht, ob ein geladenes Bild den richtigen Inhalt hat
(leerer Plot, abgeschnittene Beschriftung, falsches Bild). Deshalb jede Folie mit neuem oder
geändertem Bild als Screenshot ansehen, bei einem neuen Deck alle Bildfolien:

```bash
google-chrome --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$(mktemp -d)" \
  --window-size=1280,720 --virtual-time-budget=8000 --screenshot=folie.png \
  "file:///<absoluter-pfad>/slides/<kapitel>.html#/<h>/<v>"
```

`<h>` und `<v>` zählen ab 0, die Ausgabe des Skripts (`slide 3.2`) ab 1: `slide 3.2` ist `#/2/1`.

**3. Nach dem Veröffentlichen** (nur wenn die Folien in diesem Auftrag veröffentlicht werden): Lokal
sichtbare Bilder können online fehlen, weil Bildordner nicht mitkopiert, von `.gitignore` oder
`rsync --exclude` ausgelassen oder in der Schreibweise abweichend benannt sind (Linux-Server
unterscheiden Groß-/Kleinschreibung). Mindestens eine Bildfolie je Bildordner online aufrufen.

Bilder nicht stillschweigend entfernen, um die Prüfung zu bestehen. Lässt sich eines nicht
beschaffen, im Bericht nennen.

## 5. Bericht

Am Ende kurz zusammenfassen: Anzahl Folien, Render-Status, verwendete Bilder, Ergebnis der
Bildprüfung (Abschnitt 4a), ggf. behobene Überlauf-Folien. Selbst gezeichnete Schemata (Schritt 2c) einzeln mit Folientitel nennen, damit
der Nutzer sie fachlich prüfen kann.

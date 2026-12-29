---
name: folien-design
description: Gestaltungsregeln, Theme und Folientypen für gut aussehende Quarto/RevealJS-Folien (Farben, Schrift, Weißraum, Textmenge, Layout, Schemata und Diagramme statt Aufzählungen). Nutze diesen Skill, wenn Folien gestaltet, verschönert, vereinheitlicht oder auf ihr Aussehen geprüft werden sollen, wenn ein Folien-Theme oder SCSS angelegt oder geändert wird, oder wenn ein Vortrag ohne Buchkapitel entsteht ("Folien schöner machen", "Design der Folien", "Theme für Folien", "Folien wirken überladen", "Aufzählung als Diagramm"). Für das Erzeugen eines Decks aus einem Buchkapitel und für Überlauf ist quarto-slides zuständig, für ggplot2-Diagramme ggplot-diagramme.
---

# Folien-Design

Ruhige Folien: weißer Grund, eine Aussage, wenig Text, Sachverhalte möglichst als Bild statt als Liste. Farbe nur, wo sie etwas bedeutet. Keine Schnörkel: Was keine Information trägt, fällt weg.

## 1. Zuerst: Was hat das Projekt schon?

**Projektkonventionen haben Vorrang.** Vorhandene Decks, `_quarto.yml` und SCSS ansehen, bevor etwas eingebunden wird.

| Lage | Vorgehen |
|---|---|
| Projekt hat `start-bayes.scss` | Theme behalten. Nur bei Bedarf `folien-typen.scss` danebenlegen: `theme: [default, start-bayes.scss, folien-typen.scss]` |
| Projekt hat ein anderes Theme | Theme behalten, nur die Regeln aus Abschnitt 2 bis 4 anwenden. `folien-typen.scss` braucht die `$sb-`Variablen (`$sb-navy`, `$sb-blau`, `$sb-orange`, `$sb-grau`) |
| Kein Theme | `folien-theme.scss`, `folien-typen.scss`, `folien-fonts.css` und `fonts/` aus `assets/` neben das Deck kopieren |

YAML für neue Decks:

```yaml
format:
  revealjs:
    theme: [default, folien-theme.scss, folien-typen.scss]
    css: folien-fonts.css
    width: 1280
    height: 720
    slide-number: true
    fig-width: 10
    fig-height: 4.6
    fig-format: png
    fig-dpi: 200
```

Bei bestehenden Decks `width`/`height` nicht ändern: Umbrüche und Überlauf hängen daran.

## 2. Inhalt je Folie

1. **Eine Aussage pro Folie.** Zwei Aussagen sind zwei Folien.
2. **Die Überschrift ist die Aussage**, als kurzer Satz ("Schwerere Autos fahren weniger weit"), nicht das Thema ("Gewicht und Verbrauch"). Ausnahmen: Lernziele, Definitionen, Decks aus Buchkapiteln, deren Überschriften `quarto-slides` übernimmt, und Folien nach dem Muster **erst zeigen, dann deuten**: Soll das Publikum ein Muster selbst entdecken, steht dort eine Frage oder neutrale Überschrift ("Wie hängen Gewicht und Verbrauch zusammen?"), die Deutung folgt als Fragment oder auf der nächsten Folie. Möglichst einzeilig, höchstens zwei Zeilen.
3. **Diagramm vor Aufzählung**: Für jede Folie zuerst eine visuelle Darstellung suchen (Abschnitt 2a). Aufzählungspunkte sind die Ausweichlösung, nicht der Normalfall.
4. **Wenig Text**: Wo Text bleibt, Richtwert höchstens 5 Punkte mit je einer Zeile, etwa 40 Wörter. Der Rest kommt in `::: {.notes}`.
5. **Die Bildform bestimmt das Layout** (Breite geteilt durch Höhe, bei Diagrammen `fig-width`/`fig-height`):
   - **Etwa quadratisch oder hochkant (bis ca. 1.5, also auch 7:5-Diagramme): zweispaltig**, Bild auf der einen Seite, Text auf der anderen (`.bild-text`). Gilt für Diagramme, Fotos und Schemata.
   - **Breiter**: Bild über die volle Breite, Aussage in der Überschrift, höchstens ein Satz darunter.
   - Der Text in der Spalte erklärt das Bild (2 bis 4 kurze Punkte). Nichts erfinden, um die Spalte zu füllen: Text aus der Vorlage oder das Ablesen des Diagramms nehmen.
6. **Keine Schnörkel**: Text steht direkt auf der Folie, nicht in einer Box, auf einer Farbfläche oder in einem Rahmen. Auch Definition und Merksatz brauchen keinen Callout (Abschnitt 3).
7. **Abwechslung nach Inhalt**: Folgen zwei Listenfolien aufeinander, für beide noch einmal nach einem Schema, Vergleich oder einer Frage suchen.

## 2a. Diagramm vor Aufzählung

Vor dem Schreiben von Punkten fragen: **Wie hängen die Punkte zusammen?** Der Zusammenhang bestimmt die Darstellung:

| Zusammenhang | Darstellung | Werkzeug |
|---|---|---|
| Ablauf, Schritte, Verfahren | Flussdiagramm | Mermaid `flowchart LR` |
| Entscheidung, Wenn-dann | Entscheidungsbaum | Mermaid `flowchart TD` |
| Ursache und Wirkung, Einflüsse | Kausalgraph (DAG) | Mermaid oder Graphviz |
| Ober- und Unterbegriffe, Teile eines Ganzen | Baum | Mermaid `flowchart TD` |
| Kreislauf, Rückkopplung | Zyklus | Mermaid oder Graphviz |
| Zeitliche Abfolge | Zeitstrahl | Mermaid `timeline` |
| Zwei Merkmale mit je zwei Ausprägungen | Vierfelderschema | Tabelle oder ggplot2 |
| Überschneidung, Teilmengen | Mengendiagramm | ggplot2 oder SVG |
| Zahlen, Verteilung, Zusammenhang von Variablen | Datendiagramm | ggplot2 (Skill `ggplot-diagramme`) |
| Gegenüberstellung | `.vergleich` oder Tabelle | Abschnitt 4 |

**Regeln für Schemata**

- **Ersetzen, nicht verdoppeln**: Das Schema tritt an die Stelle der Punkte. Daneben oder darunter steht nur, was das Bild nicht zeigt; Erläuterungen kommen in `::: {.notes}`.
- **Klein halten**: Richtwert höchstens 7 Knoten, je Knoten 1 bis 4 Wörter. Mehr Knoten: vereinfachen oder auf zwei Folien teilen.
- **Pfeile bedeuten etwas** (führt zu, folgt auf, ist Teil von). Ist die Bedeutung nicht offensichtlich, den Pfeil beschriften. Keine Beziehung zeichnen, die die Vorlage nicht hergibt.
- **Richtung nach Platz**: `LR` für volle Breite, `TD` für zweispaltiges Layout (`.bild-text`).
- **Farbe**: Grundton neutral, höchstens ein Knoten im Akzent, Farben aus Abschnitt 3.
- **Schriftgröße im Bild**: Beschriftungen auf der Folie etwa so groß wie der Fließtext. ggplot2-Schemata dafür klein rechnen (etwa 7.5 Zoll breit bei 75 bis 85 % Folienbreite), nicht 10 Zoll.
- **Jede Schemafolie als Bild ansehen** (Abschnitt 6): Abgeschnittene Beschriftungen im Bild und zu kleine Schrift meldet der Überlaufcheck nicht.
- `fig-alt` nennt die Aussage und die Beziehungen, nicht nur "Flussdiagramm".

**Mermaid nie als ` ```{mermaid} `-Block auf die Folie setzen**: Beschriftungen werden in RevealJS abgeschnitten. Quelltext als `mermaid/<deck>-<slug>.mmd` ablegen, mit `render_mermaid.sh` als PNG rendern und als Bild einbinden. Ablauf und Bildbreite: Skill `quarto-slides`, Schritt 2, Punkt 5.

Beispiel: Statt der drei Punkte "Vorwissen festlegen", "Daten erheben", "Vorwissen aktualisieren":

```text
flowchart LR
  A[Priori] --> C[Posteriori]
  B[Daten] --> C
  classDef default fill:#F4F6F8,stroke:#16324F,color:#1F2933
  classDef akzent fill:#0072B2,stroke:#0072B2,color:#FFFFFF
  class C akzent
```

```markdown
## Die Posteriori verbindet Vorwissen und Daten

![](mermaid/bayes-update.png){fig-alt="Priori und Daten führen gemeinsam zur Posteriori" width="530px"}
```

**Wann Text bleibt**: Lernziele, Definitionen im Wortlaut, Formeln, Zitate und lose Sammlungen ohne inneren Zusammenhang. Kästen, die nur Aufzählungspunkte einrahmen, sind kein Diagramm. Findet sich kein echter Zusammenhang, ist eine kurze Liste ehrlicher.

## 2b. Das Deck als Ganzes

**Titelkette**: Nur die Überschriften nacheinander lesen. Sie müssen allein den Gedankengang ergeben. Lücken, Sprünge und Wiederholungen zuerst in der Gliederung beheben, dann Folien gestalten. Bei Decks aus Buchkapiteln sind die Überschriften vorgegeben: Auffälligkeiten nur im Bericht nennen.

**Rhythmus in der Lehre** (Richtwerte, für Vorlesungen und Kurse):

- Auf eine Definition folgt spätestens nach zwei Folien ein Beispiel.
- Höchstens 3 bis 4 Theoriefolien am Stück, dann Beispiel, Anwendung oder Frage.
- 2 bis 3 Publikumsfragen (`.frage`) pro Vorlesung.
- Weniger als 5 neue Symbole je Folie, Notation schrittweise aufbauen.

Fehlt bei Decks aus Buchkapiteln ein Beispiel oder eine Frage in der Vorlage, nichts erfinden, sondern die Stelle im Bericht nennen.

## 3. Farbe, Schrift, Raum

| Rolle | Farbe |
|---|---|
| Überschrift, dunkle Folien | Marine `#16324F` |
| Akzent, Links, Aufzählungszeichen | Blau `#0072B2` |
| Signal: Balken an Titel, Abschnitt, Aussage | Orange `#E69F00`, sparsam, **nie als Text auf Weiß** |
| Akzent auf dunklem Grund | Himmelblau `#56B4E9` |
| Fließtext | `#1F2933` |
| Quelle, Fußzeile | Grau `#66717E` |

- Die Akzentfarben sind Okabe-Ito und passen zu `ggplot-diagramme`. Keine weiteren Farben einführen. Bedeutung nie nur über Farbe zeigen.
- **Dunkler Grund ist ein Signal**: nur Titel, Abschnitt und Publikumsfrage.
- **Eine Schrift, zwei Schnitte** (400, 600). Hervorheben mit **fett**, nicht mit Unterstreichung oder Versalien, je Folie ein bis zwei Stellen.
- **Größe**: Fließtext bleibt in Themengröße. Passt es nicht, erst kürzen, dann teilen, erst danach `{.smaller}`. Zwei Verkleinerungen übereinander sind ein Zeichen, dass die Folie geteilt werden muss.
- **Linksbündig**, Weißraum stehen lassen. Leere Fläche nicht mit Schmuckbildern füllen.
- **Keine Schnörkel.** Test für jedes Element: Geht Information verloren, wenn es wegfällt? Wenn nein, weglassen. Das betrifft vor allem:
  - Text in farbigen oder umrandeten Boxen, Karten und Callouts
  - Rahmen, Schatten, Verläufe und runde Ecken, auch um Diagramme
  - zusätzliche Zierlinien und Balken, Schmuck-Icons, Emojis, Badges
  - Text, der nur wiederholt, was Überschrift oder Bild schon sagen

  Hervorheben über Wortlaut, Position, Weißraum und **fett**. Erlaubt bleibt, was etwas bedeutet: Knoten in Schemata, Achsen, Trennlinien in Tabellen, Code-Blöcke. Die Linien und Balken, die das Theme selbst setzt, bleiben, aber keine weiteren ergänzen.
- Animation (`.fragment`) nur, wenn die Reihenfolge didaktisch zählt, etwa Frage vor Antwort.

## 4. Folientypen

Lauffähige Beispiele für alle Typen: `assets/beispiel.qmd`.

| Zweck | Umsetzung |
|---|---|
| Neuer Abschnitt | `# Titel {.center footer=false}`, darunter höchstens ein Satz |
| Kernsatz | `## Satz {.aussage}`, darunter höchstens eine Zeile |
| Publikumsfrage | `## Frage? {.frage}`, darunter der Arbeitsauftrag |
| Ablauf, Struktur, Ursache | Aussage als Überschrift, Schema statt Punkten (Abschnitt 2a) |
| Breites Diagramm | Aussage als Überschrift, ein Diagramm, `::: {.quelle}` |
| Kennzahl | `::: {.zahl}` mit der Zahl, darunter ein Satz Einordnung |
| Vergleich | `:::: {.vergleich}` mit zwei `::: {.seite}`, je eine fette Titelzeile (`**Titel**`) und gleich viele Punkte. Entsprechen sich die Punkte zeilenweise, ist eine Tabelle besser |
| Definition | Normaler Text ohne Box, der Begriff **fett** am Satzanfang. Ausnahme: Decks aus Buchkapiteln, dort gilt die Callout-Regel von `quarto-slides` |
| Merksatz | Eigene Folie mit `.aussage`, keine Box |
| Etwa quadratisches Bild oder Diagramm | `## Aussage {.nostretch}`, `:::: {.bild-text}` mit `::: {.bild}` und `::: {.text}`; Diagramm mit `fig-width` und `fig-height` um 4.5 (nicht größer, sonst werden Achsen in der halben Breite zu klein) |

Die Blöcke im Vergleich brauchen die Klasse `.seite`: Quarto löst namenlose Blöcke (`::: {}`) auf, dann zerfällt das Raster. **Keine `###`-Überschrift am Anfang eines Blocks**: Pandoc macht daraus eine verschachtelte `<section>`, reveal.js zählt sie als Folie, und Nummern und Navigation stimmen nicht mehr.

`.nostretch` verhindert, dass Quarto das einzige Bild einer Folie automatisch streckt und dabei das Raster stört. Ohne `folien-typen.scss` dasselbe Layout mit Quartos `:::: {.columns}` und zwei `::: {.column width="50%"}` bauen.

Varianten: `:::: {.bild-text .bild-gross}` (Bild 60 %) für fertige Diagramme mit kleinen Achsentexten oder mehreren Teilbildern, `:::: {.bild-text .bild-klein}` (Bild 40 %, höchstens 340 px hoch), wenn unter den Spalten noch Text steht. Formeln und mehr als etwa 7 Textzeilen passen nicht neben ein Bild: Folie teilen.

Bei Diagrammfolien steht die Aussage in der Überschrift, also kein zusätzlicher Plot-Titel. **Den Kernbefund auch im Diagramm markieren**: die entscheidende Gruppe, Linie oder Stelle im Akzent, der Rest grau, oder direkt beschriftet (Umsetzung: `ggplot-diagramme`). Bei "erst zeigen, dann deuten" kommt die Markierung erst mit der Deutung. `fig-alt` immer setzen.

## 4a. Link zum Begleitbuch

Gehört zum Deck ein Buch, verlinkt **jede Inhaltsfolie den passenden Abschnitt oder das passende Unterkapitel**, so genau wie möglich: Unterkapitel vor Abschnitt vor Kapitel. Ohne Begleitbuch entfällt die Regel.

**Standardort ist die Fußzeile**, am Ende der Folie:

```markdown
::: footer
[Titel des Buchabschnitts](https://<buch-url>/<kapitel>.html#<anker>){target="_blank"}
:::
```

- **Linktext** ist der Titel des Buchabschnitts, nicht "hier" oder die nackte URL. Kein Icon, kein Button.
- **Anderer Ort**, wenn die Fußzeile nicht passt (belegt, ausgeblendet oder zu lang): Link in `::: {.quelle}` unter dem Inhalt. Nur ein Buchlink je Folie, nicht an beiden Stellen.
- **Ohne Link**: Titel- und Abschnittsfolien (`footer=false`). Behandelt eine Folie nichts aus dem Buch, keinen Link erfinden.
- **Adresse**: veröffentlichte Buch-URL verwenden (`site-url` in der `_quarto.yml` des Buchs), keine lokalen Pfade, damit der Link auch in weitergegebenen Folien funktioniert.
- **Anker**: die ID der Überschrift (`{#sec-...}`), sonst die automatisch erzeugte ID im gerenderten Buch-HTML nachsehen, nicht raten.
- **Decks aus Buchkapiteln**: Links nicht von Hand setzen, sondern mit `add_section_footers.py <deck>.qmd --buch-url <kapitel-url>` aus `quarto-slides` (dort Abschnitt 2a). Genauere Ziele über `buch="<anker>"` an der Folienüberschrift.

## 5. Bestehendes Deck überarbeiten

1. Deck rendern und **alle Folien als Bild ansehen**, nicht nur den Quelltext.
2. Die auffälligsten Folien nennen: zu voll, mehrere Aussagen, Themen-Überschrift, zu kleine Schrift, Aufzählung statt möglichem Schema (Abschnitt 2a).
3. Inhalt nicht stillschweigend streichen: Gekürztes in die Notizen verschieben und im Bericht nennen.
4. Allgemeine Änderungen ins SCSS, nicht als `style="..."` an einzelne Folien.

## 6. Prüfen

- Überlauf: `python3 <pfad-zum-skill-quarto-slides>/check_overflow.py <ordner> <deck>.html`
- Folienbilder mit Chrome headless, mehrere parallel mit je eigenem `--user-data-dir`. Folien unter einer `#`-Abschnittsfolie liegen **vertikal**: `deck.html#/1/3`, nicht `#/4`. Sonst zeigt jedes Bild nur die Abschnittsfolie.

```bash
google-chrome --headless=new --disable-gpu --hide-scrollbars --user-data-dir="$(mktemp -d)" \
  --window-size=1280,720 --virtual-time-budget=4000 --screenshot=folie.png "file:///pfad/deck.html#/1/3"
```

**Blicktest** für neue oder stark geänderte Inhaltsfolien, bei großen Decks für die wichtigsten: Ein Subagent bekommt nur das Folienbild, ohne Quelltext, Notizen und geplante Aussage. Auftrag:

> Sieh dir das Bild an wie jemand im Publikum, der es nur wenige Sekunden sieht. Nenne: (1) was zuerst auffällt, (2) was die Folie aussagt, in einem Satz, (3) was nicht lesbar ist. Keine Bewertung, keine Vorschläge.

Weicht (2) von der geplanten Aussage ab oder fällt zuerst etwas Nebensächliches auf, die Folie überarbeiten und erneut zeigen. Ohne Subagenten den Test selbst am Bild machen und das im Bericht sagen.

Checkliste:

- [ ] Titelkette: Ergeben die Überschriften allein den Gedankengang?
- [ ] Aussage in 5 Sekunden erkennbar (Blicktest)?
- [ ] Kernbefund im Diagramm markiert?
- [ ] Lehre: Beispiel nach jeder Definition, höchstens 3 bis 4 Theoriefolien am Stück?
- [ ] Überschrift ein Satz (Ausnahmen in Abschnitt 2), höchstens zwei Zeilen?
- [ ] Für jede verbliebene Aufzählung geprüft, ob ein Schema oder Diagramm sie ersetzen kann?
- [ ] Schemata: höchstens etwa 7 Knoten, Beschriftungen vollständig und lesbar?
- [ ] Aus der letzten Reihe lesbar, auch Achsen und Quelle?
- [ ] Etwa quadratische Bilder zweispaltig mit Text daneben?
- [ ] Keine Schnörkel: keine Textboxen, Farbflächen, Rahmen oder Schmuckelemente ohne Information?
- [ ] Orange nur als Fläche oder Linie?
- [ ] Dunkle Folien nur für Titel, Abschnitt, Frage?
- [ ] Bei Decks mit Begleitbuch: Verlinkt jede Inhaltsfolie den passenden Buchabschnitt, und führt der Link samt Anker ans Ziel?
- [ ] Kein Überlauf, nichts abgeschnitten?
- [ ] Stimmt die Gesamtzahl der Foliennummer mit der Zahl der Folien überein?

## Pflege

`folien-theme.scss` ist aus `start-bayes.scss` (Projekt Start:Bayes!) abgeleitet, ohne die `@font-face`-Regeln. Diese stehen in `folien-fonts.css`, damit die Schriftpfade in jedem Projekt stimmen. Schriftlizenz: `assets/fonts/OFL.txt`, beim Kopieren mitnehmen.

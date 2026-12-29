---
name: ggplot-diagramme
description: Regeln und Code für klare, reproduzierbare ggplot2-Diagramme, die in HTML, PDF und Folien (Quarto/RevealJS) gut aussehen. Nutze diesen Skill immer, wenn ggplot2-Code geschrieben, überarbeitet oder bewertet wird, wenn Diagramme, Plots, Abbildungen oder Grafiken in R erstellt werden (Streudiagramm, Histogramm, Balken, Zeitreihe, Regressionsgerade, Boxplot), auch wenn der Nutzer nicht ausdrücklich nach Stil, Farben oder Theme fragt. Er legt Farben, Beschriftung, Linienlabels, Gitter, Größen und Export fest.
---

# ggplot-Diagramme

Ein Diagramm beantwortet eine Frage. Wenig Tinte, gute Lesbarkeit, ein Code für alle Medien.

**Projektkonventionen haben Vorrang.** Im Buchprojekt *Start:Bayes* (Quarto-Buch mit `_common.R`) erledigt eine Automatik viele Regeln selbst. Dann zuerst `references/start-bayes.md` lesen. Das Buch *Statistik1* nutzt dieselbe Automatik; seine Abweichungen stehen in `references/statistik1.md`.

## 1. Grundsätze

1. **Aussage zuerst**: Die Kernaussage steht als Satz da ("Gehälter steigen mit der Erfahrung"), nicht als Thema. Einzelplot: als `title`. In Quarto-Büchern/Berichten mit `fig-cap`: die Aussage ins `fig-cap`, kein zusätzlicher Plot-Titel (sonst doppelt).
2. **Wenig Tinte**: Alles weglassen, was keine Information trägt.
3. **Lesbar für alle**: farbenblind-sicher, graustufentauglich, Farbe nie als einziges Merkmal.
4. **Reproduzierbar**: aller Code im Dokument, Seed gesetzt, keine Handarbeit in Grafikprogrammen.
5. **Unsicherheit zeigen** (Intervalle, Streuung, Rohdaten), wo sinnvoll.
6. **Sprache**: Deutsch, Dezimalpunkt (durchgängig, auch im Fließtext), im Text `--` statt Gedankenstrich.

## 2. Farben

### Palette

| Rolle | Farbe | Hex |
|---|---|---|
| Punkte, Linien (1 Gruppe) | Dunkelgrau | `#4D4D4D` |
| Füllung (1 Gruppe), Balken, Histogramm | Mittelgrau | `#999999` |
| Gitterlinien | Hellgrau | `#D9D9D9` |
| Trend/Regressionsgerade über Punkten | Dunkelblau | `#0072B2` |
| Hervorhebung, 2 Gruppen | Orange, Dunkelblau | `#E69F00`, `#0072B2` |
| Folge ab 3 Gruppen | Orange, Blau, Bläulichgrün, Himmelblau, Zinnober, Rotviolett | `#E69F00` `#0072B2` `#009E73` `#56B4E9` `#D55E00` `#CC79A7` |
| Sequenzskala (Dichte, Hexbin) | Hellgrau bis Dunkelgrau | `#E5E5E5` → `#4D4D4D` |
| Text auf farbiger Fläche | Fast-Schwarz (auf Dunkelblau: Weiß) | `#1A1A1A` |

**Gelb nie** (auf Weiß kaum lesbar), auch nicht als Ende einer Farbskala (daher kein Viridis). Keine Regenbogenpaletten.

### Regeln

- **Grau ist der Standard** (Tufte): Punkte und Linien dunkelgrau, Flächen mittelgrau. Farbe nur, wenn bewusst etwas **hervorgehoben** wird oder Gruppen unterschieden werden.
- **1 Gruppe**: Farbe fest im Geom, nicht im `aes()`. Keine Legende.
- **Regressionsgerade über einer Punktwolke** ist die Kernaussage (Pop-out): Dunkelblau, `linewidth = 1.2`, Band im selben Blau mit `alpha = 0.2`. Eine nur dickere graue Linie reicht nicht, weil sich halbtransparente graue Punkte im Zentrum zu fast schwarzen Flächen addieren.
- **2 Gruppen**: Orange und Dunkelblau. Faktorstufen bewusst ordnen, damit diese beiden zu den ersten Gruppen gehören.
- **Ab 7 Gruppen**: nicht alle zeigen. Eine Gruppe hervorheben, den Rest grau, oder Facetten.
- **Gruppen nie nur über Farbe**: Punktgruppen zusätzlich per **Symbol** (`shape`) trennen, z. B. Kreis `16`, Dreieck `17`, Quadrat `15`, Raute `18`. So bleibt die Zuordnung in Graustufen und bei Farbsehschwäche erhalten.
- **Gruppierte Bänder** (`geom_smooth`, `geom_ribbon`): `fill` zusammen mit `color` auf die Gruppe mappen (gleiche Werte in `scale_fill_manual`), sonst sehen alle Bänder gleich aus.

### Textfarben

Orange und Himmelblau haben als Text auf Weiß zu wenig Kontrast. Für Text die abgedunkelte Variante nehmen, **fett**.

| Gruppe | Linie/Füllung | Text |
|---|---|---|
| 1 | `#E69F00` | `#B36B00` |
| 2 | `#0072B2` | `#0072B2` |
| 3 | `#009E73` | `#007A59` |
| 4 | `#56B4E9` | `#2B7FB0` |
| 5 | `#D55E00` | `#D55E00` |
| 6 | `#CC79A7` | `#A5527F` |

Die Textfarben ab Gruppe 3 sind Startwerte (Ziel: Kontrast ca. 4:1), nicht per Checker geprüft.

## 3. Achsen, Gitter, Legende je Diagrammtyp

Das ist die zentrale Tabelle. Sie ersetzt einzelne Gitter- und Achsenregeln.

| Diagrammtyp | Gitter | Achsenlinie, Ticks | Rug | Gruppen kennzeichnen |
|---|---|---|---|---|
| **Streudiagramm** (Rohdaten, ≥ 10 Punkte) | keins | Range-Frame, Ticks nur im Datenbereich | an beiden Achsen; ab 500 Punkten keiner | Farbe + Symbol; Label an der Trendlinie, Schlüssel im y-Titel; keine Legende |
| **Liniendiagramm** (Beobachtungen, z. B. Zeitreihe) | keins | Range-Frame | y immer; x nur bei < 50 Punkten oder unregelmäßigen Abständen | direkt am Linienende, nie Legende |
| **Hexbin** | keins | Range-Frame | keiner | graue Sequenzskala mit Legende |
| **Berechnete Kurve** (Dichte, Posterior, `dnorm`) | Wilke-Gitter, nur Werteachse | keine | – | direkt beschriften |
| **Histogramm** | Wilke-Gitter, nur y | keine | – | – |
| **Boxplot, Violin, Punkt + Intervall** | Wilke-Gitter, nur Werteachse | keine | – | direkt oder Legende unten |
| **Balken (Kategorien, Anteile)** | keins, keine y-Achse (Werte stehen am Balken) | keine | – | Kategorie im Balken, keine Legende |

Begriffe:
- **Range-Frame** (Tufte): Die Achsenlinie reicht nur vom kleinsten bis zum größten Datenwert (`ggthemes::geom_rangeframe`), Ticks nur dazwischen.
- **Rug**: Datenpunkte als graue Striche an der Achse (`geom_rug`, `#4D4D4D`, `alpha = 0.3`). Weggelassen, wo er zu einem grauen Balken verschmelzen würde.
- **Wilke-Gitter** (*Fundamentals of Data Visualization*): hellgraue Linien `#D9D9D9` nur an Haupt-Ticks, `linewidth` 0.4 (Folien 0.6). Keine Nebengitter, kein Rahmen, kein Hintergrund, keine Achsenlinien, keine Ticks.

Für alle Typen gilt:
- **Y-Titel oben**: horizontal über dem Panel, linksbündig, nicht gedreht neben der Achse.
- **Balken beginnen bei 0**, auch im Histogramm.
- **Legende möglichst im Plot**: Gruppen direkt beschriften (an Linien-/Geradenenden, im Balken). Für Punktgruppen den **Schlüssel in den y-Titel** schreiben: Symbol und Gruppenname in der Textfarbe der Gruppe, fett (siehe Abschnitt 5). Eine Legende (dann unten) nur als letzter Ausweg.
- **Facettentitel** fett, `panel.spacing` großzügig.

## 4. Punkte und Overplotting

- Wenn sich Punkte überdecken, bekommen sie `alpha < 1`, damit dichte Bereiche dunkler erscheinen:

  | Punkte im Layer | `alpha` |
  |---|---|
  | unter 100 | 1 |
  | ab 100 | 0.6 |
  | ab 300 | 0.35 |
  | ab 1000 | 0.15 |

  Das gilt auch für `geom_jitter`. Auf wenigen x-Stufen eher eine Stufe niedriger.
- Bei sehr vielen Punkten (mehrere Tausend) alternativ `geom_hex` mit grauer Sequenzskala.
- Hervorhebungspunkte (wenige, farbig) bleiben deckend.

## 5. Beschriftung

### Linien direkt beschriften

Bei `geom_line()`, `geom_path()`, `geom_smooth()` mit mehreren Gruppen steht das Label **direkt am Linienende**, keine Legende.

- Standard: `ggrepel::geom_text_repel()` am letzten Datenpunkt, Label in der Textfarbe der Gruppe, fett.
- Platz rechts schaffen: `expansion(mult = c(0.02, 0.2))`, sonst wird abgeschnitten.
- `geomtextpath` nur bei langen, glatten Linien.
- Liegen mehr als ca. 4 Linienenden dicht beieinander: Facetten oder Hervorhebung statt Labels.
- Auch bei anderen Merkmalen (z. B. `linetype`) nennt das Label die Gruppe.

Setup mit **einer** Identity-Skala (vermeidet zwei `color`-Skalen):

```r
library(ggplot2)
library(dplyr)
library(ggrepel)

okabe_linie <- c("#E69F00", "#0072B2", "#009E73", "#56B4E9", "#D55E00", "#CC79A7")
okabe_text  <- c("#B36B00", "#0072B2", "#007A59", "#2B7FB0", "#D55E00", "#A5527F")

# Fügt Linien- und Textfarbe als Spalten hinzu (Reihenfolge = Faktorstufen)
add_farben <- function(d, gruppe) {
  g <- as.integer(factor(d[[deparse(substitute(gruppe))]]))
  d$farbe_linie <- okabe_linie[g]
  d$farbe_text  <- okabe_text[g]
  d
}

d <- add_farben(d, gruppe)

ggplot(d, aes(jahr, wert, group = gruppe)) +
  geom_line(aes(color = farbe_linie), linewidth = 1) +
  geom_text_repel(
    data = \(x) filter(x, jahr == max(jahr)),
    aes(label = gruppe, color = farbe_text),
    fontface = "bold", direction = "y", hjust = 0, nudge_x = 0.3,
    segment.color = NA, show.legend = FALSE
  ) +
  scale_color_identity() +
  scale_x_continuous(expand = expansion(mult = c(0.02, 0.2))) +
  labs(title = "Aussage als Titel", x = "Jahr", y = "Wert (Einheit)",
       caption = "Quelle: ...") +
  theme_med(plot_medium())
```

### Gruppierte Punktwolke mit Trendlinien

Typisch: Regression mit einem Gruppenfaktor (zwei parallele Geraden). Keine Legende, sondern:

1. **Punkte** per Farbe **und** Symbol (`color` + `shape` auf die Gruppe).
2. **Label am Ende jeder Geraden** (Endpunkt je Gruppe, `group_by()` + `filter(x == max(x))`, denn die Geraden können unterschiedlich lang sein), fett, Textfarbe. Als `geom_label` mit leicht durchsichtigem weißem Grund ohne Rahmen, damit es über den Punkten lesbar bleibt.
3. **Schlüssel im y-Titel** über `ggtext::element_markdown()`: Symbol als HTML-Entity (`&#9679;` ●, `&#9650;` ▲, `&#9632;` ■, `&#9670;` ◆) plus Gruppenname, beides in der Textfarbe der Gruppe.
4. Alle Skalen mit `guide = "none"`.

```r
farben <- c(ohne = "#0072B2", mit = "#E69F00")
texte  <- c(ohne = "#0072B2", mit = "#B36B00")
formen <- c(ohne = 16, mit = 17)                 # Kreis, Dreieck

enden <- pred |> group_by(gruppe) |> filter(x == max(x)) |> ungroup()

ggplot(pred, aes(x)) +
  geom_ribbon(aes(ymin = ci_low, ymax = ci_high, fill = gruppe), alpha = 0.2) +
  geom_point(data = d, aes(y = y, color = gruppe, shape = gruppe), alpha = 0.4) +
  geom_line(aes(y = fit, color = gruppe), linewidth = 1.2) +
  geom_label(data = enden,
             aes(y = fit, label = paste(gruppe, "Abschluss"), color = I(texte[as.character(gruppe)])),
             hjust = 0, nudge_x = 1.5, fontface = "bold",
             fill = alpha("white", 0.85), linewidth = 0) +   # ggplot2 >= 3.5: kein Rahmen
  scale_color_manual(values = farben, guide = "none") +
  scale_fill_manual(values = farben, guide = "none") +
  scale_shape_manual(values = formen, guide = "none") +
  scale_x_continuous(expand = expansion(mult = c(0.02, 0.25))) +
  labs(x = "IQ der Mutter",
       y = paste0("IQ des Kindes; Mutter ",
                  "<b style='color:#0072B2'>&#9679; ohne</b> / ",
                  "<b style='color:#B36B00'>&#9650; mit</b> Schulabschluss")) +
  theme(axis.title.y = ggtext::element_markdown())   # bzw. plot.subtitle, wenn der y-Titel oben als Untertitel steht
```

**Label ohne Rahmen** (ggplot2 ab 3.5, geprüft mit 4.0): `label.size = 0` ist veraltet und entfernt den Rahmen nicht mehr. Stattdessen `linewidth = 0` (in `geom_label`) oder `border.colour = NA` (auch in `annotate("label", ...)`). Bei `ggrepel::geom_label_repel` (ab 0.9.6) ebenfalls `linewidth = 0`; `label.size = 0`/`NA` lässt dort den Rahmen stehen. Alternative ohne Kasten: `geom_text_repel()` mit weißem Halo (`bg.color = "white", bg.r = 0.15`).

Bei `easystats`-Plots (`plot(estimate_relation(...))`) lässt sich das kaum nachrüsten: die Vorhersagen als Data Frame nehmen und selbst plotten. PDF: prüfen, ob die Schrift die Symbol-Zeichen enthält.

### Referenzlinien

Dünn, gestrichelt, grau; der Wert als Text daneben (`annotate("text", ...)` mit `sprintf`), kein Label-Kasten. Text im Panel halten (`hjust = 1`), sonst wird er abgeschnitten.

### Achsen und Zahlen

- Achsen: Variable plus **Einheit**, keine Variablennamen aus dem Code.
- `caption`: Quelle, ggf. n.
- **Zahlen in Labels** (`geom_label`, `geom_text`, `annotate`, `geom_text_repel`): immer `sprintf("%.nf", x)`, **nie** `round(x, n)`. `round()` verschluckt Nullen (`0` statt `0.000`, `0.5` neben `0.25`). Innerhalb eines Plots gleich viele Nachkommastellen.

```r
geom_label(aes(label = sprintf("%.3f", p)))   # 0.000, 0.004, 0.698
```

## 6. Balkendiagramme

Gilt für Balken über Kategorien und Anteile, **nicht** für Histogramme (die behalten y-Achse und Gitter, siehe Abschnitt 3).

1. **Wert am Balken**: Höhe direkt an oder in den Balken schreiben. Dann entfallen y-Achse (`axis.text.y = element_blank()`) und Gitter.
2. **Keine Legende**: Kategorie in den Balken schreiben ("überlebt 73%"). Bei sehr kleinen Segmenten einzeilig.
3. **Farben mit Graustufen-Kontrast**: Dunkelblau und Orange; hell/dunkel trennt auch im Schwarz-Weiß-Druck.
4. **Textfarbe je Füllung**: weiß auf Dunkelblau, `#1A1A1A` auf Orange, per Spalte und `scale_color_identity()`, fett.
5. **Trennung**: weißer Rand (`geom_col(color = "white", linewidth = 1.2)`), bei gestapelten Balken als Trennlinie.
6. `theme_med()` setzt `panel.grid.major.x/.y` einzeln. Zum Entfernen **beide** auf `element_blank()` setzen, nicht nur `panel.grid`.

```r
ggplot(df, aes(x, anteil, fill = status)) +
  geom_col(position = "fill", color = "white", linewidth = 1.2, width = 0.85) +
  geom_text(aes(label = label, color = textfarbe),
            position = position_stack(vjust = 0.5), fontface = "bold") +
  scale_fill_manual(values = c(nein = "#E69F00", ja = "#0072B2")) +
  scale_color_identity() +
  theme(legend.position = "none", axis.text.y = element_blank(),
        panel.grid.major.x = element_blank(), panel.grid.major.y = element_blank())
```

## 7. Diagrammtyp wählen

- **Verteilung**: Histogramm, Dichte, Boxplot, Violin, möglichst mit Rohdaten (`geom_jitter`).
- **Gruppenvergleich**: Punkte mit Intervall oder Balken (Achse bei 0).
- **Zusammenhang**: Streudiagramm (Overplotting siehe Abschnitt 4) oder `geom_hex`.
- **Zeit**: Linien, wenige Serien, direkt beschriftet.
- **Anteile**: gestapelte Balken, wenige Kategorien.

## 8. Theme, Größen, Export

Ein Theme mit Parameter `medium`. Die Schriftgröße gilt für die **fertige** Größe im Dokument; daher feste `fig-width`/`fig-height` passend zum Medium.

| Medium | Breite × Höhe (inch) | `base_size` | Format |
|---|---|---|---|
| HTML | 8 × 5 | 13 | SVG (bei sehr vielen Punkten PNG, dpi 150) |
| PDF (A4) | 6 × 4 | 10.5 | PDF (Vektor) |
| Folien 16:9 | 10 × 5.6 | 19 | PNG, dpi 200 |

Hat ein Projekt eigene, eingespielte Größen (z. B. Start:Bayes), gelten diese.

**Teilbilder** (zwei Plots nebeneinander, `layout-ncol: 2`): nicht die Schrift per `theme(text = ...)` hochsetzen, sondern das Bild kleiner rechnen (`fig-width` ca. 2/3 der normalen Breite, z. B. 4 statt 6). Dann wachsen Schrift, Punkte und Linien gemeinsam und wirken im halbbreiten Bild wie im Einzelbild. In Quarto-Büchern zentral als Chunk-Option lösen, z. B. `#| teilbild: true` mit einem `knitr::opts_hooks`-Hook, der `fig.width` setzt. Für Ausnahmen hat `theme_med()` ein Argument `base_size`.

```r
theme_med <- function(medium = c("html", "pdf", "folien"),
                      grid = c("both", "h", "v", "none"),
                      base_size = NULL) {
  medium <- match.arg(medium)
  grid <- match.arg(grid)
  bs <- if (is.null(base_size)) switch(medium, html = 13, pdf = 10.5, folien = 19) else base_size
  lw <- if (medium == "folien") 0.6 else 0.4
  gl <- element_line(color = "#D9D9D9", linewidth = lw)
  off <- element_blank()

  theme_minimal(base_size = bs) +
    theme(
      plot.title.position = "plot",
      plot.title = element_text(face = "bold"),
      panel.grid.minor = off,
      panel.grid.major.x = if (grid %in% c("both", "v")) gl else off,
      panel.grid.major.y = if (grid %in% c("both", "h")) gl else off,
      axis.line = off,
      axis.ticks = off,
      legend.position = "bottom"   # Fallback; Linien/Balken direkt beschriften
    )
}

# Medium erkennen. Für Folien im Setup-Chunk: options(plot_medium = "folien")
plot_medium <- function() {
  if (knitr::is_latex_output()) "pdf" else getOption("plot_medium", "html")
}
```

Quarto-YAML:

```yaml
format:
  html:     { fig-width: 8,  fig-height: 5,   fig-format: svg }
  pdf:      { fig-width: 6,  fig-height: 4,   fig-format: pdf }
  revealjs: { fig-width: 10, fig-height: 5.6, fig-format: png, fig-dpi: 200 }
```

Bei Quarto-Büchern mit mehreren Formaten: ein zentrales Setup (Theme, Farben, `plot_medium`).

### Medienspezifisch

- **HTML**: statisch, wenn Interaktivität keinen Mehrwert bringt. `fig-alt` immer setzen.
- **PDF**: Vektorformat, Schrift eingebettet, graustufentauglich, keine Emojis im Plot.
- **Folien**: eine Aussage pro Folie, Schrift mindestens 18 pt, `linewidth` 1 bis 1.5, größere Punkte, weniger Ticks und Text, hoher Kontrast.
- **Schrift**: Systemschrift, sofern das Projekt nichts anderes festlegt (eigene Schriften machen beim PDF-Export oft Probleme).

## 9. Schwellenwerte auf einen Blick

| Wert | Bedeutung |
|---|---|
| 10 Punkte | ab hier gilt ein Punkt-/Linien-Layer als Streu-/Liniendiagramm (Range-Frame, Rug) |
| 50 Punkte | Liniendiagramm: X-Rug nur darunter (oder bei unregelmäßigen Abständen) |
| 100 / 300 / 1000 Punkte | Overplotting-Alpha 0.6 / 0.35 / 0.15 |
| 500 Punkte | darüber kein Rug |
| 4 Linienenden | mehr davon dicht beieinander: Facetten statt Labels |
| 7 Gruppen | ab hier nicht mehr alle farbig zeigen |

## 10. Don'ts

- 3D-Effekte, Tortendiagramme mit vielen Segmenten
- Regenbogenpaletten, Viridis, Gelb
- Zwei y-Achsen
- Abgeschnittene Balkenachsen
- Legende bei Linien oder Balken; bei Punktgruppen nur, wenn Label im Plot und Schlüssel im y-Titel nicht gehen
- Gruppen nur über Farbe unterscheiden (Symbol fehlt)
- Unsicherheit verschweigen

## 11. Checkliste vor dem Export

- [ ] Kernaussage in 5 Sekunden erkennbar, als Satz (Titel oder `fig-cap`)?
- [ ] Achsen mit Einheit, Quelle in `caption`?
- [ ] Zahlenlabels mit `sprintf`, gleiche Nachkommastellen im ganzen Plot?
- [ ] Farben gemäß Rolle (grau Standard, blau Trend, orange/blau 2 Gruppen, Folge ab 3, kein Gelb)?
- [ ] Achsen/Gitter passend zum Diagrammtyp (Tabelle in Abschnitt 3)?
- [ ] Overplotting? Dann `alpha` oder `geom_hex`.
- [ ] Linien direkt beschriftet, keine Legende, Label nicht abgeschnitten?
- [ ] Punktgruppen per Farbe **und** Symbol, Schlüssel im y-Titel?
- [ ] Orange-Text abgedunkelt und fett?
- [ ] Schrift im Zielmedium lesbar (Folie: aus der letzten Reihe)?
- [ ] Vektorformat, wo möglich? `fig-alt` gesetzt?
- [ ] Farben auch in Graustufen unterscheidbar?
- [ ] Code läuft von vorn durch, Seed gesetzt?

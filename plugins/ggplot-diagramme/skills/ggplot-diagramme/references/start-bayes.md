# Projekt Start:Bayes: Diagramm-Automatik in `_common.R`

`_common.R` wird über `.Rprofile` bei jedem R-Start geladen. Es setzt Theme, Farben und Hooks, die beim Bauen **jedes** ggplots greifen (`ggplot_build`). Viele Regeln aus dem Skill musst du dort also nicht von Hand umsetzen. Schreibe Plots schlicht und lass die Automatik arbeiten. Setze nur, was abweicht.

**Grundsatz:** Gestaltungsentscheidungen stehen zentral in `_common.R` (Theme, Defaults, Hooks, Bausteine), nie hart kodiert im einzelnen Diagramm. Im Kapitel keine Hex-Codes oder Farbnamen (`"#0072B2"`, `"grey40"`), kein `theme_minimal()`/`theme_void()`, keine Gitter-/Schriftgrößen-Overrides, sondern Konstanten und Bausteine. Lokal nur begründete Ausnahmen (z. B. `plot.margin` für Labels am Rand).

## Was automatisch passiert

| Regel | Umsetzung |
|---|---|
| Theme | `theme_set(theme_med(plot_medium()))`, Wilke-Gitter, Legende unten, Facettentitel fett und linksbündig, großzügiges `panel.spacing` |
| Gitter nur an der Werteachse | `wilke_gitter()`: Histogramm, Boxplot, Kurve, Balken → nur waagrechte Linien; bei `coord_flip()` oder diskretem y nur senkrechte. Greift nicht, wenn der Plot `panel.grid*` selbst setzt |
| Grau als Standard | `update_geom_defaults`: `point`/`line`/`path` (auch `stat_function`) dunkelgrau, `area`/`col`/`bar`/`violin` mittelgrau; Balken/Histogrammsäulen mit weißem Rand |
| Gruppenfarben | `options(ggplot2.discrete.colour/fill = okabe_linie)`: jedes gemappte `color`/`fill` ohne eigene Skala nutzt Okabe-Ito (Orange, Blau, Grün, …), kein `scale_*_okabeito()` nötig |
| Kontinuierliche Füllung | graue Sequenzskala `hellgrau` → `dunkelgrau` (Hexbin, Raster) |
| Beschriftungskästen | `geom_label`/`annotate("label")`: ohne Rahmen, weiß mit `alpha 0.85` |
| ggpubr | `ggline()`, `gghistogram()` usw. nutzen das Buch-Theme statt `theme_pubr()` |
| Teilbilder | Chunks mit `layout-ncol >= 2` (ohne eigene `fig-width`) werden auf 2/3 Breite gerechnet, damit Schrift wie im Einzelbild wirkt; kein `theme_large_text()`/`size = 18` nötig. Schalter `#| teilbild: false/true` |
| Trendlinie blau | `smooth`: `trendfarbe` `#0072B2`, `linewidth 1.2`, Band `alpha 0.2` |
| Y-Titel oben | `y_label_nach_oben()` setzt den y-Titel als Untertitel über das Panel |
| Range-Frame, Rug, Ticks im Datenbereich | `tufte_streu()` für `geom_point` (≥ 10 Zeilen), `geom_line`/`geom_path` (≥ 10 Zeilen), `geom_hex`; ein Plot nur aus `geom_text`-Markern (z. B. ✓/✗) zählt als Streudiagramm |
| Hexbin grau | `tufte_streu()` setzt `scale_fill_gradient("#E5E5E5" → "#4D4D4D")`, wenn der Plot keine eigene Füllskala hat |
| Overplotting-Alpha | `tufte_alpha()` für `geom_point`/`geom_jitter` ohne gesetztes oder gemapptes `alpha`: 0.6 / 0.35 / 0.15 ab 100 / 300 / 1000 Zeilen |

Automatisch übersprungen: `coord_flip()`, Plots mit vorhandenem `geom_rug()`/`geom_rangeframe()`, Heatmaps (`geom_raster`/`geom_tile`), Liniendiagramme mit Flächen-, Dichte-, Ribbon- oder Polygon-Layer.

Alle Schwellenwerte stehen gebündelt in `_common.R` (`.tufte_streu_min_n`, `.tufte_rug_x_max_n`, `.tufte_rug_max_n`, `.tufte_alpha_stufen`).

## Was du selbst setzen musst

- **Gefüllte Dichten**: `fill = mittelgrau` explizit (`geom_density` bleibt absichtlich Umriss).
- **Hervorhebungen**: über Konstanten (`orange`, `blue`, …), Text in `textfarbe(farbe)`.
- **Bausteine statt Handarbeit** (alle nehmen `...` für Ausnahmen):
  - `referenzlinie(xintercept = / yintercept = / intercept =, slope =)`: dünn, gestrichelt, mittelgrau; `referenz_text(x, y, label)` für den Wert daneben.
  - `ohne_gitter()`, `gitter_nur("y"/"x")`, `ohne_y_achse()` (Dichten ohne ablesbare Höhe), `tufte_rahmen(data, aes(x, y))` (Range-Frame für Kurven/Flächen), `tufte_rug()`, `achsentext_gross()`.
  - `theme_leer()` statt `theme_void()` (Schemazeichnungen, DAG-artige Grafiken; gleiche Schriftgröße wie `theme_med`).
  - `scale_colour_gruppen(c(2, 1))` / `scale_fill_gruppen()` für abweichende Reihenfolge der Okabe-Ito-Farben; `scale_fill_intervall()` für `plot(hdi())`, `plot(eti())`, `plot(rope())`.
  - Linienstärke für Trend-/Modellgeraden: `trend_linienbreite`.
- **Bei `geom_smooth` kein `color = dunkelgrau`**: Das würde die blaue Trendlinie überschreiben. Gruppierte Smooths mappen `fill` zusammen mit `color`.
- **Berechnete Kurven per `geom_line`** (Dichte, Posterior, `dnorm(x)`): `+ tufte_aus()`, sonst bekommen sie Range-Frame und Rug.
- **Farbiger Schlüssel im y-Titel** (Skill-Abschnitt 5, "Gruppierte Punktwolke"): `gruppen_schluessel(namen, farben, formen)` aus `_common.R` liefert den HTML-Schlüssel (Symbol + Name, fett, Linienfarben automatisch auf `okabe_text` abgebildet). Einfach in den y-Titel schreiben: `labs(y = paste0("IQ des Kindes; Mutter ", gruppen_schluessel(c("ohne", "mit"), c(blue, orange), c(16, 17)), " Schulabschluss"))`. `y_label_nach_oben()` erkennt HTML im Titel und rendert ihn per `ggtext::element_markdown`. Textfarbe für Labels an den Linien: `textfarbe(linienfarbe)`. Beispiele: `fig-m103`–`fig-m105` (`1000-metrische-AV.qmd`), `fig-regr-rules`, `fig-eignung-strat`, `R-Code/controlling-confounder.R`.
- **Balkendiagramme** nach Skill-Abschnitt 6: `geom_balken(position = "fill")` (weiße Trennlinie, Breite 0.85), `theme_balken()` (keine y-Beschriftung, kein Gitter, keine Legende), Textfarbe per `balken_textfarbe(fuellung)`. Beispiel: `R-Code/kausalstudie1.R`, `R-Code/titanic_plots.R`.

## Schalter

| Schalter | Wirkung |
|---|---|
| `+ tufte_aus()` | Range-Frame/Rug für diesen Plot aus |
| `options(tufte_streu = FALSE)` | Range-Frame/Rug komplett aus |
| `options(tufte_linie = FALSE)` | nur für Liniendiagramme aus |
| `options(tufte_alpha = FALSE)` | Overplotting-Alpha aus |
| `options(wilke_gitter = FALSE)` | Gitter wieder an beiden Achsen |
| `#| teilbild: false` | Teilbild-Verkleinerung für diesen Chunk aus |
| `options(y_label_oben = FALSE)` | y-Titel wieder neben der Achse |
| `options(plot_medium = "folien")` | Folien-Preset (Setup-Chunk der Decks) |
| `geom_point(alpha = …)` | explizites `alpha` gewinnt immer |

## Konstanten

- Grautöne: `dunkelgrau`, `mittelgrau`, `gitterfarbe`, `hellgrau`, `fast_schwarz` (Text auf Farbe); Trend: `trendfarbe`, `trend_linienbreite`.
- Okabe-Ito: `okabe_linie`, `okabe_text`, Kurznamen `orange`, `blue`, `green`, `himmelblau`, `zinnober`, `rotviolett`, `orange_text`.
- Bedeutungsfarben für Regressions-Abbildungen (alle aus `okabe_linie`): `ycol`, `beta1col`, `errorcol`, `modelcol`, `beta0col`, `xcol`.
- Hilfsfunktion `add_farben(d, gruppe)` für direkt beschriftete Linien; `gruppen_schluessel()`, `textfarbe()`, `gruppen_formen` (16, 17, 15, 18) für Punktgruppen.
- Kein `yellow` mehr: Gelb wird nicht verwendet.

## Größen und Schrift (Abweichung vom Skill-Standard)

Das Buch nutzt eingespielte knitr-Defaults statt der Skill-Tabelle. Diese gelten:

- `fig.width = 6`, `fig.asp = 0.618` (goldener Schnitt), `out.width = "70%"`, `fig.dpi = 300`, `fig.retina = 2`.
- HTML als PNG. Ein globales `dev =` darf **nicht** in `_common.R` stehen, sonst landen PDFs per `<embed>` im HTML.
- PDF über `_quarto.yml` (`fig-format: pdf`, `out-width: 75%`).
- `theme_med()` nutzt `base_size` 13 (HTML), 10.5 (PDF) bzw. 19 (Folien, auch `theme_large_text()`).
- PDF-Schriften: `showtext` registriert Lato und Roboto, sofern sie installiert sind.

## Cache

Eine Änderung an `_common.R`, `funs/*.R`, `R-Code/*.R` oder `children/*.R` zeichnet beim nächsten `Rscript render.R` alle Abbildungen neu (Hash in `cache.extra`). Modellschätzungen bleiben im Cache.

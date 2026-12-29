# Projekt Statistik1: Diagramm-Automatik in `_common.R`

Das Buch *Statistik1 – Einführung in die Prognose-Modellierung* nutzt **dieselbe Automatik wie Start:Bayes** (`references/start-bayes.md`): Hooks auf `ggplot_build` (`y_label_nach_oben()`, `wilke_gitter()`, `tufte_streu()`, `tufte_alpha()`), Standard-Skalen, Geom-Defaults, ggpubr-Anpassung, Bausteine (`referenzlinie()`, `ohne_gitter()`, `theme_leer()`, `theme_balken()`, `gruppen_schluessel()` …), Teilbild-Automatik und Cache-Schutz. Lies zuerst `start-bayes.md`; hier stehen nur die Abweichungen.

## Abweichungen von Start:Bayes

- **Konstantennamen:** Beide Schreibweisen gibt es. Original in Statistik1: `grau_dunkel`, `grau_mittel`, `grau_hell` (Gitter), `trendcol`, `formen`. Aliase wie in Start:Bayes: `dunkelgrau`, `mittelgrau`, `gitterfarbe`, `hellgrau`, `trendfarbe`, `trend_linienbreite`, `gruppen_formen`.
- **Bedeutungsfarben** (bewusst anders als Start:Bayes): `ycol` Orange, `modelcol` Blau, `errorcol` Grün, `beta0col` Orange, `beta1col` Blau, `xcol` Rotviolett. Nicht an Start:Bayes angleichen.
- **`theme_med(medium, grid, base_size)`**: Default `grid = "h"`, `base_size` 11 (HTML), 10.5 (PDF), 19 (Folien). Global gilt `theme_med(grid = "both")`, `wilke_gitter()` nimmt die Kategorienachse weg.
- **Handgestaltete Streudiagramme** (älterer Stil): `+ rangeframe() + theme_streu()`, `rug_grau()`, `labs(y = NULL, subtitle = "…")`, `alpha = alpha_n(n)`. Die Automatik überspringt solche Plots. Neuer Code braucht das nicht mehr.
- **Gruppenschlüssel im Untertitel**: Viele Plots setzen `labs(y = NULL, subtitle = paste0("Titel; ", gruppen_schluessel(...)))` und brauchen dann `theme(plot.subtitle = ggtext::element_markdown())`. Im y-Titel (`labs(y = …)`) rendert der Hook das HTML selbst.
- **Teilbilder**: Bei `layout-ncol >= 2` automatisch; bei `layout: [[45, -10, 45]]` oder Spalten `#| teilbild: true` setzen.
- **CSS**: Layoutregeln (Teilbild-Abstand, Mermaid-Breite, Videos) in `specifics/layout.css`. `specifics/styles.css` (Farbklassen) ist in `_quarto.yml` deaktiviert.
- **Render**: `Rscript render-book.R` (verwirft `_freeze/`, wenn sich `_common.R`, `funs/*.R` oder `children/*.R` geändert haben); ein Kapitel: `quarto render NNN-name.qmd --to html`.
- Kein `R-Code/`-Ordner: Der Cache-Hash umfasst `_common.R`, `funs/*.R`, `children/*.R`.

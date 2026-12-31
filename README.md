# Claude-Skills für Quarto, Folien und ggplot2

Deutschsprachige Skills für [Claude Code](https://claude.com/claude-code), entstanden bei der Arbeit an Lehrbüchern und Vorlesungsfolien.

| Skill | Zweck |
|---|---|
| [`folien-design`](plugins/folien-design/skills/folien-design/SKILL.md) | Gestaltungsregeln, Theme und Folientypen für Quarto/RevealJS-Folien |
| [`ggplot-diagramme`](plugins/ggplot-diagramme/skills/ggplot-diagramme/SKILL.md) | Regeln und Code für klare, reproduzierbare ggplot2-Diagramme in HTML, PDF und Folien |
| [`quarto-slides`](plugins/quarto-slides/skills/quarto-slides/SKILL.md) | RevealJS-Foliendecks aus Kapiteln eines Quarto-Buchs erstellen, aktualisieren und auf Überlauf prüfen |
| [`rexams-klausur-erstellen`](plugins/rexams-klausur-erstellen/skills/rexams-klausur-erstellen/SKILL.md) | Klausuren mit R/exams aus einer Aufgabensammlung zusammenstellen, prüfen, in vier Varianten samt offenen Fragen rendern, Auswertung proben, Bericht schreiben und als Original einfrieren |
| [`textlayout-ueberarbeitung`](plugins/textlayout-ueberarbeitung/skills/textlayout-ueberarbeitung/SKILL.md) | Mikrotypografie und Layout in deutschsprachigen Quarto-Büchern für HTML, PDF und Typst |

## Installation

In Claude Code den Marketplace hinzufügen:

```text
/plugin marketplace add sebastiansauer/claude-skills
```

Danach die gewünschten Skills installieren:

```text
/plugin install folien-design@sebastiansauer-skills
/plugin install ggplot-diagramme@sebastiansauer-skills
/plugin install quarto-slides@sebastiansauer-skills
/plugin install rexams-klausur-erstellen@sebastiansauer-skills
/plugin install textlayout-ueberarbeitung@sebastiansauer-skills
```

`quarto-slides` und `folien-design` verweisen aufeinander und werden am besten zusammen installiert.

Ohne Plugin-System: den Ordner `plugins/<name>/skills/<name>` nach `~/.claude/skills/` kopieren.

## Voraussetzungen

Je nach Skill und Funktion:

- [Quarto](https://quarto.org), R mit `ggplot2`
- Python 3; für die Überlaufprüfung zusätzlich `google-chrome` sowie die Pakete `requests` und `websocket-client`
- Node.js (`npx`) zum Vorrendern von Mermaid-Diagrammen
- R-Pakete `exams`, `yaml`, `qpdf`, `png` und `magick` sowie `pdflatex` und `pdftoppm` (Poppler) für Klausuren; `rexams-klausur-erstellen` setzt den Aufbau der [Aufgabensammlung](https://github.com/sebastiansauer/aufgabensammlung) voraus
- `lualatex` für die Emoji-Prüfung

## Hinweis zu Projektbezügen

Einige Regeln und Beispiele stammen aus den Buchprojekten *Start:Bayes* und *Statistik1*. Dateinamen und Farbkonstanten daraus sind als Beispiele zu verstehen. In `textlayout-ueberarbeitung/add_link_footnotes.py` stehen in `EXCLUDE_DOMAINS` die Domains, die keine Fußnote bekommen; bitte an das eigene Projekt anpassen.

## Lizenz

MIT, siehe [LICENSE](LICENSE). Ausgenommen sind die Schriften in `plugins/folien-design/skills/folien-design/assets/fonts/`: Sie stehen unter der SIL Open Font License 1.1, siehe `OFL.txt` dort.

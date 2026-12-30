#!/usr/bin/env bash
# Friert eine fertige Klausur als schreibgeschütztes Original ein und prüft es.
#
#   einfrieren.sh <render-ordner> <klausurliste.txt> <aufgabensammlung> <ziel-ordner>
#   (geheime Aufgaben: aus $KLAUSUR_PRIVAT, sonst aus [<Nr>_]rexams-exams neben der Aufgabensammlung)
#   einfrieren.sh --pruefen <original-ordner>
#
# Warum: klausur_pdf.R leert den Ausgabeordner bei jedem Lauf. Wer nach dem
# Druck neu rendert, hat sonst eine andere .rds als die gedruckte Klausur und
# wertet falsch aus. Das Original enthält PDFs, .rds, Protokoll, Liste und die
# Aufgabendateien samt Prüfsummen. Ein vorhandenes Original wird nie überschrieben.
set -euo pipefail

if [[ "${1:-}" == "--pruefen" && $# -eq 2 ]]; then
  cd "$2"
  sha256sum --quiet --check SHA256SUMS && echo "Original unverändert: $PWD"
  exit
fi
if [[ $# -ne 4 ]]; then
  sed -n '4,6p' "$0" >&2
  exit 2
fi

render=$(realpath "$1"); liste=$(realpath "$2"); repo=$(realpath "$3"); ziel=$4
privat=${KLAUSUR_PRIVAT:-}
if [[ -z "$privat" ]]; then
  gefunden=$(find "$(dirname "$repo")" -mindepth 1 -maxdepth 1 -xtype d -regextype posix-extended -regex '.*/([0-9]+_)?rexams-exams')
  [[ $(grep -c . <<< "$gefunden") -le 1 ]] || { echo "Mehrere private Ordner, bitte KLAUSUR_PRIVAT setzen:" "$gefunden" >&2; exit 1; }
  privat=${gefunden:-/nicht-vorhanden}
fi
name=$(basename "$liste" .txt)
compgen -G "$render/*.rds" >/dev/null || { echo "Keine .rds in $render" >&2; exit 1; }
compgen -G "$render/*.pdf" >/dev/null || { echo "Keine PDFs in $render" >&2; exit 1; }
[[ ! -e "$ziel" ]] || { echo "Gibt es schon, nichts geändert: $ziel" >&2; exit 1; }

# Erst alle Aufgaben suchen, dann schreiben: kein halbes Original
# Offene Fragen stehen in einer zweiten Liste daneben, falls es welche gibt
listen=("$liste")
offen="${liste%.txt}-offen.txt"
if [[ -f "$offen" ]]; then
  listen+=("$offen")
  [[ -f "$render/$name-offen.pdf" ]] || { echo "Blatt mit den offenen Fragen fehlt: $render/$name-offen.pdf (offene_fragen.R)" >&2; exit 1; }
fi
aufgaben=$(sed 's/#.*$//' "${listen[@]}" | tr -d '\r' | awk 'NF {print $1}')
while read -r pfad; do
  [[ -f "$repo/$pfad" || -f "$privat/$pfad" ]] || { echo "Aufgabe fehlt: $pfad" >&2; exit 1; }
done <<< "$aufgaben"

mkdir -p "$ziel/aufgaben"
cp -r "$render"/. "$ziel"/
cp "${listen[@]}" "$ziel"/
# Ganze Aufgabenordner kopieren (Bilder, Daten), ohne Render-Reste
while read -r pfad; do
  ordner=$(dirname "$pfad")
  mkdir -p "$ziel/aufgaben/$(dirname "$ordner")"
  quelle=$repo
  [[ -f "$repo/$pfad" ]] || quelle=$privat
  cp -r "$quelle/$ordner" "$ziel/aufgaben/$ordner"
done <<< "$aufgaben"
find "$ziel/aufgaben" -depth -type d \( -name '*_cache' -o -name '*_files' \) -exec rm -r {} +
(cd "$ziel" && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
chmod -R a-w "$ziel"
echo "Eingefroren: $(realpath "$ziel") ($(find "$ziel" -type f | wc -l) Dateien)"

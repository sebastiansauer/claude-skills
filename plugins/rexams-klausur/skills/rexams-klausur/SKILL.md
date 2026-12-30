---
name: rexams-klausur
description: Stellt Klausuren, Probeklausuren und Übungsklausuren mit R/exams (rExams, exams2nops, NOPS) aus einer Aufgabensammlung zusammen – Aufgaben nach Kapitel und Schwierigkeit auswählen, Klausurliste schreiben, prüfen, als Papierklausur mit Scanbogen, HTML, Quiz oder Moodle-XML rendern und das gedruckte Original einfrieren. Benutze diesen Skill immer, wenn der Nutzer eine Klausur, Prüfung oder Probeklausur erstellen, zusammenstellen, ändern, prüfen, neu rendern oder drucken will ("Klausur für WiSe erstellen", "Probeklausur zu Kapitel 3–6", "tausche Aufgabe 7 aus", "Nachklausur", "individuelle Klausuren pro Prüfling", "Varianten gegen Abschreiben", "Handschlüssel", "Sitzmuster", "Generalprobe der Auswertung"), auch wenn er R/exams nicht nennt. Nicht für die Auswertung von Scans und Noten und nicht für eine einzelne neue Aufgabe ohne Klausur (dafür schoice-aus-text).
---

# Klausur mit R/exams erstellen

Die Aufgabensammlung enthält schon Skripte zum Rendern (`klausuren/klausur_*.R`). Dieser Skill
liefert, was davor und danach fehlt: Auswahl, inhaltliche Prüfung, Einfrieren des Originals.
Schreibe deshalb keine eigenen Render-Skripte, sondern benutze die vorhandenen.

`REPO` ist die Aufgabensammlung, normalerweise `~/Dokumente/Github/06_aufgabensammlung`
(erkennbar an `klausuren/klausur_aufgaben.R`; sonst nachfragen). `SKILL` ist der Ordner dieser
Datei. Lies zuerst `REPO/CLAUDE.md`: Dort stehen Aufgabenformat und Skriptoptionen, und sie gilt
bei Widersprüchen.

`PRIVAT` ist das **private** Repo für echte Klausuren, normalerweise `rexams-exams` neben `REPO`,
auch mit Nummer davor wie `24_rexams-exams`
(anderer Ort: Umgebungsvariable `KLAUSUR_PRIVAT`). `REPO` ist öffentlich, deshalb gilt:

| Was | Wo |
|---|---|
| echte Klausur: Liste, PDFs, `.rds`, Beiblätter, Original | `PRIVAT/<JJ-WS\|JJ-SS>/<Kurs>/` |
| neue Aufgaben, solange sie geheim sind | `PRIVAT/posts/<slug>/`, Zeile in `PRIVAT/aufgaben_tabelle.tsv` |
| Probe- und Übungsklausuren, veröffentlichte Aufgaben, Skripte | `REPO` |
| Scans, Matrikelnummern, Noten | in keinem der beiden Repos |

`KLAUSUR` ist unten der Ordner der jeweiligen Liste: `PRIVAT/<Semester>/<Kurs>` oder, bei
Probeklausuren, `REPO/klausuren`. Alle Skripte finden Listen per Name an beiden Orten und schreiben ihre
Ausgabe immer neben die Liste. Fehlt `PRIVAT`, frage nach, statt eine echte Klausur in `REPO` anzulegen.

## 1. Eckdaten klären

Frage gesammelt nur nach dem, was weder aus der Bitte noch aus früheren Klausurlisten hervorgeht:

- **Stoff:** Buch und Kapitel, was ausdrücklich nicht dazugehört
- **Umfang:** Zahl der Aufgaben (NOPS: höchstens 45), Bearbeitungszeit, Hilfsmittel
- **Termin:** Klausurdatum, Titel, besetzte Reihen und Plätze je Reihe. Die Matrikelnummer hat **8
  Stellen** (`--reglength=8`, Standard aller Skripte); nicht nachfragen, nur auf Ansage ändern. Sie muss
  zur Studierendenliste passen, sonst wird bei der Auswertung niemand zugeordnet
- **Ausgabe:** Papier (Standard), Moodle, Quiz

Das Datum nie raten oder auf „heute“ stehen lassen. Es bildet zusammen mit der laufenden Nummer
die Klausur-ID auf dem Scanbogen; zwei Klausuren mit gleichem Datum haben dieselben IDs und
werden bei der Auswertung verwechselt. Das ist hier schon einmal passiert.

**Standard sind vier feste Varianten:** gleiche Aufgaben in gleicher Reihenfolge, gemischte
Antwortoptionen, bei Rechenaufgaben möglichst andere Zahlen. Vier reichen, damit im Sitzmuster kein
Nachbar dieselbe Variante hat, und vier Schlüssel lassen sich zur Not von Hand korrigieren. Mehr
Varianten bringen kaum Schutz, aber mehr Fehlerquellen. Individuelle Ziehung (Abschnitt 6) nur, wenn
der Nutzer sie ausdrücklich verlangt: Sie macht Druck, Prüfung und Auswertung deutlich aufwendiger,
und eine Korrektur von Hand ist kaum möglich.

## 2. Kandidaten suchen

```bash
Rscript SKILL/scripts/kandidaten.R --repo=REPO --buch=<Pfad zum Buch> --kapitel='0350|0400|0500' --nicht-in=.
```

Ohne `--buch` gilt die Kapitelspalte `Statistik1`. Jedes Kapitel einzeln nennen, das Muster kennt
kein „von bis“. `--nicht-in=.` schließt alles aus, was schon in einer Klausurliste oder
Prüfungskategorie (z. B. `exam-22`) steht. Weitere Filter stehen im Dateikopf. Triviale, als buggy
markierte und nicht mit Papier lösbare Aufgaben fehlen schon.

Suche immer auch mit `--ohne-kapitel --thema=<Stichwort>`: Rund die Hälfte der Aufgaben ist keinem
Kapitel zugeordnet. Das lohnt sich doppelt, denn Aufgaben mit `im_buch = ja` stehen samt Lösung als
Quiz im Buch und sind den Studierenden bekannt. Sage dem Nutzer, wie viele davon in der Auswahl
sind; ob das gewollt ist, entscheidet er.

Lies jede Aufgabe, die in die engere Wahl kommt, samt Lösung. Tabelle und Name reichen nicht.
Achte auf:

- **Richtigkeit:** Löse sie selbst. Genau eine Option ist richtig, die anderen sind wirklich falsch.
- **Stoffbezug:** Das Konzept kommt im Buchkapitel vor, mit derselben Notation.
- **Unabhängigkeit:** Keine Aufgabe verrät die Antwort einer anderen; keine zwei prüfen dasselbe.
- **Papiertauglichkeit:** keine Links, keine Verweise wie „Hinweise des Datenwerks“ oder „siehe oben“,
  kein Code, dessen Ausgabe man nur am Rechner sieht. (Den Standardpunkt „Hinweise des Datenwerks“ lässt
  das PDF-Skript selbst weg; Aufgaben deswegen nicht ändern.)

Mischung, sofern der Nutzer nichts anderes sagt: Aufgaben proportional zum Gewicht der Kapitel,
etwa 15–20 % schwer, Rest normal, keine trivialen; Verstehen, Anwenden, Rechnen und Beurteilen
gemischt, einige leichtere Begriffsfragen als Durchfallschutz. Nicht die letzte Klausur kopieren.
Aufgaben aus Probe- und Übungsklausuren kennen die Studierenden schon: nur auf Wunsch aufnehmen.
Bei kleinen Klausuren heißt der Anteil „mindestens eine schwere Aufgabe“. Gibt es keine passende,
ist das eine Lücke (Abschnitt 3), kein Grund, eine schon verwendete zu nehmen.

## 3. Lücken schließen

Gibt es für ein Kapitel zu wenig passende Aufgaben, melde das: Kapitel, was fehlt, je Lücke ein
Vorschlag in einem Satz (Konzept, Fragetyp). **Schreibe erst nach dem OK des Nutzers.** Neue
Aufgaben entstehen nach den Regeln von `schoice-aus-text`
(`~/.claude/commands/schoice-aus-text.md`), aber mit Ort und Format aus `REPO/CLAUDE.md`:
`posts/<slug>/<slug>.rmd`, YAML-Header mit Kategorien, Dezimalpunkt, Zeile `Aufgabenname`.
Aufgaben für eine echte Klausur kommen nach `PRIVAT/posts/`, mit einer Zeile in
`PRIVAT/aufgaben_tabelle.tsv` (gleiche Spalten wie in `REPO`, `blog = nein`, Grund: Klausur).
In der Liste steht trotzdem nur `posts/<slug>/<slug>.rmd`, dann bleibt sie nach dem Umzug gültig.

Zeige dem Nutzer jede neue Aufgabe vollständig. Fachliche Richtigkeit bestätigt er, nicht du.

### Zahlensätze gegen Zuflüstern

Gemischte Antworten helfen nicht, wenn jemand „bei 7 ist es 0,42“ flüstert. Dagegen helfen
Rechenaufgaben mit vier festen Zahlensätzen; `klausur_pdf.R` gibt Variante 1 dann Satz 1 usw. und
bricht ab, wenn das nicht klappt. Muster:
`posts/m1-koeffizienten-varianten-schoice/` (in `PRIVAT` oder `REPO`), Regeln in `klausuren/klausur_aufgaben.R`. Solche
Aufgaben (Name endet meist auf `-varianten-schoice`) bei der Auswahl bevorzugen, aber nie zusammen mit
der gleichnamigen Fassung ohne Varianten. Fehlen sie, schlage eine Umstellung vor und schreibe nach
dem OK eine **neue** Datei, damit frühere Klausuren reproduzierbar bleiben. Dabei gilt:

- feste, geprüfte Sätze statt freier Zufallszahlen; gleicher Rechenweg, gleich schwere Zahlen
- `satz <- sample(<Anzahl>, 1)` ist die erste Zufallsziehung der Aufgabe
- die richtige Antwort eines Satzes ist in keinem anderen Satz eine Option
- Optionen zeigen nur Ergebnisse, keinen Rechenweg, und verraten die richtige nicht durch ihre Form
- alle Sätze unabhängig vom Aufgabencode nachrechnen

Verständnisfragen nicht umformulieren, um Varianten zu gewinnen: Ob zwei Formulierungen gleich schwer
sind, lässt sich vorher nicht prüfen.

## 4. Klausurliste schreiben und prüfen

Lege `KLAUSUR/<name>.txt` an, z. B. `PRIVAT/27-SS/Start-Bayes/klausur-start-bayes-2027-ss.txt`. Format: siehe
`REPO/klausuren/vorlage.txt`. Vorhandene Listen nicht überschreiben. Aufbau:

```text
# Klausur Start:Bayes!, Sommersemester 2027
#
# Stoff, Zahl der Aufgaben, Hilfsmittel, Schwierigkeitsmischung, was bewusst fehlt.

# 0200-zielarten
posts/ziele-statistik/ziele-statistik.rmd  # [V] Verständnis
# Reserve: posts/effekt-definition/effekt-definition.rmd
```

Bei mehreren Klausuren im Semester gehört der Termin in den Namen (`…-2027-07-12`).

Der Kopf ist durch eine Leerzeile vom ersten Abschnitt getrennt, jeder Abschnitt beginnt nach einer
Leerzeile. Eine Reserve je Kapitel macht späteres Austauschen billig.

```bash
Rscript SKILL/scripts/liste_pruefen.R <name> --repo=REPO --nicht-in=.
Rscript REPO/klausuren/klausur_html.R <name>
```

`--nicht-in=.` macht schon verwendete Aufgaben zum Fehler; weglassen, wenn sie erlaubt sind.
Behebe alle FEHLER. Gehe jeden HINWEIS durch und nenne dem Nutzer die, die bleiben. Dann lege ihm
die Auswahl als Tabelle vor (Nr., Kapitel, Aufgabe, was sie prüft, Schwierigkeit) mit dem Link zur
HTML-Durchsicht und **warte auf sein OK**, bevor du die Papierfassung erzeugst.

Wird später eine Aufgabe getauscht, laufen Prüfung, HTML und PDF erneut, und der Nutzer gibt die
getauschte Aufgabe frei.

## 5. Rendern und ansehen

```bash
Rscript REPO/klausuren/klausur_pdf.R <name> --n=4 --seed=<Zahl> --datum=JJJJ-MM-TT --titel="..." --reglength=8
Rscript REPO/klausuren/klausur_moodle.R <name> --n=10 --seed=<Zahl>
Rscript REPO/klausuren/klausur_forms.R <name>
```

`klausur_pdf.R` **leert seinen Ausgabeordner**. Existiert `KLAUSUR/pdf/<name>/` schon, frage, ob
diese Fassung bereits gedruckt oder verteilt wurde, und friere sie im Zweifel zuerst ein.

Sieh dir danach die PDFs wirklich an (`pdftoppm -r 70 -png`, dann die Bilder lesen):

- Deckblatt: Titel, Datum, 8 Stellen der Matrikelnummer. Bearbeitungszeit und Hilfsmittel druckt
  `klausur_pdf.R` nicht: dem Nutzer sagen, dass er sie ansagen oder auf ein Beiblatt setzen muss
- Abbildungen und Tabellen stehen bei ihrer Aufgabe, nichts läuft über den Rand
- keine Aufgabe ist ungünstig über Seiten zerrissen
- gerade Anführungszeichen in Code (`"NA"`, nicht `NNA"`) und Bilder: Darum kümmern sich
  `klausur_latex_kopf` und `klausur_bilder_sichern()` in `klausuren/klausur_aufgaben.R`. Stimmt
  trotzdem etwas nicht, dort ansetzen und nicht in der einzelnen Aufgabe
- Kopfzeile jeder Seite: Titel und Klausur-ID
- Umfang: Seiten je Variante. Ohne `--leerseiten=<Zahl>` hängt `exams2nops` halb so viele leere Seiten
  an, wie es Aufgaben gibt, oft mehr als nötig. Zwei bis drei reichen meist; so wählen, dass die Seitenzahl
  gerade ist, und dem Nutzer nennen. Ungerade Seitenzahl heißt beim Duplexdruck mehrerer Klausuren in
  einem Auftrag: Leerseite einfügen.

Sieh je Variante mindestens zwei Aufgaben mit Zahlensätzen oder Mischung durch und vergleiche sie mit
dem Protokoll.

### Freitextaufgaben (Kurzantwort)

Bis zu drei Aufgaben mit `extype: string` sind möglich, am Ende der Liste, mit `expoints` und kurzer
Musterantwort in `exsolution`. Muster: `posts/krebstest-varianten-freitext/` in `PRIVAT`. Nur Fragen
nehmen, deren Antwort eine Zahl, eine Formel oder ein kurzer Satz ist.

- Sie stehen auf einem eigenen Antwortblatt (Seite 3), das nur die Klausur-ID trägt. Deshalb braucht jedes Exemplar
  eine eigene ID: `klausur_pdf.R … --je-variante=<Exemplare>`. Ohne die Option bricht das Skript ab.
  **Vorher die Zahl der Prüflinge erfragen**, Reserve einrechnen.
- Ausgabe ist je Variante eine Druckdatei `<name>-variante<v>.pdf` mit allen Exemplaren. Sie werden
  gedruckt, **nicht kopiert**. Eine andere Zahl ändert die Klausur-IDs: Probebögen neu erzeugen.
- Die Lehrperson korrigiert von Hand und kreuzt je Aufgabe 0, 25, 50, 75 oder 100 % an. Ausgewertet wird mit
  `nops_scan(…, string = TRUE)` für diese Blätter und `string_scans =` in `nops_eval()`.
- `generalprobe.R` prüft beide Blätter; beim echten Scan dürfen sie gemischt im Stapel liegen.

### Beiblätter und Generalprobe

```bash
Rscript SKILL/scripts/beiblaetter.R KLAUSUR/pdf/<name> --reihen=<besetzt> --plaetze=<besetzt je Reihe>
Rscript SKILL/scripts/generalprobe.R KLAUSUR/pdf/<name> --ziel=<neuer Ordner>
```

`beiblaetter.R` schreibt `<name>-handschluessel.pdf` (Lösungsbuchstaben je Klausur-ID, vertraulich)
und `<name>-austeilen.pdf` (Sitzmuster und Kopienzahl für die Aufsicht, ohne Lösungen). Es nennt auch
Aufgaben, die in allen Varianten denselben Buchstaben haben: meist `exshuffle: FALSE`. Melde sie; das
Mischen nur einschalten, wenn die Optionen keine feste Reihenfolge brauchen.

`generalprobe.R` füllt Bögen aller Varianten künstlich aus, wertet sie aus und vergleicht mit den
bekannten Punkten (etwa eine halbe Minute). **Ohne „BESTANDEN“ wird nicht gedruckt.** Beide Skripte laufen vor
dem Einfrieren und nach jedem Neurendern erneut, denn `klausur_pdf.R` leert den Ordner.

Die Probe simuliert den Scanner nur. Bitte den Nutzer deshalb, vor der ersten Klausur mit einem
Scanner `probeboegen.pdf` aus dem Zielordner in Originalgröße (100 %) zu drucken und einzuscannen. Dann:
`generalprobe.R … --ziel=<derselbe Ordner> --scans=<scan.pdf>`.

Bricht LaTeX mit „Unicode character … not set up“ ab, gehört das Zeichen in
`klausuren/klausur-unicode.sty`.

## 6. Individuelle Klausuren (nur auf Wunsch)

Die Liste ist dann der Pool, ihre Abschnitte sind die Themen. Jeder Prüfling bekommt gleich viele
Aufgaben je Abschnitt:

```bash
Rscript SKILL/scripts/klausur_individuell.R <poolliste> --repo=REPO --n=<Prüflinge> --aufgaben=25 --datum=JJJJ-MM-TT --seed=<Zahl> --titel="..."
```

Vorher `liste_pruefen.R` laufen lassen. Der Pool sollte je Abschnitt mindestens doppelt so viele
Aufgaben haben, wie gezogen werden, und innerhalb eines Abschnitts ähnlich schwere: Sonst sind die
Klausuren kaum verschieden oder nicht vergleichbar. Zum Drucken ist `druck/…-alle.pdf` da
(Leerseiten für Duplex sind eingefügt). Das Skript überschreibt nichts; für einen neuen Lauf muss
der Nutzer den alten Ordner freigeben.

## 7. Original einfrieren

Sobald der Nutzer die Fassung freigibt, und **vor** dem Druck:

```bash
SKILL/scripts/einfrieren.sh KLAUSUR/pdf/<name> KLAUSUR/<name>.txt REPO KLAUSUR/<name>_<Datum>_ORIGINAL
SKILL/scripts/einfrieren.sh --pruefen KLAUSUR/<name>_<Datum>_ORIGINAL
```

Der Name muss auf `_ORIGINAL` enden, sonst zählen die Skripte die Kopie als zweite Klausurliste.
Schlage dem Nutzer vor, das Original in `PRIVAT` zu committen und zu pushen. Das Original ist
schreibgeschützt und enthält PDFs, Lösungen, `.rds`, Protokoll, Beiblätter, Ergebnis der
Generalprobe, Liste und Aufgabendateien. Gedruckt
und ausgewertet wird **nur** daraus: Nach dem Neurendern passt die `.rds` nicht mehr sicher zum
Papier. R/exams merkt das nicht, weil die Klausur-IDs gleich bleiben; es vergibt still falsche Punkte. Muss danach etwas geändert werden, entsteht ein neues Original mit neuem Namen.

## Vertraulichkeit

Die Aufgabensammlung ist ein öffentliches GitHub-Repo, der Blog zeigt Aufgaben mit Lösung.

- Echte Klausurlisten und neue Klausuraufgaben nie in `REPO` ablegen, auch nicht in einem lokalen
  Commit: Der nächste Push würde sie veröffentlichen. Prüfe vor dem ersten Push von `PRIVAT` mit
  `gh repo view --json visibility`, dass es privat ist.
- Nach der Klausur, auf Wunsch des Nutzers: Aufgabenordner von `PRIVAT/posts/` nach `REPO/posts/`
  verschieben, Tabellenzeile mitnehmen, `schwierigkeit_einstufung.tsv` ergänzen.
- Studierendendaten (Scans, Matrikelnummern, Noten) gehören in kein GitHub-Repo, auch nicht in ein
  privates.
- Klausurinhalte nicht als Artefakt veröffentlichen oder an andere Dienste schicken.

## Abschluss

Nenne: Zahl der Aufgaben und Mischung, Varianten, Seed, Datum, Seiten, Ergebnis der Generalprobe, Speicherort des Originals,
offene Hinweise und was du nicht prüfen konntest. Für den Druck: die Dateien aus dem Original;
Studierende sollen mit schwarzem Kugelschreiber kräftig ankreuzen, das scannt am zuverlässigsten.

Gib dem Nutzer für die Auswertung zwei Kontrollen mit: je Variante zwei Bögen mit dem Handschlüssel
nachrechnen und die mittlere Punktzahl je Variante vergleichen. Liegt eine Variante weit unter den
anderen, ist wahrscheinlich der Schlüssel falsch und nicht die Gruppe schwächer.

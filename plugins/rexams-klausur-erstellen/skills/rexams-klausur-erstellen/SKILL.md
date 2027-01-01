---
name: rexams-klausur-erstellen
description: Stellt Klausuren, Probeklausuren und Übungsklausuren mit R/exams (rExams, exams2nops, NOPS) aus einer Aufgabensammlung zusammen – Aufgaben nach Kapitel und Schwierigkeit auswählen, Klausurliste schreiben, prüfen, als Papierklausur mit Scanbogen und offenen Kurzfragen, HTML, Quiz oder Moodle-XML rendern, einen Bericht schreiben und das gedruckte Original einfrieren. Benutze diesen Skill immer, wenn der Nutzer eine Klausur, Prüfung oder Probeklausur erstellen, zusammenstellen, ändern, prüfen, neu rendern oder drucken will ("Klausur für WiSe erstellen", "Probeklausur zu Kapitel 3–6", "tausche Aufgabe 7 aus", "Nachklausur", "individuelle Klausuren pro Prüfling", "Varianten gegen Abschreiben", "Handschlüssel", "Sitzmuster", "Generalprobe der Auswertung"), auch wenn er R/exams nicht nennt. Nicht für die Auswertung von Scans und Noten und nicht für eine einzelne neue Aufgabe ohne Klausur (dafür schoice-aus-text).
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

## 1. Defaults zeigen und Eckdaten klären

Beginne jede neue Klausur damit, dem Nutzer diese Tabelle zu zeigen, mit den Werten aus seiner Bitte
schon eingesetzt. Frage dann gesammelt: **Welcher Titel? Welcher Stoff? Was soll sonst anders sein?** Warte auf die Antwort,
bevor du Aufgaben suchst. Bei Änderungen an einer bestehenden Klausur entfällt das.

| Merkmal | Default |
|---|---|
| Titel | Name und Semester der Prüfung, z. B. „Start:Bayes!, WiSe 26/27“; bei anderem Stoff Name des Ordners/Repos (siehe unten); immer nachfragen |
| Stoff | „Start Bayes“: alle Kapitel außer Organisatorischem und Anhang, ohne Themen mit „Vertiefung“; ebenso wählbar: „Statistik1“ |
| Aufgaben | ca. 24 bei 60 Minuten (2.5 Minuten je Aufgabe; bei anderer Zeit entsprechend) |
| Verteilung | frei; gleichmäßig über die Kapitel ist erlaubt, aber kein Muss |
| Aufgabentypen | ca. 2 offene Fragen mit kurzer Antwort (z. B. eine Zahl, wie `krebs1`), sonst Single-Choice |
| Schwierigkeit | mittel bis leicht erhöht: Mittelwert ca. 1.3 reicht (trivial und leicht 0, mittel 1, schwer 2) |
| Varianten | 4 |
| Format | PDF mit R/exams (Scanbogen); auf Wunsch zusätzlich Moodle oder Quiz |
| Hilfsmittel | nur Taschenrechner: jede Aufgabe ist ohne Computer lösbar, keine langen Datentabellen |
| Quelle der Aufgaben | `REPO` und `PRIVAT`, ohne schon verwendete; die Kandidatenliste kann der Nutzer ändern (Abschnitt 2) |
| Punkte | 0 oder 1 je Aufgabe, auch bei offenen Fragen; keine Teilpunkte (fest) |

Ohne Default, also immer erfragen, wenn nicht schon genannt: **Klausurdatum**
und, wegen der offenen Fragen, die **Zahl der Prüflinge** (jedes Exemplar bekommt eine eigene ID); für den
Austeilplan besetzte Reihen und Plätze je Reihe (das hat Zeit bis Abschnitt 5). Die Matrikelnummer hat
**8 Stellen** (`--reglength=8`, Standard aller Skripte); nicht nachfragen, nur auf Ansage ändern. Sie muss
zur Studierendenliste passen, sonst wird bei der Auswertung niemand zugeordnet.

**Titel:** Er steht auf dem Deckblatt und in der Kopfzeile jeder Seite. Er besteht aus Name und
Semester, getrennt durch ein Komma: „Start:Bayes!, WiSe 26/27“. Schlage einen konkreten Titel vor und
frage, ob er passt; hat der Nutzer einen Namen schon genannt, gilt seiner. Der vorgeschlagene Name ist „Start:Bayes!“, wenn der
Stoff „Start Bayes“ ist oder nichts anderes genannt wurde. Sonst ist es der Name des Ordners oder Repos, aus
dem der Stoff kommt, ohne führende Nummer und lesbar geschrieben (`01_statistik1` → „Statistik1“). Zusätze
wie „Probeklausur“ nur auf Wunsch. Bestätigt der Nutzer die Defaults, ohne den Titel zu
erwähnen, gilt der Vorschlag. Übergib den Titel beim Rendern immer mit `--titel='…'`: Ohne die Option druckt das
Skript den Dateinamen der Liste aufs Deckblatt.

**Semester im Titel:** Es steht immer dabei, auch wenn der Nutzer nur einen Namen nennt; weglassen nur auf
ausdrücklichen Wunsch. Maßgeblich ist das Semester, in dem die Prüfung stattfindet, also das Klausurdatum, nicht
das heutige Datum und nicht das Semester der Lehrveranstaltung (wichtig bei Nachklausuren):

| Klausurdatum | Semester | Beispiel |
|---|---|---|
| 1. Oktober bis 14. März | `WiSe JJ/JJ` | 2026-12-10 und 2027-01-28 → „WiSe 26/27“ |
| 15. März bis 30. September | `SoSe JJ` | 2027-07-12 → „SoSe 27“ |

Fehlt das Datum noch, zeige den Titel mit Platzhalter („Start:Bayes!, <Semester>“) und setze das Semester ein,
sobald es feststeht. Ändert sich das Datum, prüfe das Semester im Titel neu.

Stoff als Pfad: „Start Bayes“ ist `04_start-bayes`, „Statistik1“ ist `01_statistik1`, beide neben `REPO`.
Die Kapitel liest `--stoff` aus der `_quarto.yml`, dort auskommentierte Kapitel gehören nicht dazu. Nenne
dem Nutzer die Kapitelliste, die das Skript ausgibt.

NOPS erlaubt höchstens 45 Single-Choice-Aufgaben.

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
# Start Bayes, ganzer Stoff
Rscript SKILL/scripts/kandidaten.R --repo=REPO --buch=REPO/../04_start-bayes --stoff=REPO/../04_start-bayes --nicht-in=.
# Statistik1, ganzer Stoff
Rscript SKILL/scripts/kandidaten.R --repo=REPO --stoff=REPO/../01_statistik1 --nicht-in=.
# offene Fragen im passenden Format
Rscript SKILL/scripts/kandidaten.R --repo=REPO --offen --nicht-in=.
```

`--stoff` wählt die Kapitel, `--buch` ordnet Aufgaben den Kapiteln eines Buchs zu; ohne `--buch` gilt die
Kapitelspalte `Statistik1`. Bei Start Bayes zählen die Quizaufgaben des Buchs und die Spalte `StartBayes`, die
auch nur verlinkte Aufgaben enthält; nach geänderten Aufgabenlisten im Buch zuerst
`Rscript REPO/zuordnung_start_bayes.R --apply`. Für einen Teil des Stoffs statt `--stoff` die Kapitel einzeln nennen
(`--kapitel='0350|0400|0500'`), das Muster kennt kein „von bis“. `--nicht-in=.` schließt alles aus, was schon in einer Klausurliste oder
Prüfungskategorie (z. B. `exam-22`) steht. Weitere Filter stehen im Dateikopf. Triviale, als buggy
markierte und nicht mit Papier lösbare Aufgaben fehlen schon.

Suche immer auch mit `--ohne-kapitel --thema=<Stichwort>`: Rund die Hälfte der Aufgaben ist keinem
Kapitel zugeordnet. Das lohnt sich doppelt, denn Aufgaben mit `im_buch = ja` stehen samt Lösung als
Quiz im Buch und sind den Studierenden bekannt. Aufgaben mit Kapitel und `im_buch = nein` verlinkt das
Buch als Übung im Datenwerk, meist ebenfalls mit Lösung. Sage dem Nutzer, wie viele davon in der Auswahl
sind; ob das gewollt ist, entscheidet er.

### Quellen und Kandidaten vorlegen

Der Nutzer soll wissen, woher die Aufgaben kommen, und die Liste ändern können, **bevor** du auswählst.
Speichere die Treffer aller Suchen ohne Dubletten in `KLAUSUR/<name>-kandidaten.tsv` (Spalten wie in der
Ausgabe des Skripts; vorhandene Datei nicht ohne Rückfrage überschreiben, sie kann Änderungen des Nutzers
enthalten). Berichte dann:

- **Quellen:** Pfad von `REPO` und `PRIVAT` mit der Zahl der Kandidaten daraus, dazu Buch und Kapitel, nach
  denen gesucht wurde. Das Skript gibt das unter „Quellen“ aus.
- **Filter:** was ausgeschlossen ist (schon verwendet, trivial, buggy, braucht Computer, falscher Typ), und
  welche Stichwörter du bei Aufgaben ohne Kapitel benutzt hast.
- **Kandidaten:** Zahl je Kapitel und Schwierigkeit, wie viele mit Lösung im Buch stehen, und der Link zur Datei.
  Bis etwa 40 Kandidaten die Namen auch im Chat nennen, sonst genügt die Datei.

Frage: **Passt die Liste, oder soll etwas weg, dazu oder aus einer anderen Quelle kommen?** Der Nutzer
antwortet im Chat oder ändert die Datei selbst (Zeilen löschen oder ergänzen, `pfad` genügt). Warte auf die Antwort, lies die
Datei danach neu und wähle nur daraus. Nennt er eine andere Quelle, suche dort und lege die Liste erneut
vor; Aufgaben von außerhalb kommen erst nach `PRIVAT/posts/` (Abschnitt 3). Musst du später von der Liste
abweichen, z. B. beim Tausch einer Aufgabe, sage es. Bei Änderungen an einer bestehenden Klausur
reicht es, die Quelle der neuen Aufgaben zu nennen. Sagt der Nutzer, dass er die Liste nicht sehen
will, berichte nur die Quellen und mach weiter.

### Aufgaben auswählen

Lies jede Aufgabe, die in die engere Wahl kommt, samt Lösung. Tabelle und Name reichen nicht.
Achte auf:

- **Richtigkeit:** Löse sie selbst. Genau eine Option ist richtig, die anderen sind wirklich falsch.
- **Stoffbezug:** Das Konzept kommt im Buchkapitel vor, mit derselben Notation.
- **Keine Vertiefung:** Alle im Buch mit „Vertiefung“ gekennzeichneten Themen sind **nicht** prüfungsrelevant
  (Vorgabe des Nutzers), auch nicht als Reserve. Das gilt für den ganzen Abschnitt samt Unterabschnitten, auch
  wenn er per `{{< include children/… >}}` eingebunden ist, und für Kapitel, die in der `_quarto.yml`
  auskommentiert sind. Steht ein Konzept auch im normalen Text, darf es vorkommen. `kandidaten.R` erkennt
  Vertiefungen nicht: Suche das Konzept jeder Aufgabe im Buch, besonders bei Aufgaben ohne Kapitel
  (`grep -rniE '^#+ .*vertiefung|nicht prüfungsrelevant' <Buch>/*.qmd <Buch>/children`). Beispiel: die PPV
  (Posteriori-Prädiktiv-Verteilung) in Start:Bayes.
- **Unabhängigkeit:** Keine Aufgabe verrät die Antwort einer anderen; keine zwei prüfen dasselbe.
- **Ohne Computer lösbar** (Default, gilt auch für offene Fragen): Papier, Stift und Taschenrechner genügen, in
  der üblichen Zeit je Aufgabe. Aufgaben mit langen Datentabellen (Richtwert: mehr als 10 Zeilen) scheiden aus,
  ebenso solche, für die man Daten laden, Code ausführen oder simulieren muss. Fertige R-Ausgaben oder
  kurzen Code zu deuten ist erlaubt. Rechne beim Lösen selbst nur mit dem, was ein Taschenrechner kann;
  Quantile oder Verteilungswerte müssen in der Aufgabe stehen. Die Kategorie `paper` allein ist kein Beleg.
- **Papiertauglichkeit:** keine Links, keine Verweise wie „Hinweise des Datenwerks“ oder „siehe oben“,
  kein Code, dessen Ausgabe man nur am Rechner sieht. (Den Standardpunkt „Hinweise des Datenwerks“ lässt
  das PDF-Skript selbst weg; Aufgaben deswegen nicht ändern.)

**Verteilung über den Stoff:** Die Aufgaben dürfen gleichmäßig über die Kapitel verteilt sein, müssen es
aber nicht. Schwerpunkte und Kapitel ohne Aufgabe sind in Ordnung; gute, passend schwere Aufgaben gehen vor.
Nimm keine schwächere Aufgabe, nur um ein Kapitel abzudecken. Wünscht der Nutzer eine bestimmte
Verteilung, gilt diese.

Mischung, sofern der Nutzer nichts anderes sagt: keine trivialen, und so viele schwere, dass der
Mittelwert der Schwierigkeit bei ca. 1.3 liegt (1.2–1.5 ist in Ordnung, mehr ist nicht nötig). Leichte Aufgaben sind erlaubt, zählen aber wie
triviale 0 Punkte; jede braucht zum Ausgleich eine schwere mehr. Ohne triviale und leichte Aufgaben sind das rund 30 % schwere, bei 24 Aufgaben etwa 7; Verstehen, Anwenden, Rechnen und Beurteilen
gemischt. Einige kurze Begriffsfragen mittlerer Schwierigkeit bleiben als Durchfallschutz. Nicht die letzte Klausur kopieren.
Aufgaben aus Probe- und Übungsklausuren kennen die Studierenden schon: nur auf Wunsch aufnehmen.

**Der Bestand reicht für diese Schwierigkeit oft nicht:** In der Sammlung sind nur wenige
Single-Choice-Aufgaben als schwer eingestuft (Dezember 2026: 6 mit Kapitel in Start Bayes, 4 in
Statistik1, rund 20 ohne Kapitel). Zähle das früh und sage dem Nutzer, wie viele schwere Aufgaben fehlen.
Er entscheidet, ob neue entstehen (Abschnitt 3) oder ein niedrigerer Mittelwert genügt. Stufe nie
Aufgaben um, nimm keine schon verwendeten und erfinde keine Einstufung, nur um das Ziel zu treffen; es
gelten die Kriterien in `REPO/schwierigkeit_kriterien.md`.

### Offene Fragen

„Offen“ heißt: selbst antworten statt ankreuzen, aber nur **kurz**, z. B. „42“: eine Zahl, eine Formel oder
ein, zwei Wörter. Muster ist `posts/krebs1` (Wahrscheinlichkeit berechnen, Antwort 0.08). Keine Aufgaben, die
ganze Sätze verlangen. Jede zählt 1 Punkt wie alle anderen. Höchstens drei, am Ende der Liste. Zulässig sind `num` und `string`; die kurze Antwort steht in
`exsolution`, bei Zahlen mit Toleranz in `extol`. Bevorzuge schwere Rechenaufgaben: Sie heben den
Mittelwert der Schwierigkeit. Keine darf durch eine Single-Choice-Aufgabe derselben Klausur verraten
werden. Bei Zahlen muss die Aufgabe klar sagen, wie zu runden ist, sonst dem Nutzer melden.

## 3. Lücken schließen

Ein Kapitel ohne Aufgabe ist noch keine Lücke. Reichen die passenden Aufgaben aber insgesamt, für die
gewünschte Schwierigkeit oder für ein vom Nutzer gewünschtes Thema nicht, melde das: Thema,
was fehlt, je Lücke ein
Vorschlag in einem Satz (Konzept, Fragetyp). **Schreibe erst nach dem OK des Nutzers.** Neue
Aufgaben entstehen nach den Regeln von `schoice-aus-text`
(`~/.claude/commands/schoice-aus-text.md`), aber mit Ort und Format aus `REPO/CLAUDE.md`:
`posts/<slug>/<slug>.rmd`, YAML-Header mit Kategorien, Dezimalpunkt, Zeile `Aufgabenname`.
Aufgaben für eine echte Klausur kommen nach `PRIVAT/posts/`, mit einer Zeile in
`PRIVAT/aufgaben_tabelle.tsv` (gleiche Spalten wie in `REPO`, `blog = nein`, Grund: Klausur).
In der Liste steht trotzdem nur `posts/<slug>/<slug>.rmd`, dann bleibt sie nach dem Umzug gültig.

Auch neue Aufgaben müssen ohne Computer lösbar sein (Abschnitt 2). Zeige dem Nutzer jede vollständig. Fachliche Richtigkeit bestätigt er, nicht du.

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

Lege `KLAUSUR/<name>.txt` an, die offenen Fragen in einem eigenen Abschnitt am Ende, z. B. `PRIVAT/27-SS/Start-Bayes/klausur-start-bayes-2027-ss.txt`. Format: siehe
`REPO/klausuren/vorlage.txt`. Vorhandene Listen nicht überschreiben. Aufbau:

```text
# Klausur Start:Bayes!, SoSe 27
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

Die Prüfung nennt den Mittelwert der Schwierigkeit; Zielbereich ist 1.2 bis 1.5, ein anderer mit `--schwierigkeit=von:bis`
(auch bei `bericht.R` angeben).
`--nicht-in=.` macht schon verwendete Aufgaben zum Fehler; weglassen, wenn sie erlaubt sind.
Behebe alle FEHLER. Tausche Aufgaben aus, die einen Computer brauchen, sofern der Nutzer keinen erlaubt hat;
die Hinweise „nicht als paper markiert“ und „lange Tabelle“ sind Verdachtsfälle dafür.
Gehe jeden HINWEIS durch und nenne dem Nutzer die, die bleiben. Dann lege ihm
die Auswahl als Tabelle vor (Nr., Kapitel, Aufgabe, Quelle, Typ, was sie prüft, Schwierigkeit), mit dem Mittelwert der Schwierigkeit und den Links
zur HTML-Durchsicht, und **warte auf sein OK**, bevor du die Papierfassung erzeugst.

Wird später eine Aufgabe getauscht, laufen Prüfung, HTML und PDF erneut, und der Nutzer gibt die
getauschte Aufgabe frei.

## 5. Rendern und ansehen

```bash
Rscript REPO/klausuren/klausur_pdf.R <name> --n=4 --seed=<Zahl> --datum=JJJJ-MM-TT --titel='<Titel>' --reglength=8 --je-variante=<Exemplare>
# nur auf Wunsch:
Rscript REPO/klausuren/klausur_moodle.R <name> --n=10 --seed=<Zahl>
Rscript REPO/klausuren/klausur_forms.R <name>
```

`--je-variante` ist mit offenen Fragen Pflicht, siehe unten; ohne offene Fragen weglassen, dann reicht je
Variante ein PDF zum Kopieren.

`klausur_pdf.R` **leert seinen Ausgabeordner**. Existiert `KLAUSUR/pdf/<name>/` schon, frage, ob
diese Fassung bereits gedruckt oder verteilt wurde, und friere sie im Zweifel zuerst ein.

Sieh dir danach die PDFs wirklich an (`pdftoppm -r 70 -png`, dann die Bilder lesen):

- Deckblatt: Titel mit Semester passend zum Datum, Datum, 8 Stellen der Matrikelnummer. Bearbeitungszeit und Hilfsmittel druckt
  `klausur_pdf.R` nicht: dem Nutzer sagen, dass er sie ansagen oder auf ein Beiblatt setzen muss
- Abbildungen und Tabellen stehen bei ihrer Aufgabe, nichts läuft über den Rand
- keine Aufgabe ist ungünstig über Seiten zerrissen
- gerade Anführungszeichen in Code (`"NA"`, nicht `NNA"`) und Bilder: Darum kümmern sich
  `klausur_latex_kopf` und `klausur_bilder_sichern()` in `klausuren/klausur_aufgaben.R`. Stimmt
  trotzdem etwas nicht, dort ansetzen und nicht in der einzelnen Aufgabe
- Kopfzeile jeder Seite: Titel und Klausur-ID
- Freitextbogen (Seite 3): richtige Aufgabennummern, genug Platz zum Rechnen
- Umfang: Seiten je Variante. Ohne `--leerseiten=<Zahl>` hängt `exams2nops` halb so viele leere Seiten
  an, wie es Aufgaben gibt, oft mehr als nötig. Zwei bis drei reichen meist; so wählen, dass die Seitenzahl
  gerade ist, und dem Nutzer nennen. Ungerade Seitenzahl heißt beim Duplexdruck mehrerer Klausuren in
  einem Auftrag: Leerseite einfügen.

Sieh je Variante mindestens zwei Aufgaben mit Zahlensätzen oder Mischung durch und vergleiche sie mit
dem Protokoll.

### Offene Fragen auf dem Freitextbogen

Zulässig sind `num` und `string` mit kurzer Musterantwort in `exsolution`. Mit vier Zahlensätzen, damit
Abschreiben nicht hilft: Muster `posts/krebstest-varianten-freitext/` in `PRIVAT`.

- Sie stehen auf einem eigenen Antwortblatt (Seite 3), das nur die Klausur-ID trägt. Deshalb braucht jedes Exemplar
  eine eigene ID: `klausur_pdf.R … --je-variante=<Exemplare>`. Ohne die Option bricht das Skript ab.
  **Vorher die Zahl der Prüflinge erfragen**, Reserve einrechnen.
- Ausgabe ist je Variante eine Druckdatei `<name>-variante<v>.pdf` mit allen Exemplaren. Sie werden
  gedruckt, **nicht kopiert**. Eine andere Zahl ändert die Klausur-IDs: Probebögen neu erzeugen.
- **Keine Teilpunkte, nur 0 oder 1.** Die Lehrperson kreuzt bei einer richtigen Antwort das letzte der fünf
  Kästchen (ganz rechts) an, sonst nichts. Ausgewertet wird mit `nops_scan(…, string = TRUE)` für diese
  Blätter und unbedingt mit diesen Argumenten, denn R/exams vergibt sonst Teilpunkte:
  `nops_eval(…, string_scans = …, string_points = c(0, 0, 0, 0, 1), eval = exams_eval(partial = FALSE, negative = FALSE))`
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
Rscript SKILL/scripts/klausur_individuell.R <poolliste> --repo=REPO --n=<Prüflinge> --aufgaben=25 --datum=JJJJ-MM-TT --seed=<Zahl> --titel='<Titel>'
```

Offene Fragen unterstützt `klausur_individuell.R` nicht. Vorher `liste_pruefen.R` laufen lassen. Der Pool sollte je Abschnitt mindestens doppelt so viele
Aufgaben haben, wie gezogen werden, und innerhalb eines Abschnitts ähnlich schwere: Sonst sind die
Klausuren kaum verschieden oder nicht vergleichbar. Zum Drucken ist `druck/…-alle.pdf` da
(Leerseiten für Duplex sind eingefügt). Das Skript überschreibt nichts; für einen neuen Lauf muss
der Nutzer den alten Ordner freigeben.

## 7. Bericht schreiben

Jede Klausur endet mit einem Bericht. Schreibe zuerst `KLAUSUR/<name>-beurteilung.md` (halbe Seite, ohne
Überschrift): Wo liegen die Schwerpunkte, welche Kapitel kommen nicht vor (kein Mangel, nur nennen)?
Passen Schwierigkeit und Zeit? Welche
Aufgaben sind neu oder heikel? Welche Entscheidungen hat der Nutzer getroffen, welche Hinweise bleiben
offen, was wurde nicht geprüft? Nichts behaupten, was du nicht geprüft hast. Dann:

```bash
Rscript SKILL/scripts/bericht.R <name> --repo=REPO --buch=<Pfad zum Buch> --zeit=60 --hilfsmittel="Taschenrechner"
```

Das Skript entnimmt Zahlen, Aufgabenliste, Kapitelabdeckung, Schwierigkeit, Lösungsverteilung und
Auffälligkeiten den Dateien und hängt die Beurteilung an. Ergebnis: `KLAUSUR/pdf/<name>/<name>-bericht.md`,
vertraulich. Es bricht ab, wenn Liste und gerenderte Fassung nicht zusammenpassen. Gehe die
Auffälligkeiten durch und zeige dem Nutzer den Bericht vor der Freigabe. Nach jedem Neurendern neu
erzeugen. Für individuelle Klausuren (Abschnitt 6) gibt es das Skript nicht; schreibe den Bericht dort von
Hand nach demselben Aufbau.

## 8. Original einfrieren

Sobald der Nutzer die Fassung freigibt, und **vor** dem Druck:

```bash
SKILL/scripts/einfrieren.sh KLAUSUR/pdf/<name> KLAUSUR/<name>.txt REPO KLAUSUR/<name>_<Datum>_ORIGINAL
SKILL/scripts/einfrieren.sh --pruefen KLAUSUR/<name>_<Datum>_ORIGINAL
```

Der Name muss auf `_ORIGINAL` enden, sonst zählen die Skripte die Kopie als zweite Klausurliste.
Schlage dem Nutzer vor, das Original in `PRIVAT` zu committen und zu pushen. Das Original ist
schreibgeschützt und enthält PDFs, Lösungen, `.rds`, Protokoll, Beiblätter, Bericht, Ergebnis der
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

Verlinke den Bericht und nenne kurz: Zahl der Aufgaben und Mischung, Mittelwert der Schwierigkeit, Varianten, Seed, Datum, Seiten, Ergebnis der Generalprobe, Speicherort des Originals,
offene Hinweise und was du nicht prüfen konntest. Für den Druck: die Dateien aus dem Original;
Studierende sollen mit schwarzem Kugelschreiber kräftig ankreuzen, das scannt am zuverlässigsten.

Für die Auswertung mit offenen Fragen: erst die Freitextbögen mit dem Handschlüssel korrigieren und die
Kästchen ankreuzen, dann beide Bögen scannen. `nops_eval()` addiert die Punkte (Argumente: siehe
„Offene Fragen auf dem Freitextbogen“).

Gib dem Nutzer für die Auswertung zwei Kontrollen mit: je Variante zwei Bögen mit dem Handschlüssel
nachrechnen und die mittlere Punktzahl je Variante vergleichen. Liegt eine Variante weit unter den
anderen, ist wahrscheinlich der Schlüssel falsch und nicht die Gruppe schwächer.

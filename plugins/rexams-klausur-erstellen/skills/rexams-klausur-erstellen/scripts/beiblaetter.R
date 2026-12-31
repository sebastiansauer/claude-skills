# Handschlüssel und Austeilplan zu einer gerenderten Klausur mit festen Varianten.
#
#   Rscript beiblaetter.R <render-ordner> [--reihen=10 --plaetze=8] [--reserve=2]
#
# <render-ordner> ist die Ausgabe von klausur_pdf.R (klausuren/pdf/<name>/).
# Schreibt dorthin, damit beides mit eingefroren wird:
#   <name>-handschluessel.pdf  Lösungsbuchstaben je Klausur-ID (VERTRAULICH)
#   <name>-austeilen.pdf       Sitzmuster für die Aufsicht, ohne Lösungen
# --reihen/--plaetze: besetzte Reihen und besetzte Plätze je Reihe; ergibt die
# Zahl der Kopien je Variante, dazu --reserve Exemplare.

ort <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(ort, "gemeinsam.R"))
optionen_pruefen(c("reihen", "plaetze", "reserve"))
if (length(positional()) != 1) stop("Aufruf: Rscript beiblaetter.R <render-ordner> [--reihen= --plaetze=]", call. = FALSE)
zahl <- function(name, standard = NA) {
  w <- suppressWarnings(as.integer(opt(name, standard)))
  if (!is.null(opt(name)) && (is.na(w) || w < 0)) stop("Keine gültige Zahl: --", name, call. = FALSE)
  w
}
k <- klausur_laden(positional())
# je Variante eine Spalte, auch wenn jedes Exemplar eine eigene ID hat
erste <- match(unique(k$variante), k$variante)
je <- sum(k$variante == 1L)
ids <- colnames(k$schluessel)[erste]
if (k$exemplare) {
  letzte <- colnames(k$schluessel)[erste + je - 1L]
  ids <- sprintf("\\ldots %s--%s", substring(ids, nchar(ids) - 2L), substring(letzte, nchar(letzte) - 2L))
}
alle_ids <- colnames(k$schluessel)
k$schluessel <- k$schluessel[, erste, drop = FALSE]
n <- ncol(k$schluessel)
if (n > 4) stop(n, " Varianten: Handschlüssel und Sitzmuster gibt es nur für höchstens 4 feste Varianten.", call. = FALSE)
if (file.access(k$ordner, 2) != 0) stop("Ordner ist schreibgeschützt (Original?): ", k$ordner, call. = FALSE)

tex <- function(x) gsub("([_&%#$])", "\\\\\\1", x)
kopf <- function(titel) c(
  "\\documentclass[11pt,a4paper]{article}", "\\usepackage[utf8]{inputenc}", "\\usepackage[T1]{fontenc}",
  "\\usepackage[margin=18mm]{geometry}", "\\usepackage{helvet,booktabs}",
  "\\renewcommand{\\familydefault}{\\sfdefault}", "\\pagestyle{empty}\\setlength{\\parindent}{0pt}\\setlength{\\parskip}{4pt}",
  "\\begin{document}", sprintf("{\\Large\\bfseries %s}\\par %s\\par\\medskip", titel, tex(k$name)))
bauen <- function(zeilen, name) {
  tmp <- tempfile("blatt"); dir.create(tmp)
  writeLines(enc2utf8(c(zeilen, "\\end{document}")), file.path(tmp, "b.tex"), useBytes = TRUE)
  # wie R/exams: tinytex, falls vorhanden (findet auch ein TinyTeX außerhalb von PATH)
  alt <- setwd(tmp); on.exit(setwd(alt))
  log <- tryCatch({
    if (requireNamespace("tinytex", quietly = TRUE)) tinytex::pdflatex("b.tex", clean = FALSE) else tools::texi2pdf("b.tex", quiet = TRUE)
    ""
  }, error = function(e) conditionMessage(e))
  if (!file.exists(file.path(tmp, "b.pdf"))) stop("LaTeX-Fehler:\n", log, call. = FALSE)
  ziel <- file.path(k$ordner, paste0(k$name, name))
  file.copy(file.path(tmp, "b.pdf"), ziel, overwrite = TRUE)
  message("Geschrieben: ", ziel)
}

# --- Handschlüssel ---------------------------------------------------------
mc <- setdiff(seq_len(nrow(k$schluessel)), k$freitext_nr)
b <- matrix(als_buchstaben(k$schluessel[mc, ]), ncol = n)
tex_formel <- function(x) gsub("~", "\\textasciitilde{}", tex(x), fixed = TRUE)
text_zeilen <- if (length(k$freitext_nr)) c(
  "\\textbf{Freitextaufgaben} (Kurzantwort; Bewertungshinweise stehen in den Lösungen)\\par\\smallskip",
  sprintf("\\begin{tabular}{l%s}\\toprule Variante%s \\\\ \\midrule", strrep(sprintf("p{%dmm}", 140L %/% length(k$freitext_nr)), length(k$freitext_nr)),
          paste0(" & Aufgabe ", k$freitext_nr, collapse = "")),
  sprintf("%d & %s \\\\", seq_len(n), apply(k$freitext, 2, function(z) paste(tex_formel(z), collapse = " & "))),
  "\\bottomrule\\end{tabular}\\par\\smallskip",
  "Auf dem Freitextbogen je Aufgabe: richtig = \\textbf{letztes Kästchen (ganz rechts)} ankreuzen, 1 Punkt. Falsch oder leer = nichts ankreuzen, 0 Punkte. Teilpunkte gibt es nicht.")
zeilen <- sprintf("%d & %s \\\\", seq_len(nrow(b)), apply(b, 1, function(z) paste0("\\textbf{", z, "}", collapse = " & ")))
trenner <- seq_len(nrow(b)) %% 5 == 0 & seq_len(nrow(b)) < nrow(b)
zeilen[trenner] <- paste0(zeilen[trenner], " \\midrule")
bauen(c(kopf("Handschlüssel -- VERTRAULICH"),
  "Nur für den Notfall, wenn die Auswertung per Scan ausfällt.",
  "\\textbf{Vorgehen:} Bögen nach Klausur-ID (Kasten auf dem Antwortbogen) in Stapel sortieren, dann jeden Stapel nur mit seiner Spalte korrigieren.",
  "Ein Kreuz zählt als Antwort, ein ganz ausgefülltes Kästchen nicht. Keine oder mehrere Antworten: 0 Punkte.\\par\\medskip",
  if (nrow(b) > 30) "\\small\\renewcommand{\\arraystretch}{0.92}",
  sprintf("\\begin{center}\\begin{tabular}{r%s}\\toprule", strrep("@{\\hspace{9mm}}c", n)),
  paste0("Klausur-ID", paste0(" & ", ids, collapse = ""), " \\\\"),
  paste0("Aufgabe", paste0(" & Variante ", seq_len(n), collapse = ""), " \\\\ \\midrule"),
  zeilen, "\\bottomrule\\end{tabular}\\end{center}", text_zeilen), "-handschluessel.pdf")

# --- Austeilplan -----------------------------------------------------------
if (n > 1) {
  muster <- function(r, p) switch(n - 1L, (r + p) %% 2L + 1L, (p + r) %% 3L + 1L, 2L * ((r - 1L) %% 2L) + (p - 1L) %% 2L + 1L)
  m <- outer(1:4, 1:8, muster)
  schutz <- if (n == 4) "Nebeneinander, hintereinander und diagonal hat niemand dieselbe Variante." else
    "Nebeneinander und hintereinander hat niemand dieselbe Variante, diagonal kommt das vor. Vollen Schutz gibt es erst mit 4 Varianten."
  reihen <- zahl("reihen"); plaetze <- zahl("plaetze"); reserve <- zahl("reserve", 2L)
  kopien <- if (k$exemplare) c("\\medskip\\textbf{Exemplare}\\par\\medskip",
    "\\begin{tabular}{lcr}\\toprule Variante & Klausur-ID & Exemplare \\\\ \\midrule",
    sprintf("%d & %s & %d \\\\", seq_len(n), ids, je), "\\bottomrule\\end{tabular}\\par")
  if (xor(is.na(reihen), is.na(plaetze))) stop("--reihen und --plaetze nur zusammen angeben.", call. = FALSE)
  if (!is.na(reihen)) {
    a <- tabulate(outer(seq_len(reihen), seq_len(plaetze), muster), n)
    message(if (k$exemplare) "Benötigte Exemplare" else "Kopien", " je Variante (mit ", reserve, " Reserve): ", paste(a + reserve, collapse = ", "))
    if (k$exemplare && any(a + reserve > je)) {
      stop("Gerendert sind nur ", je, " Exemplare je Variante. Neu rendern mit --je-variante=", max(a + reserve), call. = FALSE)
    }
    if (!k$exemplare) kopien <- c("\\medskip\\textbf{Kopien}", sprintf("(%d Reihen mit je %d Personen, dazu je %d Reserve)\\par\\medskip", reihen, plaetze, reserve),
      "\\begin{tabular}{lcr}\\toprule Variante & Klausur-ID & Exemplare \\\\ \\midrule",
      sprintf("%d & %s & %d \\\\", seq_len(n), colnames(k$schluessel), a + reserve), "\\bottomrule\\end{tabular}\\par")
  }
  bauen(c(kopf("Austeilplan für die Aufsicht"),
    if (k$exemplare) c("Jedes Exemplar hat eine eigene Klausur-ID und darf \\textbf{nicht kopiert} werden. Die Variante steht auf dem Deckblatt über der Klausur-ID; sie ergibt sich auch aus der ID (Tabelle unten). Deckblatt und Freitextbogen eines Exemplars gehören zusammen.\\par\\medskip") else
      "Die Variante steht auf dem Deckblatt über der Klausur-ID und ist zugleich deren letzte Ziffer.\\par\\medskip",
    "\\textbf{Muster} (gezählt werden nur besetzte Plätze; nach Reihe 4 geht es wieder von vorn los)\\par\\medskip",
    sprintf("{\\Large\\renewcommand{\\arraystretch}{1.5}\\begin{tabular}{l|%s}", strrep("c", 8)),
    "\\multicolumn{9}{c}{\\normalsize Tafel} \\\\ \\hline",
    sprintf("{\\normalsize Reihe %d} & %s \\\\", 1:4, apply(m, 1, paste, collapse = " & ")),
    "\\end{tabular}}\\par\\medskip", schutz,
    "\\begin{itemize}\\item Stapel vorher je Reihe in dieser Reihenfolge legen, dann nur noch durchgeben.",
    "\\item Wer umgesetzt wird, behält das Exemplar, sofern kein Nachbar dieselbe Variante hat.",
    "\\item Ersatzexemplar: dieselbe Variante ausgeben und den alten Bogen einziehen.",
    if (length(k$freitext_nr)) "\\item Freitextbogen: Die Kästchen oben im Feld mit der Klausur-ID füllt nur die Korrektur aus.",
    "\\item Matrikelnummer eintragen \\emph{und} ankreuzen lassen. Im Feld mit der Klausur-ID nichts schreiben.\\end{itemize}",
    kopien), "-austeilen.pdf")
}

# --- Wie verschieden sind die Varianten? -------------------------------------
if (n > 1) {
  paare <- utils::combn(n, 2)
  gleich <- apply(paare, 2, function(z) sum(b[, z[1]] == b[, z[2]]))
  message(sprintf("Gleiche Lösungsbuchstaben je Variantenpaar: %d bis %d von %d Aufgaben",
                  min(gleich), max(gleich), nrow(b)))
  fest <- apply(b, 1, function(z) length(unique(z)) == 1)
  if (any(fest)) message("In allen Varianten derselbe Buchstabe: ",
                         paste0(mc[fest], " ", k$aufgaben[mc[fest]], collapse = ", "))
}

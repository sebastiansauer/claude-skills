# Blatt mit den offenen Fragen einer Klausur und Lösungsblatt für die Korrektur.
#
#   Rscript offene_fragen.R <liste> --datum=JJJJ-MM-TT [--titel=<text>] [--repo=<pfad>]
#           [--seed=1] [--punkte=<zahl>]
#
# Offene Fragen verlangen nur eine kurze Antwort: eine Zahl, eine Formel, ein paar
# Wörter (Muster: posts/krebs1).
#
# Liest <liste>-offen.txt neben der Klausurliste (extype num oder string)
# und schreibt in den Ausgabeordner von klausur_pdf.R (pdf/<liste>/):
#   <liste>-offen.pdf          alle Fragen, je mit Platz zum Rechnen und Antwortzeile
#   <liste>-offen-loesung.pdf  dieselben Fragen mit kurzer Antwort und Lösung (VERTRAULICH)
# Erst nach klausur_pdf.R ausführen, denn das leert den Ordner.
#
# Warum nicht auf dem Scanbogen: R/exams ordnet Bögen mit offenen Fragen nur über
# die Klausur-ID zu. Bei kopierten Varianten haben viele Personen dieselbe ID;
# nops_eval() behält dann einen Bogen je Variante und gibt dessen Punkte allen.
# Deshalb eigenes Blatt, Korrektur von Hand, Zuordnung über die Matrikelnummer.
#
# --punkte: Punkte je Frage, sonst expoints der Aufgabe. Alle bekommen dieselbe
# Fassung, auch bei dynamischen Aufgaben (--seed).

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("repo", "datum", "titel", "seed", "punkte"))
datum <- opt("datum", "")
seed <- suppressWarnings(as.integer(opt("seed", "1")))
punkte <- suppressWarnings(as.numeric(opt("punkte", "0")))
if (length(positional()) != 1 || !grepl("^\\d{4}-\\d{2}-\\d{2}$", datum) ||
    is.na(as.Date(datum, optional = TRUE)) || is.na(seed) || is.na(punkte) || punkte < 0) {
  stop("Aufruf: Rscript offene_fragen.R <liste> --datum=JJJJ-MM-TT [--titel=] [--repo=] [--seed=] [--punkte=]", call. = FALSE)
}
repo <- repo_finden()
source(file.path(repo, "klausuren", "klausur_aufgaben.R"))
liste <- klausur_finden(positional()[1], repo)
name <- sub("\\.txt$", "", basename(liste))
offen <- offene_liste(liste)
if (is.null(offen)) stop("Keine offenen Fragen: ", sub("\\.txt$", "-offen.txt", liste), " fehlt.", call. = FALSE)
ziel <- file.path(klausur_ausgabe(liste, "pdf"), name)
if (!file.exists(file.path(ziel, paste0(name, ".rds")))) {
  stop("Erst klausur_pdf.R ausführen, es leert den Ordner: ", ziel, call. = FALSE)
}
if (file.access(ziel, 2) != 0) stop("Ordner ist schreibgeschützt (Original?): ", ziel, call. = FALSE)
setwd(repo)
pfade <- klausur_aufgaben(offen)
klausur_bilder_sichern()
klausur_webhinweise_entfernen()
Sys.setenv(TEXINPUTS = paste0(file.path(repo, "klausuren"), .Platform$path.sep, Sys.getenv("TEXINPUTS")))

set.seed(seed)
seeds <- matrix(sample.int(.Machine$integer.max, length(pfade)), nrow = 1)
info <- lapply(seq_along(pfade), function(i) {
  set.seed(seeds[i])
  x <- exams::xexams(pfade[i], driver = list(sweave = list(quiet = TRUE), read = NULL))[[1]][[1]]
  if (!x$metainfo$type %in% c("num", "string")) stop(pfade[i], ": Typ ", x$metainfo$type, " statt num oder string", call. = FALSE)
  x$metainfo
})
p <- if (punkte > 0) rep(punkte, length(pfade)) else
  vapply(info, function(m) if (is.null(m$points)) 1 else as.numeric(m$points), 0)
p_text <- paste(format(p, trim = TRUE, drop0trailing = TRUE), ifelse(p == 1, "Punkt", "Punkte"))

tex <- function(x) gsub("([&%$#_{}])", "\\\\\\1", x)
# Kurze Antwort für die Korrektur, bei Zahlen mit Toleranz
kurz <- vapply(info, function(m) {
  s <- tex(gsub("\\", "/", paste(m$solution, collapse = " / "), fixed = TRUE))
  s <- gsub("~", "\\textasciitilde{}", s, fixed = TRUE)
  s <- gsub("^", "\\textasciicircum{}", s, fixed = TRUE)
  tol <- if (length(m$tolerance)) max(as.numeric(m$tolerance)) else 0
  if (m$type == "num" && !is.na(tol) && tol > 0) paste0(s, " ($\\pm$ ", format(tol, scientific = FALSE), ")") else s
}, "")
titel <- tex(opt("titel", name))
tag <- format(as.Date(datum), "%d.%m.%Y")

# Vorlage aus der Aufgabensammlung, nur Kopf und Umgebungen geändert
vorlage <- function(mit_loesung) {
  z <- readLines(file.path(repo, "klausuren", "vorlage-loesung.tex"), encoding = "UTF-8")
  z <- z[seq_len(grep("\\\\begin\\{document\\}", z)[1] - 1L)]
  z <- z[!grepl("^\\\\newenvironment\\{(question|solution)\\}", z)]
  feld <- "\\noindent\\textbf{Name:}~\\rule[-1mm]{66mm}{0.3pt}\\hfill\\textbf{Matrikelnummer:}~\\rule[-1mm]{46mm}{0.3pt}\\par\\medskip"
  c(z, "\\usepackage[margin=20mm]{geometry}", "\\usepackage{fancyhdr}", "\\pagestyle{empty}",
    "\\newcounter{offen}",
    sprintf("\\newcommand{\\offenpunkte}{\\ifcase\\value{offen}\\or %s\\fi}", paste(p_text, collapse = "\\or ")),
    "\\newcommand{\\offenkopf}{\\textbf{\\large Offene Frage \\theoffen}\\hfill(\\offenpunkte)\\par\\medskip}",
    if (mit_loesung) c(
      "\\newenvironment{question}{\\stepcounter{offen}\\offenkopf}{\\par\\medskip}",
      sprintf("\\newcommand{\\kurzantwort}{\\ifcase\\value{offen}\\or %s\\fi}", paste(kurz, collapse = "\\or ")),
      "\\newenvironment{solution}{\\textbf{Antwort: \\kurzantwort}\\par\\medskip\\textbf{Lösung}\\par}{\\par\\bigskip\\hrule\\bigskip}"
    ) else c(
      # Name und Matrikelnummer auf jeder Seite, falls die Fragen länger sind
      "\\geometry{headheight=22mm,headsep=6mm,top=42mm,bottom=20mm}", "\\pagestyle{fancy}\\fancyhf{}",
      "\\renewcommand{\\headrulewidth}{0pt}",
      sprintf("\\fancyhead[L]{\\parbox[b]{\\textwidth}{{\\large\\textbf{%s}}\\hfill %s\\par\\bigskip %s}}", titel, tag, feld),
      # Rest der Seite teilen sich die Fragen als Platz für Nebenrechnungen
      paste0("\\newenvironment{question}{\\stepcounter{offen}\\offenkopf}",
             "{\\par\\nopagebreak\\vspace{35mm plus 1fill}\\nopagebreak\\textbf{Antwort:}~\\rule[-1mm]{110mm}{0.3pt}\\par\\bigskip\\bigskip}"),
      "\\newenvironment{solution}{\\comment}{\\endcomment}"
    ),
    "\\begin{document}", "\\shorthandoff{\"}",
    if (!mit_loesung) "Bitte nur die Antwort in die Antwortzeile schreiben. Der freie Platz ist für Nebenrechnungen.\\par\\bigskip",
    if (mit_loesung) sprintf("{\\large\\textbf{%s, %s: Lösung der offenen Fragen -- VERTRAULICH}}\\par\\bigskip", titel, tag),
    "%% \\exinput{exercises}", "\\end{document}")
}
bauen <- function(mit_loesung, endung) {
  v <- tempfile(fileext = ".tex")
  writeLines(enc2utf8(vorlage(mit_loesung)), v, useBytes = TRUE)
  tmp <- tempfile("offen"); dir.create(tmp)
  exams::exams2pdf(pfade, n = 1, dir = tmp, name = "blatt", template = v, seed = seeds,
                   usepackage = c("hyperref", "klausur-unicode"), encoding = "UTF-8", quiet = TRUE)
  f <- list.files(tmp, "\\.pdf$", full.names = TRUE)
  if (length(f) != 1) stop("PDF nicht entstanden: ", endung, call. = FALSE)
  aus <- file.path(ziel, paste0(name, endung))
  file.copy(f, aus, overwrite = TRUE)
  message("Geschrieben: ", aus)
}
bauen(FALSE, "-offen.pdf")
bauen(TRUE, "-offen-loesung.pdf")
writeLines(c(sprintf("Offene Fragen: %s, Seed %d, Datum %s, Punkte gesamt %s", name, seed, datum, format(sum(p))),
             sprintf("%d  %s  %s  %s", seq_along(pfade), klausur_name(pfade), p_text, unname(tools::md5sum(pfade)))),
           file.path(ziel, paste0(name, "-offen.log")))
message(length(pfade), " offene Fragen, zusammen ", format(sum(p)), " Punkte")

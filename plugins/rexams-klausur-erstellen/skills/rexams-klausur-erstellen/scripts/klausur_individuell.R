# Individuelle Klausuren: Jeder Prüfling bekommt eine eigene Zufallsauswahl
# aus einem Aufgabenpool (exams2nops), dazu passende Lösungen.
#
#   Rscript klausur_individuell.R <poolliste> --n=<Prüflinge> --aufgaben=<Zahl>
#     --datum=JJJJ-MM-TT [--seed=1] [--titel=...] [--kurs=...]
#     [--institution=...] [--reglength=8] [--repo=<pfad>]
#
# Die Poolliste hat das Format der Klausurlisten (klausuren/vorlage.txt); ihre
# Abschnitte sind die Themen. --aufgaben wird möglichst gleich auf die
# Abschnitte verteilt; jeder Prüfling hat gleich viele Aufgaben je Abschnitt.
#
# NOPS verlangt auf jeder Position gleich viele Antwortoptionen. Deshalb
# bekommt jede Position fest einen Abschnitt und eine Optionenzahl; gezogen
# wird nur unter den Aufgaben, die dazu passen.
#
# Ergebnis in pdf/<poolliste>-individuell/ neben der Liste: Einzel-PDFs, eine
# Druckdatei, Lösungen, .rds für nops_eval(), Protokoll. Ein vorhandener
# Ordner wird NICHT überschrieben, denn seine .rds könnte zu einer schon
# gedruckten Klausur gehören.

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("n", "aufgaben", "datum", "seed", "titel", "kurs",
                   "institution", "reglength", "repo"))
zahl <- function(x) suppressWarnings(as.integer(x))
n <- zahl(opt("n", NA))
n_aufg <- zahl(opt("aufgaben", NA))
seed <- zahl(opt("seed", "1"))
reglength <- zahl(opt("reglength", "8"))
datum <- opt("datum", "")
if (length(positional()) != 1 || anyNA(c(n, n_aufg, seed, reglength)) ||
    n < 1 || n_aufg < 1 || is.na(as.Date(datum, format = "%Y-%m-%d"))) {
  stop("Aufruf: Rscript klausur_individuell.R <poolliste> --n=.. ",
       "--aufgaben=.. --datum=JJJJ-MM-TT [weitere Optionen, siehe Dateikopf]",
       call. = FALSE)
}
if (n_aufg > 45) stop("NOPS erlaubt höchstens 45 Aufgaben.", call. = FALSE)

repo <- repo_finden()
source(file.path(repo, "klausuren", "klausur_aufgaben.R"))
liste <- klausur_finden(positional()[1], repo)
setwd(repo)
name <- paste0(sub("\\.txt$", "", basename(liste)), "-individuell")
ziel <- file.path(klausur_ausgabe(liste, "pdf"), name)
if (dir.exists(ziel)) {
  stop("Ordner gibt es schon, nichts geändert: ", ziel, call. = FALSE)
}
klausur_bilder_sichern()  # sonst fehlen Abbildungen mit fig.alt/out.width
klausur_webhinweise_entfernen()
pool <- klausur_struktur(liste)$info
pool$pfad <- klausur_aufgaben(liste)  # prüft und findet auch private Aufgaben

# --- Pool prüfen, Optionenzahl bestimmen -------------------------------------

message("Prüfe ", nrow(pool), " Aufgaben im Pool ...")
pool$n_opt <- vapply(pool$pfad, function(p) {
  m <- tryCatch(suppressMessages(suppressWarnings(exams::xexams(
    p, driver = list(sweave = list(quiet = TRUE), read = NULL))))[[1]][[1]]$metainfo,
    error = function(e) stop(p, ": ", conditionMessage(e), call. = FALSE))
  if (!m$type %in% c("schoice", "mchoice") || !m$length %in% 2:5) {
    stop(p, ": NOPS braucht schoice/mchoice mit 2 bis 5 Optionen", call. = FALSE)
  }
  as.integer(m$length)
}, 1L)

# --- Positionen: Abschnitt x Optionenzahl --------------------------------------

set.seed(seed)
eins <- function(x) x[sample.int(length(x), 1)]
if (n_aufg > nrow(pool)) {
  stop("Pool zu klein: ", nrow(pool), " Aufgaben für ", n_aufg, call. = FALSE)
}
abschnitte <- unique(pool$abschnitt)
kapazitaet <- table(factor(pool$abschnitt, abschnitte))
je_abschnitt <- setNames(integer(length(abschnitte)), abschnitte)
while (sum(je_abschnitt) < n_aufg) {
  frei <- which(je_abschnitt < kapazitaet)
  i <- eins(frei[je_abschnitt[frei] == min(je_abschnitt[frei])])
  je_abschnitt[i] <- je_abschnitt[i] + 1L
}

pool$gruppe <- paste(match(pool$abschnitt, abschnitte), pool$n_opt)
position <- character()
for (a in seq_along(abschnitte)) {
  rest <- table(pool$gruppe[pool$abschnitt == abschnitte[a]])
  for (k in seq_len(je_abschnitt[a])) {
    g <- eins(names(rest)[rest == max(rest)])  # größte Restgruppe
    position <- c(position, g)
    rest[g] <- rest[g] - 1L
  }
}

# --- Ziehung: Zeile = Prüfling, Spalte = Position -----------------------------

auswahl <- matrix("", n, n_aufg)
for (i in seq_len(n)) {
  for (g in unique(position)) {
    kandidaten <- pool$pfad[pool$gruppe == g]
    auswahl[i, position == g] <-
      kandidaten[sample.int(length(kandidaten), sum(position == g))]
  }
}
seeds <- matrix(sample.int(.Machine$integer.max, n * n_aufg), n, n_aufg)

# --- Rendern ------------------------------------------------------------------

latex_text <- function(x) {
  x <- gsub("([&%$#_{}])", "\\\\\\1", x)
  x <- gsub("~", "\\textasciitilde{}", x, fixed = TRUE)
  gsub("^", "\\textasciicircum{}", x, fixed = TRUE)
}
titel <- latex_text(opt("titel", name))
dir.create(ziel, recursive = TRUE)
# Bricht das Rendern ab, bleibt kein halber Ordner liegen
fertig <- FALSE
aufraeumen <- function() if (!fertig) unlink(ziel, recursive = TRUE)
Sys.setenv(TEXINPUTS = paste0(file.path(repo, "klausuren"), .Platform$path.sep,
                              Sys.getenv("TEXINPUTS")))

tryCatch({
  message("Rendere ", n, " Klausuren ...")
  klausur <- exams::exams2nops(
    auswahl, n = n, dir = ziel, name = name, language = "de",
    title = titel, course = latex_text(opt("kurs", "")),
    institution = latex_text(opt("institution", "")), logo = NULL,
    date = datum, reglength = reglength, points = 1, showpoints = FALSE,
    samepage = TRUE, duplex = TRUE, blank = 0, seed = seeds,
    usepackage = c("hyperref", "klausur-unicode"), encoding = "UTF-8",
    header = c(klausur_latex_kopf, "\\raggedbottom")
  )
  message("Rendere die Lösungen ...")
  loesung <- exams::exams2pdf(
    auswahl, n = n, dir = ziel, name = paste0(name, "-loesung"),
    template = file.path(repo, "klausuren", "vorlage-loesung.tex"),
    header = list(Date = datum, Titel = titel, ID = function(i) as.character(i),
                  AtBeginDocument = "\\shorthandoff{\"}"),  # babel, siehe klausur_latex_kopf
    seed = seeds, usepackage = c("hyperref", "klausur-unicode"),
    encoding = "UTF-8", quiet = TRUE
  )

  # Kontrolle: gleiche Aufgaben, gleiche richtige Antworten
  kern <- function(x) unname(lapply(x, function(e) unname(vapply(e, function(a) {
    paste(a$metainfo$name, paste(as.integer(a$metainfo$solution), collapse = ""))
  }, ""))))
  if (!identical(kern(klausur), kern(loesung))) {
    stop("Klausur und Lösung passen nicht zusammen.")
  }

  # Eine Druckdatei mit allen Klausuren, in der Reihenfolge der Prüflinge
  pdfs <- list.files(ziel, "\\.pdf$", full.names = TRUE)
  pdfs <- sort(pdfs[!grepl("-loesung[0-9]+\\.pdf$", pdfs)])
  stopifnot(length(pdfs) == n)
  seiten <- vapply(pdfs, function(f) qpdf::pdf_length(f), 1L)
  # Ungerade Seitenzahl: Leerseite anhängen, sonst beginnt die nächste Klausur
  # beim Duplexdruck auf der Rückseite der vorigen
  leer <- tempfile(fileext = ".pdf")
  grDevices::pdf(leer, paper = "a4", width = 0, height = 0)
  graphics::plot.new()
  invisible(grDevices::dev.off())
  druck <- unlist(lapply(seq_along(pdfs), function(i) {
    c(pdfs[i], if (seiten[i] %% 2 == 1) leer)
  }))
  dir.create(file.path(ziel, "druck"))
  qpdf::pdf_combine(druck, file.path(ziel, "druck", paste0(name, "-alle.pdf")))

  ids <- names(klausur)
  writeLines(c(
    paste("Klausur:     ", opt("titel", name)),
    paste("Poolliste:   ", basename(liste)),
    paste("Datum:       ", datum),
    paste("Prüflinge:   ", n),
    paste("Aufgaben:    ", n_aufg, "aus", nrow(pool)),
    paste("Seed:        ", seed),
    paste("Gerendert am:", format(Sys.time(), "%Y-%m-%d %H:%M")),
    paste("R/exams:     ", utils::packageVersion("exams")),
    "", "Aufgaben je Abschnitt:",
    sprintf("  %2d  %s", je_abschnitt, names(je_abschnitt)),
    "", "Auswahl und richtige Antworten je Klausur-ID:",
    unlist(lapply(seq_len(n), function(i) {
      c(paste0("ID ", ids[i]), paste0("  ", seq_len(n_aufg), " ", kern(klausur)[[i]]))
    }))
  ), file.path(ziel, paste0(name, "-protokoll.txt")), useBytes = TRUE)
  fertig <- TRUE
}, finally = aufraeumen())

message("\nFertig: ", ziel, "\nSeiten je Klausur: ",
        paste(range(seiten), collapse = " bis "))

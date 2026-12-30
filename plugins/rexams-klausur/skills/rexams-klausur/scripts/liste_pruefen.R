# Prüft eine Klausurliste inhaltlich und formal, bevor gerendert wird.
#
#   Rscript liste_pruefen.R <liste> [--repo=<pfad>] [--nicht-in=<regex>]
#
# --nicht-in: Steht eine Aufgabe in einer passenden Klausurliste oder
#   Prüfungskategorie, ist das ein Fehler statt eines Hinweises ("." = alle).
#
# Fehler (Exit-Code 1): Aufgabe lässt sich nicht verarbeiten, falscher Typ,
#   nicht 2 bis 5 Optionen, nicht genau eine richtige Option, doppelte Optionen,
#   Abbildung geht im PDF verloren.
# Hinweise (Exit-Code 0): trivial/buggy, schon in anderer Klausurliste,
#   braucht Computer, richtige Option fällt durch Länge auf, HTML oder Weblink
#   im Text.

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("repo", "nicht-in"))
if (length(positional()) != 1) {
  stop("Aufruf: Rscript liste_pruefen.R <liste> [--repo=<pfad>]", call. = FALSE)
}
repo <- repo_finden()
source(file.path(repo, "klausuren", "klausur_aufgaben.R"))
liste <- klausur_finden(positional()[1], repo)
setwd(repo)
pfade <- suppressWarnings(klausur_aufgaben(liste))
klausur_bilder_sichern()  # wie klausur_pdf.R
klausur_webhinweise_entfernen()
struktur <- klausur_struktur(liste)$info
privat <- privat_melden(repo)
tab <- tabelle_lesen(repo, privat)
andere <- listen_uebersicht(repo, privat)
andere <- andere[andere$klausur != sub("\\.txt$", "", basename(liste)), ]

fehler <- hinweise <- character()
stufe <- character(length(pfade))

pruefe <- function(p) {
  set.seed(1)
  x <- suppressMessages(suppressWarnings(exams::xexams(
    p, driver = list(sweave = list(quiet = TRUE), read = NULL))))[[1]][[1]]
  f <- h <- character()
  if (x$metainfo$type == "string") {
    # Freitextbogen (nops): kurze Musterantwort und Punkte müssen da sein
    if (!nzchar(paste(x$metainfo$solution, collapse = "")) || identical(x$metainfo$solution, "nil")) h <- c(h, "Freitext ohne Musterantwort in exsolution")
    if (is.null(x$metainfo$points)) h <- c(h, "Freitext ohne expoints, zählt 1 Punkt")
    return(list(f = f, h = h))
  }
  if (!x$metainfo$type %in% c("schoice", "mchoice")) {
    return(list(f = paste0("Typ ", x$metainfo$type, ", NOPS braucht schoice, mchoice oder string"), h = h))
  }
  optionen <- trimws(x$questionlist)
  richtig <- x$metainfo$solution
  if (length(optionen) < 2 || length(optionen) > 5) {
    f <- c(f, sprintf("%d Optionen, NOPS erlaubt 2 bis 5", length(optionen)))
  }
  if (x$metainfo$type == "schoice" && sum(richtig) != 1) {
    f <- c(f, sprintf("%d richtige Optionen statt einer", sum(richtig)))
  }
  if (anyDuplicated(optionen)) f <- c(f, "zwei Optionen sind gleich")
  # Kriterium T5: Die richtige Option verrät sich durch ihre Länge
  if (sum(richtig) == 1 && length(optionen) > 1) {
    n <- nchar(optionen)
    if (n[richtig] > 40 && n[richtig] > 1.4 * max(n[!richtig])) {
      h <- c(h, "richtige Option ist deutlich die längste")
    }
  }
  if (any(grepl("</?br */?>", c(x$question, optionen), ignore.case = TRUE))) {
    h <- c(h, "HTML (<br>) im Aufgabentext, stört im PDF")
  }
  # Als HTML eingebundene Bilder verschwinden im PDF ohne Fehlermeldung.
  # klausur_bilder_sichern() fängt das meiste ab; hier bleibt der Rest hängen.
  alles <- c(x$question, optionen, x$solution, x$solutionlist)
  if (any(grepl("<embed|<img|<div class=\"figure|plot of chunk [^]]*</p>", alles))) {
    f <- c(f, "Abbildung geht im PDF verloren (HTML statt Markdown)")
  }
  if (any(grepl("</?su[bp]>", alles))) {
    h <- c(h, "HTML-Hochstellung (<sup>/<sub>), im PDF falsch: LaTeX verwenden")
  }
  # Der Text ist schon LaTeX oder Markdown, je nach Aufgabe
  if (any(grepl("https?://|\\\\href", c(x$question, optionen)))) {
    h <- c(h, "Weblink im Aufgabentext, auf Papier nutzlos")
  }
  list(f = f, h = h)
}

for (i in seq_along(pfade)) {
  p <- klausur_pfad_kurz(pfade[i])
  kurz <- sprintf("%2d %s", i, klausur_name(p))
  e <- tryCatch(pruefe(pfade[i]), error = function(e) {
    list(f = paste("Render-Fehler:", conditionMessage(e)), h = character())
  })
  z <- tab[tab$pfad == p, ][1, ]
  stufe[i] <- if (is.na(z$pfad)) "?" else if (z$schwierigkeit == "") "normal" else z$schwierigkeit
  if (is.na(z$pfad)) {
    e$h <- c(e$h, "keine Zeile in aufgaben_tabelle.tsv")
  } else {
    if (z$schwierigkeit == "trivial") e$h <- c(e$h, "als trivial markiert")
    if (z$buggy == "ja") e$h <- c(e$h, paste("als buggy markiert:", z$buggy_grund))
    if (!hat_kategorie(z$categories, "paper")) {
      e$h <- c(e$h, "nicht als paper markiert (Computer nötig?)")
    }
  }
  schon <- andere$klausur[andere$pfad == p]
  if (!is.na(z$pfad)) schon <- c(schon, pruefungs_kategorien(z$categories))
  schon <- schon[schon != ""]
  if (length(schon)) {
    text <- paste("schon in:", paste(schon, collapse = ", "))
    verboten <- !is.null(opt("nicht-in")) && any(grepl(opt("nicht-in"), schon))
    if (verboten) e$f <- c(e$f, text) else e$h <- c(e$h, text)
  }
  if (length(e$f)) fehler <- c(fehler, paste0(kurz, ": ", e$f))
  if (length(e$h)) hinweise <- c(hinweise, paste0(kurz, ": ", e$h))
}

cat(length(pfade), "Aufgaben\n\nAbschnitt x Schwierigkeit:\n")
print(table(factor(struktur$abschnitt, unique(struktur$abschnitt)), stufe))
cat("\nHINWEISE:", length(hinweise), "\n")
if (length(hinweise)) cat(paste0("  ", hinweise, "\n"), sep = "")
cat("\nFEHLER:", length(fehler), "\n")
if (length(fehler)) {
  cat(paste0("  ", fehler, "\n"), sep = "")
  quit(status = 1)
}

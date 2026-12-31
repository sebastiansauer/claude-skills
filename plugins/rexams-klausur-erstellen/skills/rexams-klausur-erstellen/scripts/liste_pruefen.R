# Prüft eine Klausurliste inhaltlich und formal, bevor gerendert wird.
#
#   Rscript liste_pruefen.R <liste> [--repo=<pfad>] [--nicht-in=<regex>]
#           [--schwierigkeit=1.2:1.5]
#
# Offene Fragen (string, num): höchstens 3, am Ende der Liste, kurze Antwort.
# --schwierigkeit: Zielbereich des Mittelwerts (trivial und leicht 0, mittel 1, schwer 2)
#   über alle Aufgaben; außerhalb gibt es einen Hinweis.
# --nicht-in: Steht eine Aufgabe in einer passenden Klausurliste oder
#   Prüfungskategorie, ist das ein Fehler statt eines Hinweises ("." = alle).
#
# Fehler (Exit-Code 1): Aufgabe lässt sich nicht verarbeiten, falscher Typ,
#   nicht 2 bis 5 Optionen, nicht genau eine richtige Option, doppelte Optionen,
#   Abbildung geht im PDF verloren.
# Hinweise (Exit-Code 0): trivial/buggy, schon in anderer Klausurliste,
#   braucht Computer, lange Tabelle (über 10 Zeilen), richtige Option fällt durch
#   Länge auf, HTML oder Weblink im Text.

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("repo", "nicht-in", "schwierigkeit"))
if (length(positional()) != 1) {
  stop("Aufruf: Rscript liste_pruefen.R <liste> [--repo=<pfad>]", call. = FALSE)
}
ziel <- suppressWarnings(as.numeric(strsplit(opt("schwierigkeit", "1.2:1.5"), ":")[[1]]))
if (length(ziel) != 2 || anyNA(ziel) || ziel[1] > ziel[2]) stop("--schwierigkeit braucht von:bis, z. B. 1.2:1.5", call. = FALSE)
repo <- repo_finden()
source(file.path(repo, "klausuren", "klausur_aufgaben.R"))
liste <- klausur_finden(positional()[1], repo)
setwd(repo)
pfade <- suppressWarnings(klausur_aufgaben(liste))
struktur <- klausur_struktur(liste)$info
ist_offen <- logical(length(pfade))
klausur_bilder_sichern()  # wie klausur_pdf.R
klausur_webhinweise_entfernen()
privat <- privat_melden(repo)
tab <- tabelle_lesen(repo, privat)
andere <- listen_uebersicht(repo, privat)
andere <- andere[andere$klausur != sub("\\.txt$", "", basename(liste)), ]

fehler <- hinweise <- character()
stufe <- stufen_lesen(pfade, tab)

# Datenzeilen der längsten Tabelle: Markdown (ohne Kopf und Trennlinie) oder
# gedruckter Datensatz ("## 12 ..."), bei Tibbles samt "... more rows"
tabellenzeilen <- function(text) {
  z <- unlist(strsplit(text, "\n"))
  laengste <- function(treffer) { r <- rle(treffer); max(0, r$lengths[r$values]) }
  mehr <- regmatches(z, regexpr("[0-9,]+(?= more rows)", z, perl = TRUE))
  max(laengste(grepl("^\\s*\\|.*\\|", z)) - 2,
      laengste(grepl("^\\s*## +[0-9]+ +\\S", z)) + max(0, as.numeric(gsub(",", "", mehr))))
}
tabelle_hinweis <- function(text) {
  n <- tabellenzeilen(text)
  if (n > 10) sprintf("lange Tabelle (%d Zeilen): ohne Computer lösbar?", n)
}

text_da <- function(x) any(nzchar(trimws(x)))
pruefe <- function(p) {
  set.seed(1)
  x <- suppressMessages(suppressWarnings(exams::xexams(
    p, driver = list(sweave = list(quiet = TRUE), read = NULL))))[[1]][[1]]
  f <- character()
  h <- as.character(tabelle_hinweis(x$question))
  if (x$metainfo$type %in% OFFEN) {  # kommt auf den Freitextbogen
    if (!text_da(x$question)) f <- c(f, "Fragetext fehlt (Question/Solution statt ## Aufgabe?)")
    if (!text_da(x$solution)) f <- c(f, "Musterlösung fehlt")
    kurz <- as.character(x$metainfo$solution)
    if (!text_da(kurz) || identical(kurz, "nil")) f <- c(f, "exsolution ist leer: Es fehlt die kurze Antwort")
    else if (max(nchar(kurz)) > 30) h <- c(h, "Antwort ist lang; offene Fragen sollen mit einer Zahl oder wenigen Wörtern zu beantworten sein")
    if (any(grepl("<embed|<img|<div class=\"figure", c(x$question, x$solution)))) {
      f <- c(f, "Abbildung geht im PDF verloren (HTML statt Markdown)")
    }
    return(list(f = f, h = h, offen = TRUE))
  }
  if (!x$metainfo$type %in% c("schoice", "mchoice")) {
    return(list(f = paste0("Typ ", x$metainfo$type, ", NOPS braucht schoice, mchoice, string oder num"), h = h))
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
  ist_offen[i] <- isTRUE(e$offen)
  z <- tab[tab$pfad == p, ][1, ]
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

if (sum(ist_offen) > 3) fehler <- c(fehler, paste(sum(ist_offen), "offene Fragen, der Freitextbogen fasst höchstens 3"))
if (is.unsorted(ist_offen)) fehler <- c(fehler, "Offene Fragen müssen am Ende der Liste stehen")
cat(length(pfade), "Aufgaben, davon", sum(ist_offen), "offen\n\nAbschnitt x Schwierigkeit:\n")
print(table(factor(struktur$abschnitt, unique(struktur$abschnitt)), stufe))
mittel <- mean(STUFEN[stufe], na.rm = TRUE)
cat(sprintf("\nSchwierigkeit im Mittel: %.2f (trivial und leicht 0, mittel 1, schwer 2; Ziel %.1f bis %.1f)\n", mittel, ziel[1], ziel[2]))
if (any(stufe == "?")) cat("Ohne Einstufung, nicht mitgezählt:", sum(stufe == "?"), "\n")
if (!is.nan(mittel) && (mittel < ziel[1] || mittel > ziel[2])) {
  hinweise <- c(hinweise, sprintf("Schwierigkeit %.2f liegt außerhalb von %.1f bis %.1f; für %.1f braucht es bei %d trivialen/leichten Aufgaben mindestens %d schwere",
    mittel, ziel[1], ziel[2], ziel[1], sum(stufe %in% c("trivial", "leicht")),
    ceiling(round((ziel[1] - 1) * length(pfade), 6)) + sum(stufe %in% c("trivial", "leicht"))))
}
cat("\nHINWEISE:", length(hinweise), "\n")
if (length(hinweise)) cat(paste0("  ", hinweise, "\n"), sep = "")
cat("\nFEHLER:", length(fehler), "\n")
if (length(fehler)) {
  cat(paste0("  ", fehler, "\n"), sep = "")
  quit(status = 1)
}

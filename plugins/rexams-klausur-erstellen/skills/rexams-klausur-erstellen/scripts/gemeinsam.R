# Gemeinsame Hilfen der Skripte in diesem Ordner. Wird per source() geladen.

args <- commandArgs(trailingOnly = TRUE)

opt <- function(name, standard = NULL) {
  treffer <- grep(paste0("^--", name, "="), args, value = TRUE)
  if (length(treffer)) sub(paste0("^--", name, "="), "", treffer[1]) else standard
}
schalter <- function(name) paste0("--", name) %in% args
positional <- function() args[!grepl("^--", args)]

# Unbekannte Optionen abfangen: Ein Tippfehler (--dautm=) soll nicht still
# zum Standardwert führen.
optionen_pruefen <- function(erlaubt) {
  namen <- sub("=.*$", "", sub("^--", "", grep("^--", args, value = TRUE)))
  fremd <- setdiff(namen, erlaubt)
  if (length(fremd)) {
    stop("Unbekannte Option: ", paste0("--", fremd, collapse = ", "),
         "\nErlaubt: ", paste0("--", erlaubt, collapse = ", "), call. = FALSE)
  }
}

# Aufgabensammlung: --repo=<pfad>, sonst der aktuelle Ordner
repo_finden <- function() {
  repo <- path.expand(opt("repo", getwd()))
  if (!file.exists(file.path(repo, "klausuren", "klausur_aufgaben.R"))) {
    stop("Keine Aufgabensammlung (klausuren/klausur_aufgaben.R fehlt): ", repo,
         "\nBitte --repo=<pfad> angeben.", call. = FALSE)
  }
  normalizePath(repo)
}

# Ohne privaten Ordner fehlen echte Klausuren im Abgleich: nicht still übergehen
privat_melden <- function(repo) {
  privat <- klausur_privat(repo)
  message(if (is.null(privat)) {
    "ACHTUNG: kein privater Ordner (rexams-exams), echte Klausuren werden nicht abgeglichen"
  } else paste("Privater Ordner:", privat))
  privat
}

# Tabelle der Aufgabensammlung, dazu die gleich aufgebaute Tabelle des privaten
# Ordners mit den noch geheimen Aufgaben (falls vorhanden)
tabelle_lesen <- function(repo, privat = NULL) {
  dateien <- file.path(c(repo, privat), "aufgaben_tabelle.tsv")
  dateien <- dateien[c(TRUE, file.exists(dateien[-1]))]
  teile <- lapply(dateien, utils::read.delim, colClasses = "character",
                  quote = "", encoding = "UTF-8")
  # Die Tabellen dürfen verschiedene Spalten haben (StartBayes gibt es nur in
  # der öffentlichen): fehlende leer ergänzen
  spalten <- unique(unlist(lapply(teile, names)))
  tab <- do.call(rbind, lapply(teile, function(t) {
    for (s in setdiff(spalten, names(t))) t[[s]] <- rep("", nrow(t))
    t[spalten]
  }))
  tab <- tab[!duplicated(tab$pfad), ]
  tab[is.na(tab)] <- ""
  tab
}

hat_kategorie <- function(categories, kat) {
  vapply(strsplit(categories, ",\\s*"), function(x) kat %in% x, logical(1))
}

# Zuordnung Aufgabe -> Buchkapitel über die exr/-Verweise in den .qmd-Dateien
# des Buchs. exr-Ordner und Aufgabe können verschieden heißen; die Zuordnung
# steht in import_<buch>.tsv (quelle -> ziel_oder_treffer).
kapitel_aus_buch <- function(buch, repo) {
  qmd <- list.files(buch, pattern = "\\.qmd$", full.names = TRUE)
  teile <- lapply(qmd, function(f) {
    zeilen <- readLines(f, warn = FALSE, encoding = "UTF-8")
    m <- unlist(regmatches(zeilen, gregexpr("exrs?/[A-Za-z0-9_./-]+", zeilen)))
    ordner <- unique(sub("^exrs?/([^/]+).*$", "\\1", m))
    if (!length(ordner)) return(NULL)
    data.frame(ordner = ordner, kapitel = sub("\\.qmd$", "", basename(f)))
  })
  verweise <- do.call(rbind, teile)
  if (is.null(verweise)) {
    stop("Keine exr/-Verweise in den .qmd-Dateien von ", buch, call. = FALSE)
  }
  verweise$name <- verweise$ordner
  for (imp in list.files(repo, pattern = "^import_.*\\.tsv$", full.names = TRUE)) {
    i <- utils::read.delim(imp, colClasses = "character", quote = "")
    if (!all(c("quelle", "ziel_oder_treffer") %in% names(i))) next
    k <- match(verweise$ordner, sub("/.*$", "", i$quelle))
    ziel <- i$ziel_oder_treffer[k]
    ok <- !is.na(ziel) & grepl("^posts/", ziel)
    verweise$name[ok] <- sub("^posts/([^/]+)/.*$", "\\1", ziel[ok])
  }
  verweise
}

# Kapitel je Zeile aus der Spalte StartBayes der aufgaben_tabelle.tsv (erzeugt von
# zuordnung_start_bayes.R): enthält auch Aufgaben, die ein Kapitel nur verlinkt.
# Für andere Bücher gibt es keine solche Spalte: dann leere Einträge.
kapitel_aus_spalte <- function(buch, tab) {
  leer <- rep(list(character(0)), nrow(tab))
  if (!grepl("start-bayes$", basename(buch))) return(leer)
  if (!"StartBayes" %in% names(tab)) {
    message("Spalte StartBayes fehlt in aufgaben_tabelle.tsv: nur Quizaufgaben des Buchs haben ein Kapitel")
    return(leer)
  }
  lapply(strsplit(tab$StartBayes, ",\\s*"), function(k) sub("\\.qmd$", "", k))
}

# Welche Aufgabe steckt in welcher Klausurliste? Wie klausuren_uebersicht(),
# aber eine Liste mit fehlenden Aufgaben führt nur zu einer Warnung.
# Berücksichtigt auch die Listen im privaten Ordner.
# Braucht die Funktionen aus klausuren/klausur_aufgaben.R.
listen_uebersicht <- function(repo, privat = NULL) {
  dateien <- c(list.files(file.path(repo, "klausuren"), "\\.txt$", full.names = TRUE),
               klausur_listen_privat(privat))
  dateien <- dateien[basename(dateien) != "vorlage.txt"]
  teile <- lapply(dateien, function(d) {
    pfade <- klausur_struktur(d)$info$pfad
    fehlt <- pfade[is.na(klausur_pfade_finden(pfade, repo, privat))]
    if (length(fehlt)) {
      message("Achtung, ", basename(d), " nennt fehlende Aufgaben: ",
              paste(fehlt, collapse = ", "))
    }
    if (!length(pfade)) return(NULL)
    data.frame(pfad = pfade, klausur = sub("\\.txt$", "", basename(d)))
  })
  do.call(rbind, c(list(data.frame(pfad = character(), klausur = character())), teile))
}

# Frühere Prüfungen stecken auch in den Kategorien (exam-22, qm2-pruefung2023,
# quiz1-qm2-ws23). Rückgabe je Aufgabe: Treffer als "kat:<name>", sonst "".
pruefungs_kategorien <- function(categories) {
  vapply(strsplit(categories, ",\\s*"), function(x) {
    x <- x[grepl("^exam-?[0-9]|klausur|pruefung|^quiz[0-9]", x, ignore.case = TRUE)]
    if (length(x)) paste0("kat:", x, collapse = ",") else ""
  }, "")
}

# Fertig gerenderte Klausur (Ausgabeordner von klausur_pdf.R oder Original):
# Antwortschlüssel aus .rds UND Protokoll. Weichen beide voneinander ab, stammen
# sie nicht aus demselben Lauf, und der Schlüssel ist nicht vertrauenswürdig.
klausur_laden <- function(ordner) {
  if (is.null(ordner) || !dir.exists(ordner)) stop("Ordner fehlt: ", ordner, call. = FALSE)
  ordner <- normalizePath(ordner)
  rds <- list.files(ordner, "\\.rds$", full.names = TRUE)
  prot <- list.files(ordner, "-protokoll\\.txt$", full.names = TRUE)
  if (length(rds) != 1 || length(prot) != 1) {
    stop("Erwartet genau eine .rds und ein Protokoll in ", ordner, call. = FALSE)
  }
  name <- sub("\\.rds$", "", basename(rds))
  x <- readRDS(rds)
  # Freitextaufgaben haben im Schlüssel "-"
  schluessel <- vapply(x, function(v) {
    vapply(v, function(a) if (a$metainfo$type %in% OFFEN) "-" else
      paste(as.integer(a$metainfo$solution), collapse = ""), "")
  }, character(length(x[[1]])))
  schluessel <- matrix(schluessel, ncol = length(x),
                       dimnames = list(NULL, names(x)))  # Spaltenname = Klausur-ID
  p <- readLines(prot, encoding = "UTF-8", warn = FALSE)
  z <- p[-seq_len(grep("^Richtige Antworten je Variante", p)[1] + 1L)]
  leer <- which(!nzchar(trimws(z)))
  if (length(leer)) z <- z[seq_len(leer[1] - 1L)]
  aus_protokoll <- do.call(rbind, strsplit(sub("^\\s*[0-9]+\\s+\\S+\\s+", "", trimws(z, "right")), "\\s+"))
  # Mit --je-variante hat jedes Exemplar eine eigene ID, das Protokoll nennt
  # aber nur die Varianten: Exemplare 1..k gehören zu Variante 1 usw.
  n_var <- ncol(aus_protokoll)
  exemplare <- any(grepl("^Exemplare:", p))
  if (length(x) %% n_var != 0) stop("Protokoll und .rds haben verschiedene Varianten: ", ordner, call. = FALSE)
  variante <- rep(seq_len(n_var), each = length(x) / n_var)
  if (!identical(unname(schluessel), unname(aus_protokoll[, variante, drop = FALSE]))) {
    stop("Schlüssel in .rds und Protokoll sind verschieden. Diese Fassung nicht verwenden: ",
         ordner, call. = FALSE)
  }
  # pdf und seite: Datei und Seite des Deckblatts je Klausur-ID
  if (exemplare) {
    druck <- file.path(ordner, sprintf("%s-variante%d.pdf", name, seq_len(n_var)))
    pdf <- druck[variante]
    je <- length(x) / n_var
    seiten <- if (all(file.exists(druck))) vapply(druck, function(f) {
      z <- system2("pdfinfo", shQuote(f), stdout = TRUE)
      as.integer(sub("^Pages:\\s*", "", grep("^Pages:", z, value = TRUE)))
    }, 1L) else NA
    seite <- (rep(seq_len(je), n_var) - 1L) * (unname(seiten)[variante] %/% je) + 1L
  } else {
    pdf <- file.path(ordner, sprintf("%s%0*d.pdf", name, nchar(length(x)), seq_along(x)))
    seite <- rep(1L, length(x))
  }
  if (!all(file.exists(pdf))) stop("Klausur-PDFs fehlen in ", ordner, call. = FALSE)
  regl <- regmatches(p, regexpr("--reglength=[0-9]+", p))
  # Freitext: Lösungstext (Aufgabe x Variante) und Punkte
  ist_text <- vapply(x[[1]], function(a) a$metainfo$type %in% OFFEN, NA)
  erste <- match(seq_len(n_var), variante)
  freitext <- matrix(unlist(lapply(x[erste], function(v) vapply(v[ist_text], function(a) kurzantwort(a$metainfo), ""))),
                     ncol = n_var)
  punkte <- vapply(x[[1]], function(a) if (is.null(a$metainfo$points)) 1 else as.numeric(a$metainfo$points), 0)
  list(ordner = ordner, name = name, rds = rds, pdf = pdf, seite = seite, schluessel = schluessel,
       exemplare = exemplare, variante = variante, freitext_nr = unname(which(ist_text)),
       freitext = freitext, punkte = unname(punkte),
       reglength = if (length(regl)) as.integer(sub(".*=", "", regl[1])) else 7L,
       aufgaben = sub("^\\s*[0-9]+\\s+(\\S+)\\s.*$", "\\1", z))
}

# "01000" -> "b"
als_buchstaben <- function(s) {
  vapply(strsplit(s, ""), function(z) paste(letters[which(z == "1")], collapse = ""), "")
}

# Kapitel, die zum Stoff eines Quarto-Buchs gehören: alles aus _quarto.yml außer
# Startseite, Organisatorischem, Literatur und Anhang. Auskommentierte Kapitel
# fehlen, weil sie nicht im Buch erscheinen. Rückgabe: Namen ohne .qmd
stoff_kapitel <- function(buch) {
  yml <- file.path(path.expand(buch), "_quarto.yml")
  if (!file.exists(yml)) stop("Kein Quarto-Buch (_quarto.yml fehlt): ", buch, call. = FALSE)
  sammeln <- function(x) {
    if (is.character(x)) return(x)
    unlist(lapply(x, function(e) {
      if (!is.list(e)) return(e)
      if (grepl("^(Anhang|Appendi)", paste(e$part, ""), ignore.case = TRUE)) return(NULL)
      if (!is.null(e$chapters)) sammeln(e$chapters) else e$file
    }))
  }
  k <- sub("\\.qmd$", "", basename(sammeln(yaml::read_yaml(yml)$book$chapters)))
  k <- k[!grepl("^index$|^references$|(^|-)orga", k)]
  if (!length(k)) stop("Keine Kapitel in ", yml, call. = FALSE)
  k
}

# Offene Fragen (Freitextbogen von exams2nops): Zahl oder kurzer Text
OFFEN <- c("string", "num")
# Keine Teilpunkte: Auf dem Freitextbogen zählt nur das letzte der fünf Kästchen
# (1 Punkt), alles andere 0. So auch nops_eval(string_points = STRING_PUNKTE).
STRING_PUNKTE <- c(0, 0, 0, 0, 1)
# Musterantwort als Text, bei Zahlen mit Toleranz: "0.08 (± 0.01)"
kurzantwort <- function(m) {
  s <- paste(as.character(m$solution), collapse = " / ")
  tol <- if (length(m$tolerance)) max(as.numeric(m$tolerance)) else 0
  if (m$type == "num" && !is.na(tol) && tol > 0) paste0(s, " (± ", format(tol, scientific = FALSE), ")") else s
}

# Schwierigkeit als Zahl: trivial und leicht 0, mittel (normal) 1, schwer 2
STUFEN <- c(trivial = 0, leicht = 0, normal = 1, schwer = 2)
stufen_lesen <- function(pfade, tab) {
  s <- tab$schwierigkeit[match(klausur_pfad_kurz(pfade), tab$pfad)]
  ifelse(is.na(s), "?", ifelse(s == "", "normal", s))
}

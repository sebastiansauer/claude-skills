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

tabelle_lesen <- function(repo) {
  tab <- utils::read.delim(file.path(repo, "aufgaben_tabelle.tsv"),
                           colClasses = "character", quote = "",
                           encoding = "UTF-8")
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

# Welche Aufgabe steckt in welcher Klausurliste? Wie klausuren_uebersicht(),
# aber eine Liste mit fehlenden Aufgaben führt nur zu einer Warnung.
# Braucht klausur_struktur() aus klausuren/klausur_aufgaben.R.
listen_uebersicht <- function(repo) {
  dateien <- list.files(file.path(repo, "klausuren"), "\\.txt$", full.names = TRUE)
  dateien <- dateien[basename(dateien) != "vorlage.txt"]
  teile <- lapply(dateien, function(d) {
    pfade <- klausur_struktur(d)$info$pfad
    fehlt <- pfade[!file.exists(file.path(repo, pfade))]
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

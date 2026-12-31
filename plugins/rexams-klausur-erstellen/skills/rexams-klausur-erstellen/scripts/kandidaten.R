# Listet Aufgaben, die für eine Klausur in Frage kommen, mit allem, was man
# für die Auswahl braucht. Ausgabe: TSV auf stdout, Quellen und Zusammenfassung
# auf stderr.
#
#   Rscript kandidaten.R [--repo=<pfad>] [Filter]
#
# Filter (alle optional, werden mit UND verknüpft):
#   --buch=<pfad>       Kapitel aus den exr/-Verweisen dieses Quarto-Buchs, bei
#                       Start:Bayes zusätzlich aus der Spalte StartBayes
#                       (ohne --buch Spalte Statistik1 der aufgaben_tabelle.tsv)
#   --kapitel=<regex>   nur diese Kapitel; mehrere mit |, jedes einzeln nennen
#                       ('0350|0400|0500', kein von-bis)
#   --stoff=<pfad>      alle Kapitel dieses Quarto-Buchs außer Organisatorischem und
#                       Anhang (aus _quarto.yml); statt --kapitel
#   --ohne-kapitel      nur Aufgaben, die keinem Kapitel zugeordnet sind
#   --schwierigkeit=<s> normal, schwer, leicht oder trivial
#   --thema=<regex>     Suche in Name und Kategorien
#   --nicht-in=<regex>  Aufgaben ausschließen, deren Spalte "klausuren" passt;
#                       --nicht-in=. schließt alle schon verwendeten aus
#   --offen             nur offene Fragen mit kurzer Antwort (num, string) im
#                       R/exams-Format
#   --alle-typen        auch num, mchoice ... (Standard: nur schoice, wegen NOPS)
#   --mit-trivial       auch triviale Aufgaben
#   --ohne-paper        auch Aufgaben, die einen Computer brauchen
#
# Spalte quelle: oeffentlich (Aufgabensammlung) oder privat (privater Ordner).
# Spalte klausuren: Klausurlisten, in denen die Aufgabe steht, und
# Prüfungskategorien (kat:exam-22). Auskommentierte Reserven zählen nicht.
# Spalte im_buch (nur mit --buch): steht mit Lösung als Quiz im Buch
# (exr/-Verweis). Aufgaben, die das Kapitel nur verlinkt, haben "nein".
#
# Der private Ordner (klausur_privat() in klausuren/klausur_aufgaben.R) zählt mit:
# seine Klausurlisten und die geheimen Aufgaben aus seiner aufgaben_tabelle.tsv.
#
# Als buggy markierte Aufgaben fehlen immer.

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("repo", "buch", "kapitel", "thema", "nicht-in",
                   "stoff", "offen", "ohne-kapitel", "schwierigkeit", "alle-typen", "mit-trivial", "ohne-paper"))
repo <- repo_finden()
buch <- opt("buch")
if (!is.null(buch)) buch <- normalizePath(path.expand(buch), mustWork = TRUE)
stoff_pfad <- opt("stoff")
if (!is.null(stoff_pfad)) stoff_pfad <- normalizePath(path.expand(stoff_pfad), mustWork = TRUE)
setwd(repo)
source("klausuren/klausur_aufgaben.R")

privat <- privat_melden(repo)
tab <- tabelle_lesen(repo, privat)
tab$quelle <- ifelse(file.exists(file.path(repo, tab$pfad)), "oeffentlich", "privat")
tab <- tab[tab$buggy != "ja" & !is.na(klausur_pfade_finden(tab$pfad, repo, privat)), ]
if (!is.null(opt("stoff"))) {
  if (!is.null(opt("kapitel")) || schalter("ohne-kapitel")) {
    stop("--stoff nicht zusammen mit --kapitel oder --ohne-kapitel.", call. = FALSE)
  }
  stoff <- stoff_kapitel(stoff_pfad)
  message("Stoff: ", paste(stoff, collapse = ", "))
}
if (schalter("offen")) {
  tab <- tab[tab$extype %in% c("num", "string"), ]
  # Viele ältere offene Aufgaben haben noch "## Aufgabe": R/exams liest sie nicht
  lesbar <- vapply(klausur_pfade_finden(tab$pfad, repo, privat), function(p) {
    z <- readLines(p, warn = FALSE, encoding = "UTF-8")
    any(grepl("^Question\\s*$", z)) && any(grepl("^Solution\\s*$", z))
  }, NA)
  if (any(!lesbar)) message(sum(!lesbar), " offene Aufgaben ausgelassen: nicht im R/exams-Format (Question/Solution)")
  tab <- tab[lesbar, ]
} else if (!schalter("alle-typen")) tab <- tab[tab$extype == "schoice", ]
tab$schwierigkeit[tab$schwierigkeit == ""] <- "normal"
if (!is.null(opt("schwierigkeit"))) {
  tab <- tab[tab$schwierigkeit == opt("schwierigkeit"), ]
} else if (!schalter("mit-trivial")) tab <- tab[tab$schwierigkeit != "trivial", ]
if (!schalter("ohne-paper")) tab <- tab[hat_kategorie(tab$categories, "paper"), ]

if (is.null(buch)) {
  tab$kapitel <- sub("\\.qmd$", "", tab$Statistik1)
} else {
  v <- kapitel_aus_buch(buch, repo)
  ordner <- sub("^posts/([^/]+)/.*$", "\\1", tab$pfad)
  spalte <- kapitel_aus_spalte(buch, tab)
  tab$kapitel <- vapply(seq_along(ordner), function(i) {
    paste(sort(unique(c(v$kapitel[v$name == ordner[i]], spalte[[i]]))), collapse = ",")
  }, "")
  tab$quiz_im_buch <- ordner %in% v$name
}

verwendet <- listen_uebersicht(repo, privat)
tab$klausuren <- vapply(tab$pfad, function(p) {
  paste(verwendet$klausur[verwendet$pfad == p], collapse = ",")
}, "")
kat <- pruefungs_kategorien(tab$categories)
tab$klausuren <- paste0(tab$klausuren,
                        ifelse(tab$klausuren != "" & kat != "", ",", ""), kat)

if (!is.null(opt("kapitel"))) {
  tab <- tab[grepl(opt("kapitel"), tab$kapitel, ignore.case = TRUE), ]
}
if (!is.null(stoff_pfad)) {
  tab <- tab[vapply(strsplit(tab$kapitel, ","), function(k) any(k %in% stoff), NA), ]
}
if (schalter("ohne-kapitel")) {
  tab <- tab[tab$kapitel %in% c("", "keines"), ]
}
if (!is.null(opt("thema"))) {
  tab <- tab[grepl(opt("thema"), paste(tab$name, tab$categories),
                   ignore.case = TRUE), ]
}
if (!is.null(opt("nicht-in"))) {
  tab <- tab[!grepl(opt("nicht-in"), tab$klausuren), ]
}

tab$im_buch <- if (is.null(buch)) rep("?", nrow(tab)) else
  ifelse(tab$quiz_im_buch, "ja", "nein")
aus <- tab[order(tab$kapitel, tab$name),
           c("kapitel", "pfad", "quelle", "extype", "schwierigkeit", "dynamisch",
             "im_buch", "klausuren", "categories")]
write.table(aus, sep = "\t", quote = FALSE, row.names = FALSE)

message("Quellen:")
message("  oeffentlich: ", sum(aus$quelle == "oeffentlich"), " Kandidaten aus ", repo)
if (!is.null(privat)) message("  privat: ", sum(aus$quelle == "privat"), " Kandidaten aus ", privat)
message("  Kapitelzuordnung: ", if (is.null(buch)) "Spalte Statistik1 der aufgaben_tabelle.tsv" else buch)
message("  Filter: ", paste(setdiff(args, grep("^--(repo|buch)=", args, value = TRUE)), collapse = " "))
if (!is.null(buch)) message("  mit Lösung als Quiz im Buch: ", sum(aus$im_buch == "ja"))
message(nrow(aus), " Kandidaten")
if (nrow(aus)) {
  z <- table(ifelse(aus$kapitel == "", "(ohne Kapitel)", aus$kapitel),
             aus$schwierigkeit)
  message(paste(utils::capture.output(print(z)), collapse = "\n"))
}

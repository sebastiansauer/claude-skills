# Listet Aufgaben, die für eine Klausur in Frage kommen, mit allem, was man
# für die Auswahl braucht. Ausgabe: TSV auf stdout, Zusammenfassung auf stderr.
#
#   Rscript kandidaten.R [--repo=<pfad>] [Filter]
#
# Filter (alle optional, werden mit UND verknüpft):
#   --buch=<pfad>       Kapitel aus den exr/-Verweisen dieses Quarto-Buchs
#                       (sonst Spalte Statistik1 der aufgaben_tabelle.tsv)
#   --kapitel=<regex>   nur diese Kapitel; mehrere mit |, jedes einzeln nennen
#                       ('0350|0400|0500', kein von-bis)
#   --ohne-kapitel      nur Aufgaben, die keinem Kapitel zugeordnet sind
#   --schwierigkeit=<s> normal, schwer oder trivial
#   --thema=<regex>     Suche in Name und Kategorien
#   --nicht-in=<regex>  Aufgaben ausschließen, deren Spalte "klausuren" passt;
#                       --nicht-in=. schließt alle schon verwendeten aus
#   --alle-typen        auch num, mchoice ... (Standard: nur schoice, wegen NOPS)
#   --mit-trivial       auch triviale Aufgaben
#   --ohne-paper        auch Aufgaben, die einen Computer brauchen
#
# Spalte klausuren: Klausurlisten, in denen die Aufgabe steht, und
# Prüfungskategorien (kat:exam-22). Auskommentierte Reserven zählen nicht.
# Spalte im_buch (nur mit --buch): steht mit Lösung als Quiz im Buch.
#
# Der private Ordner (klausur_privat() in klausuren/klausur_aufgaben.R) zählt mit:
# seine Klausurlisten und die geheimen Aufgaben aus seiner aufgaben_tabelle.tsv.
#
# Als buggy markierte Aufgaben fehlen immer.

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("repo", "buch", "kapitel", "thema", "nicht-in",
                   "ohne-kapitel", "schwierigkeit", "alle-typen", "mit-trivial", "ohne-paper"))
repo <- repo_finden()
buch <- opt("buch")
if (!is.null(buch)) buch <- normalizePath(path.expand(buch), mustWork = TRUE)
setwd(repo)
source("klausuren/klausur_aufgaben.R")

privat <- privat_melden(repo)
tab <- tabelle_lesen(repo, privat)
tab <- tab[tab$buggy != "ja" & !is.na(klausur_pfade_finden(tab$pfad, repo, privat)), ]
if (!schalter("alle-typen")) tab <- tab[tab$extype == "schoice", ]
tab$schwierigkeit[tab$schwierigkeit == ""] <- "normal"
if (!is.null(opt("schwierigkeit"))) {
  tab <- tab[tab$schwierigkeit == opt("schwierigkeit"), ]
} else if (!schalter("mit-trivial")) tab <- tab[tab$schwierigkeit != "trivial", ]
if (!schalter("ohne-paper")) tab <- tab[hat_kategorie(tab$categories, "paper"), ]

if (is.null(buch)) {
  tab$kapitel <- sub("\\.qmd$", "", tab$Statistik1)
} else {
  v <- kapitel_aus_buch(buch, repo)
  tab$kapitel <- vapply(sub("^posts/([^/]+)/.*$", "\\1", tab$pfad), function(n) {
    paste(sort(unique(v$kapitel[v$name == n])), collapse = ",")
  }, "")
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
  ifelse(tab$kapitel == "", "nein", "ja")
aus <- tab[order(tab$kapitel, tab$name),
           c("kapitel", "pfad", "extype", "schwierigkeit", "dynamisch",
             "im_buch", "klausuren", "categories")]
write.table(aus, sep = "\t", quote = FALSE, row.names = FALSE)

message(nrow(aus), " Kandidaten")
if (nrow(aus)) {
  z <- table(ifelse(aus$kapitel == "", "(ohne Kapitel)", aus$kapitel),
             aus$schwierigkeit)
  message(paste(utils::capture.output(print(z)), collapse = "\n"))
}

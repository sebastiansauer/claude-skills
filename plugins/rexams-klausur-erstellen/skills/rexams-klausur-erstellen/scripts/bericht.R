# Bericht über eine fertig gerenderte Klausur (Markdown, VERTRAULICH).
#
#   Rscript bericht.R <liste> [--repo=<pfad>] [--buch=<pfad>] [--zeit=60]
#           [--hilfsmittel=<text>] [--schwierigkeit=1.2:1.5]
#
# Schreibt <liste>-bericht.md in den Ausgabeordner von klausur_pdf.R
# (pdf/<liste>/), damit der Bericht mit eingefroren wird. Alle Zahlen stammen aus
# Liste, Tabelle, .rds, Protokoll und PDFs, nicht aus dem Gedächtnis.
#
# Eigene Bewertung und offene Punkte: Liegt <liste>-beurteilung.md neben der
# Liste, wird der Text als letzter Abschnitt übernommen. So überlebt er ein
# erneutes Rendern.
#
# --buch: Quarto-Buch, um Aufgaben zu zählen, die dort mit Lösung stehen.

skript <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))
source(file.path(dirname(normalizePath(skript)), "gemeinsam.R"))
optionen_pruefen(c("repo", "buch", "zeit", "hilfsmittel", "schwierigkeit"))
zeit <- suppressWarnings(as.numeric(opt("zeit", "60")))
zielber <- suppressWarnings(as.numeric(strsplit(opt("schwierigkeit", "1.2:1.5"), ":")[[1]]))
if (length(positional()) != 1 || is.na(zeit) || zeit <= 0 || length(zielber) != 2 || anyNA(zielber)) {
  stop("Aufruf: Rscript bericht.R <liste> [--repo=] [--buch=] [--zeit=60] [--hilfsmittel=] [--schwierigkeit=von:bis]", call. = FALSE)
}
repo <- repo_finden()
buch <- opt("buch")
if (!is.null(buch)) buch <- normalizePath(path.expand(buch), mustWork = TRUE)
source(file.path(repo, "klausuren", "klausur_aufgaben.R"))
liste <- klausur_finden(positional()[1], repo)
name <- sub("\\.txt$", "", basename(liste))
k <- klausur_laden(file.path(klausur_ausgabe(liste, "pdf"), name))
if (file.access(k$ordner, 2) != 0) stop("Ordner ist schreibgeschützt (Original?): ", k$ordner, call. = FALSE)
setwd(repo)
datei <- function(endung) file.path(k$ordner, paste0(name, endung))

# --- Aufgaben ----------------------------------------------------------------
privat <- klausur_privat(repo)
tab <- tabelle_lesen(repo, privat)
a <- klausur_struktur(liste)$info
if (!identical(klausur_name(a$pfad), k$aufgaben)) {
  stop("Die Liste wurde nach dem Rendern geändert. Erst neu rendern: ", liste, call. = FALSE)
}
a$typ <- ifelse(seq_len(nrow(a)) %in% k$freitext_nr, "offen", "Single-Choice")
n_offen <- length(k$freitext_nr)
# eine Spalte je Variante, auch wenn jedes Exemplar eine eigene ID hat
erste <- match(unique(k$variante), k$variante)
je <- sum(k$variante == 1L)
alle_ids <- colnames(k$schluessel)
ids <- if (je > 1) paste(alle_ids[erste], "bis", alle_ids[erste + je - 1L]) else alle_ids[erste]
a$stufe <- stufen_lesen(a$pfad, tab)
a$name <- klausur_name(a$pfad)
a$nr <- seq_len(nrow(a))
mittel <- mean(STUFEN[a$stufe], na.rm = TRUE)
z_text <- function(x) format(x, nsmall = 2, digits = 2)
stufe_wort <- c(trivial = "trivial", leicht = "leicht", normal = "mittel", schwer = "schwer", "?" = "ohne Einstufung")
zelle <- function(x) gsub("|", "\\|", x, fixed = TRUE)
tabelle <- function(d) c(
  paste0("| ", paste(names(d), collapse = " | "), " |"),
  paste0("|", strrep("---|", ncol(d))),
  apply(d, 1, function(z) paste0("| ", paste(zelle(trimws(z)), collapse = " | "), " |")))

prot <- readLines(datei("-protokoll.txt"), encoding = "UTF-8", warn = FALSE)
wert <- function(feld) {
  z <- grep(paste0("^", feld), prot, value = TRUE)
  if (length(z)) trimws(sub("^[^:]*:", "", z[1])) else "unbekannt"
}

# --- Kapitel x Schwierigkeit ---------------------------------------------------
abschnitt <- factor(ifelse(a$abschnitt == "", "(ohne Abschnitt)", a$abschnitt))
abschnitt <- factor(abschnitt, unique(as.character(abschnitt)))
kap <- data.frame(Abschnitt = levels(abschnitt),
                  Aufgaben = as.integer(table(abschnitt)),
                  trivial = as.integer(table(abschnitt[a$stufe == "trivial"])),
                  leicht = as.integer(table(abschnitt[a$stufe == "leicht"])),
                  mittel = as.integer(table(abschnitt[a$stufe == "normal"])),
                  schwer = as.integer(table(abschnitt[a$stufe == "schwer"])),
                  offen = as.integer(table(abschnitt[a$typ == "offen"])))

# --- Schlüssel, Seiten, Kontrollen -----------------------------------------------
mc <- setdiff(seq_len(nrow(a)), k$freitext_nr)
b <- matrix(als_buchstaben(k$schluessel[mc, erste]), ncol = length(erste))
vert <- as.data.frame.matrix(t(apply(b, 2, function(s) table(factor(s, letters[1:5])))))
vert <- cbind(Variante = seq_len(ncol(b)), "Klausur-ID" = ids, vert)
seiten <- vapply(unique(k$pdf), function(f) {
  z <- system2("pdfinfo", shQuote(f), stdout = TRUE)
  as.integer(sub("\\D+", "", grep("^Pages:", z, value = TRUE)))
}, 1L) %/% if (k$exemplare) je else 1L
gp <- if (file.exists(datei("-generalprobe.txt"))) readLines(datei("-generalprobe.txt"), encoding = "UTF-8") else character()
md5 <- unname(tools::md5sum(k$rds))
i <- grep("^Generalprobe", gp)
i <- i[vapply(i, function(j) any(grepl(md5, gp[j + 1], fixed = TRUE)), NA)]  # nur Läufe dieser Fassung
probe <- if (!length(i)) "**fehlt für diese Fassung**" else
  paste(sub("^Generalprobe ", "", gp[i]), collapse = "; ")

anderswo <- listen_uebersicht(repo, privat)
anderswo <- anderswo[anderswo$klausur != name, ]
schon <- vapply(a$pfad, function(p) {
  x <- c(anderswo$klausur[anderswo$pfad == p], pruefungs_kategorien(tab$categories[tab$pfad == p]))
  paste(unique(x[x != ""]), collapse = ", ")
}, "")
im_buch <- if (is.null(buch)) NULL else a$name %in% kapitel_aus_buch(buch, repo)$name

auffaellig <- c(
  if (!is.nan(mittel) && (mittel < zielber[1] || mittel > zielber[2]))
    sprintf("Schwierigkeit %s liegt außerhalb des Ziels %s bis %s.", z_text(mittel), zielber[1], zielber[2]),
  if (any(a$stufe == "?")) paste0("Ohne Einstufung der Schwierigkeit: ", paste(a$name[a$stufe == "?"], collapse = ", "), "."),
  if (any(schon != "")) paste0("Schon in anderen Klausuren: ", paste(paste0(a$nr, " ", a$name, " (", schon, ")")[schon != ""], collapse = "; "), "."),
  if (any(im_buch)) sprintf("%d Aufgaben stehen mit Lösung im Buch: %s.", sum(im_buch), paste(a$nr[im_buch], collapse = ", ")),
  if (ncol(b) > 1) {
    fest <- which(apply(b, 1, function(z) length(unique(z)) == 1))
    if (length(fest)) paste0("In allen Varianten derselbe Lösungsbuchstabe: Aufgabe ", paste(mc[fest], collapse = ", "), ".")
  },
  if (any(seiten %% 2 == 1)) "Ungerade Seitenzahl: beim Duplexdruck Leerseite einfügen.",
  if (!length(i)) "Die Generalprobe fehlt. So nicht drucken." else if (!grepl("BESTANDEN", gp[max(i)]) || grepl("NICHT BESTANDEN", gp[max(i)])) "Die Generalprobe ist nicht bestanden. So nicht drucken."
)

beurteilung <- sub("\\.txt$", "-beurteilung.md", liste)
text <- c(
  paste("# Bericht:", gsub("\\\\([&%$#_{}])", "\\1", wert("Klausur"))), "",
  "**Vertraulich:** enthält Aufgabennamen und Lösungsverteilung.", "",
  "## Eckdaten", "",
  tabelle(data.frame(
    Merkmal = c("Klausurdatum", "Aufgaben", "Bearbeitungszeit", "Schwierigkeit im Mittel", "Hilfsmittel",
                "Varianten", "Punkte", "Seiten je Exemplar", "Seed", "Gerendert am", "Generalprobe"),
    Wert = c(wert("Datum"), sprintf("%d (%d Single-Choice, %d offen)", nrow(a), nrow(a) - n_offen, n_offen),
             sprintf("%g Minuten, %.1f Minuten je Aufgabe", zeit, zeit / nrow(a)),
             sprintf("%s (trivial und leicht 0, mittel 1, schwer 2; Ziel %s bis %s)", z_text(mittel), zielber[1], zielber[2]),
             opt("hilfsmittel", "nicht angegeben"),
             if (k$exemplare) sprintf("%d mit je %d Exemplaren", ncol(b), je) else ncol(b), format(sum(k$punkte)), paste(unique(seiten), collapse = " / "),
             wert("Seed"), wert("Gerendert am"), probe))), "",
  "## Stoff und Schwierigkeit", "", tabelle(kap), "",
  "## Aufgaben", "",
  tabelle(data.frame(Nr = a$nr, Abschnitt = a$abschnitt, Aufgabe = paste0("`", a$name, "`"),
                     Typ = a$typ, Schwierigkeit = unname(stufe_wort[a$stufe]), Notiz = a$kommentar)), "",
  "## Lösungsbuchstaben je Variante", "", tabelle(vert), "",
  if (n_offen) c("## Offene Fragen: kurze Antwort je Variante", "",
    tabelle(data.frame(Nr = k$freitext_nr, Aufgabe = k$aufgaben[k$freitext_nr], Punkte = k$punkte[k$freitext_nr],
                       setNames(as.data.frame(k$freitext), paste("Var.", seq_along(erste))), check.names = FALSE)), ""),
  "## Auffälligkeiten", "", if (length(auffaellig)) paste("-", auffaellig) else "Keine.", "",
  "## Beurteilung und offene Punkte", "",
  if (file.exists(beurteilung)) readLines(beurteilung, encoding = "UTF-8", warn = FALSE) else "Noch nicht geschrieben.")
writeLines(enc2utf8(text), datei("-bericht.md"), useBytes = TRUE)
message("Geschrieben: ", datei("-bericht.md"))
if (!file.exists(beurteilung)) message("Es fehlt noch: ", beurteilung)

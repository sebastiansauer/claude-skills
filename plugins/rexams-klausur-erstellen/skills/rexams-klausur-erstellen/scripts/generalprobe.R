# Generalprobe: Lässt sich diese Klausur mit allen Varianten richtig auswerten?
#
#   Rscript generalprobe.R <render-ordner> [--je-variante=3] [--ziel=<neuer ordner>]
#   Rscript generalprobe.R <render-ordner> --ziel=<ordner> --scans=<datei.pdf|ordner>
#
# 1. Lauf: füllt Antwortbögen aller Varianten mit erfundenen Personen aus
# (richtige, falsche, leere, doppelte und korrigierte Antworten), verdreht und
# verrauscht sie wie ein Scanner, wertet sie mit nops_scan()/nops_eval() aus
# und vergleicht mit den vorher bekannten Punkten. Der Sollschlüssel kommt aus
# dem Protokoll, die Auswertung aus der .rds. Personen mit derselben Variante
# teilen sich die Klausur-ID, wie bei kopierten Klausuren. Mit eigenen IDs
# (klausur_pdf.R --je-variante) nimmt jede Person ein anderes Exemplar; bei
# Freitextaufgaben wird auch der zweite Bogen mit den Punkte-Kästchen geprüft.
# Mit --ziel bleiben probeboegen.pdf, soll.csv und register.csv erhalten.
#
# 2. Lauf (--scans): probeboegen.pdf wurde gedruckt und mit dem echten Scanner
# eingelesen; diese Scans werden gegen soll.csv geprüft.
#
# Exit 0 nur, wenn alle Bögen erkannt sind und jede Punktzahl stimmt. Das
# Ergebnis steht auch in <render-ordner>/<name>-generalprobe.txt.

ort <- dirname(normalizePath(sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))))
source(file.path(ort, "gemeinsam.R"))
optionen_pruefen(c("je-variante", "ziel", "scans"))
if (length(positional()) != 1) stop("Aufruf: Rscript generalprobe.R <render-ordner> [--ziel=] [--scans=]", call. = FALSE)
suppressPackageStartupMessages(library(exams))
for (p in c("png", "parallel")) if (!requireNamespace(p, quietly = TRUE)) stop("R-Paket fehlt: ", p, call. = FALSE)
k <- klausur_laden(positional())
n <- max(k$variante); m <- nrow(k$schluessel); L <- k$reglength
mc <- setdiff(seq_len(m), k$freitext_nr); n_text <- length(k$freitext_nr)
je <- suppressWarnings(as.integer(opt("je-variante", "3")))
if (is.na(je) || je < 1) stop("--je-variante braucht eine Zahl ab 1.", call. = FALSE)
kerne <- if (.Platform$OS.type == "windows") 1L else min(4L, max(1L, parallel::detectCores() - 1L, na.rm = TRUE))
echt <- opt("scans")
ziel <- opt("ziel")
Sys.setenv(ZIPOPT = "-q")
arbeit <- tempfile("probe"); dir.create(arbeit)

if (is.null(echt)) {
  if (n > 10) message("Viele Varianten: geprüft werden nur die ersten 10.")
  if (!is.null(ziel)) {
    if (file.exists(ziel)) stop("Gibt es schon, nichts geändert: ", ziel, call. = FALSE)
    dir.create(ziel, recursive = TRUE); ziel <- normalizePath(ziel)
  }
  # Lage der Kästchen in mm auf A4, abgeleitet aus exams:::read_nops_answers()
  ax <- function(i, o) 20 + 170 * (0.04125 + c(0, 0.376, 0.7285)[(i - 1) %/% 15 + 1] + (o - 1) * 0.047)
  ay <- function(i) 20 + 256.6 * (0.5532 + (((i - 1) %% 15) %/% 5) * 0.148 + ((i - 1) %% 5) * 0.027)
  rx <- function(d) 20 + 170 * (0.681 + (d - 1 - (L - 7)) * 0.047)
  ry <- function(z) 20 + 256.6 * (0.166 + z * 0.027)

  # Punkte-Kästchen auf dem Freitextbogen (Versatz wie in nops_scan(string = TRUE))
  sx <- function(o) 20 + 170 * (0.04125 + 0.50025 + (o - 1) * 0.047)
  sy <- function(j) 20 + 256.6 * (0.5532 - 0.4243 + (j - 1) * 0.027)

  set.seed(1)
  varianten <- rep(seq_len(min(n, 10L)), je)
  personen <- length(varianten)
  exemplar <- match(varianten, k$variante)
  if (k$exemplare) {
    if (je > sum(k$variante == 1L)) stop("--je-variante ist größer als die Zahl der gerenderten Exemplare.", call. = FALSE)
    exemplar <- exemplar + rep(seq_len(je) - 1L, each = min(n, 10L))
  }
  nr <- replicate(personen, paste(sample(0:9, L, replace = TRUE), collapse = ""))
  nr[1] <- paste0(strrep("0", L - 4L), "1234")  # führende Nullen
  stopifnot(!anyDuplicated(nr))
  boegen <- lapply(seq_len(personen), function(s) {
    kreuze <- NULL; voll <- NULL; punkte <- 0
    for (d in seq_len(L)) kreuze <- rbind(kreuze, c(rx(d), ry(as.integer(substr(nr[s], d, d)))))
    for (i in mc) {
      key <- strsplit(k$schluessel[i, exemplar[s]], "")[[1]]
      r <- which(key == "1"); f <- which(key == "0"); f <- f[sample.int(length(f), 1)]
      art <- sample(c("richtig", "falsch", "leer", "doppelt", "korrigiert"), 1, prob = c(.6, .2, .06, .06, .08))
      an <- switch(art, falsch = f, leer = integer(), doppelt = c(r, f), r)
      for (o in an) kreuze <- rbind(kreuze, c(ax(i, o), ay(i)))
      if (art == "korrigiert") voll <- rbind(voll, c(ax(i, f), ay(i)))
      punkte <- punkte + (art %in% c("richtig", "korrigiert"))
    }
    bogen <- function(kreuze, voll, seite) list(kreuze = kreuze, voll = voll, seite = seite, winkel = runif(1, -0.8, 0.8),
      h = 1.7 + runif(NROW(kreuze) * 4, -0.25, 0.25), seed = sample.int(1e6, 1))
    blaetter <- list(bogen(kreuze, voll, k$seite[exemplar[s]]))
    if (n_text) {
      stufe <- sample(0:5, n_text, replace = TRUE)  # 0 = kein Kreuz; nur das 5. Kästchen gibt den Punkt
      da <- which(stufe > 0)
      punkte <- punkte + sum(STRING_PUNKTE[stufe[da]])
      # Freitextbogen: Vorderseite des zweiten Blatts, also zwei Seiten weiter
      blaetter[[2]] <- bogen(if (length(da)) cbind(sx(stufe[da]), sy(da)), NULL, k$seite[exemplar[s]] + 2L)
    }
    list(blaetter = blaetter, pdf = k$pdf[exemplar[s]], punkte = punkte)
  })
  scans <- file.path(arbeit, "scans"); dir.create(scans)
  malen <- function(a) {
    s <- auftrag$s[a]; blatt <- auftrag$blatt[a]
    b <- boegen[[s]]$blaetter[[blatt]]; set.seed(b$seed)
    f <- file.path(arbeit, sprintf("leer%d_%02d", blatt, s))
    if (system2("pdftoppm", c("-r 300 -gray -png -singlefile -f", b$seite, "-l", b$seite, shQuote(boegen[[s]]$pdf), shQuote(f))) != 0) stop("pdftoppm fehlgeschlagen")
    leer <- png::readPNG(paste0(f, ".png")); unlink(paste0(f, ".png"))
   ; w <- b$winkel * pi / 180
    dreh <- function(x, y) list(x = x * cos(w) - (297 - y) * sin(w), y = x * sin(w) + (297 - y) * cos(w))
    datei <- file.path(scans, sprintf("bogen%d_%02d.png", blatt, s))
    grDevices::png(datei, 2480, 3508, type = "cairo")
    graphics::par(mar = c(0, 0, 0, 0), xaxs = "i", yaxs = "i")
    graphics::plot.new(); graphics::plot.window(c(0, 210), c(0, 297))
    graphics::rasterImage(leer, 0, 0, 210, 297, angle = b$winkel)
    if (blatt == 2) for (j in seq_len(n_text)) {
      e <- dreh(45, 88 + (j - 0.5) * 182 / n_text); graphics::text(e$x, e$y, "Probe-Antwort", adj = 0, cex = 3, font = 3, col = "grey25")
    }
    h <- matrix(b$h, ncol = 4); x <- b$kreuze[, 1]; y <- b$kreuze[, 2]
    if (length(x)) for (z in list(list(x - h[, 1], y - h[, 2], x + h[, 3], y + h[, 4]), list(x - h[, 2], y + h[, 1], x + h[, 4], y - h[, 3]))) {
      a <- dreh(z[[1]], z[[2]]); e <- dreh(z[[3]], z[[4]])
      graphics::segments(a$x, a$y, e$x, e$y, lwd = 7, col = "grey15")
    }
    if (!is.null(b$voll)) for (j in seq_len(nrow(b$voll))) {
      e <- dreh(b$voll[j, 1] + c(-2, 2, 2, -2), b$voll[j, 2] + c(-2, -2, 2, 2)); graphics::polygon(e$x, e$y, col = "grey15", border = NA)
    }
    grDevices::dev.off()
    if (!is.null(ziel)) file.copy(datei, file.path(arbeit, sub("bogen", "druck", basename(datei))))
    g <- png::readPNG(datei); if (length(dim(g)) == 3) g <- g[, , 1]
    png::writePNG(pmin(pmax(g + stats::rnorm(length(g), 0, 0.06), 0), 1), datei)
    TRUE
  }
  auftrag <- expand.grid(s = seq_len(personen), blatt = seq_len(1L + (n_text > 0)))
  ok <- parallel::mclapply(seq_len(nrow(auftrag)), malen, mc.cores = kerne)
  if (!all(vapply(ok, isTRUE, NA))) stop("Bögen ließen sich nicht erzeugen: ", ok[[which(!vapply(ok, isTRUE, NA))[1]]], call. = FALSE)
  soll <- data.frame(registration = nr, id = colnames(k$schluessel)[exemplar], soll = vapply(boegen, `[[`, 0, "punkte"))
  register <- file.path(arbeit, "register.csv")
  schreiben <- function(d) {
    utils::write.csv2(data.frame(registration = nr, name = sprintf("Probe %02d", seq_len(personen)),
                                 id = sprintf("probe%02d", seq_len(personen))), file.path(d, "register.csv"), row.names = FALSE, quote = FALSE)
    utils::write.csv2(soll, file.path(d, "soll.csv"), row.names = FALSE, quote = FALSE)
  }
  schreiben(arbeit)
  bilder <- list.files(scans, "\\.png$", full.names = TRUE)
  if (!is.null(ziel)) {
    schreiben(ziel)
    grDevices::cairo_pdf(file.path(ziel, "probeboegen.pdf"), 8.27, 11.69, onefile = TRUE)
    graphics::par(mar = c(0, 0, 0, 0), xaxs = "i", yaxs = "i")
    # ohne Rauschen: Das liefert der echte Scanner, und die Datei bleibt klein
    for (b in list.files(arbeit, "^druck.*png$", full.names = TRUE)) { graphics::plot.new(); graphics::rasterImage(png::readPNG(b), 0, 0, 1, 1) }
    invisible(grDevices::dev.off())
  }
  art <- "simulierte Scans"
} else {
  if (is.null(ziel) || !file.exists(file.path(ziel, "soll.csv"))) stop("--scans braucht --ziel=<Ordner des ersten Laufs mit soll.csv>", call. = FALSE)
  soll <- utils::read.csv2(file.path(ziel, "soll.csv"), colClasses = c("character", "character", "numeric"))
  personen <- nrow(soll); register <- normalizePath(file.path(ziel, "register.csv"))
  bilder <- if (dir.exists(echt)) list.files(echt, "\\.(png|pdf)$", ignore.case = TRUE, full.names = TRUE) else echt
  if (!length(bilder) || !all(file.exists(bilder))) stop("Keine Scans gefunden: ", echt, call. = FALSE)
  bilder <- normalizePath(bilder)
  art <- "echte Scans"
}

# --- Auswerten ---------------------------------------------------------------
setwd(arbeit)
string_zip <- character()
if (n_text) {
  # Deckblätter und Freitextbögen dürfen gemischt im Stapel liegen: PDFs in
  # Einzelseiten zerlegen und nach Belegart trennen (999 = Freitextbogen).
  alle <- file.path(arbeit, "alle"); dir.create(alle)
  for (i in seq_along(bilder)) {
    if (grepl("\\.pdf$", bilder[i], ignore.case = TRUE)) {
      if (system2("pdftoppm", c("-r 300 -gray -png", shQuote(bilder[i]), shQuote(file.path(alle, paste0("scan", i))))) != 0) stop("pdftoppm fehlgeschlagen", call. = FALSE)
    } else file.copy(bilder[i], file.path(alle, sprintf("scan%d_%s", i, gsub("\\s", "_", basename(bilder[i])))))
  }
  bilder <- list.files(alle, "\\.png$", ignore.case = TRUE, full.names = TRUE)
  utils::capture.output(art_roh <- suppressWarnings(nops_scan(bilder, file = FALSE, dir = arbeit, cores = kerne, verbose = FALSE, string = TRUE)))
  ist_text <- basename(bilder) %in% sub(" .*$", "", grep("^\\S+ \\S+ 999 ", art_roh, value = TRUE))
  if (sum(ist_text) != personen) message("Freitextbögen erkannt: ", sum(ist_text), " von ", personen)
  if (!any(ist_text) || all(ist_text)) stop("Deckblätter oder Freitextbögen fehlen in den Scans.", call. = FALSE)
  nops_scan(bilder[ist_text], file = "nops_string_scan_1.zip", dir = arbeit, cores = kerne, verbose = FALSE, string = TRUE)
  string_zip <- file.path(arbeit, "nops_string_scan_1.zip")
  bilder <- bilder[!ist_text]
}
roh <- nops_scan(bilder, file = "nops_scan_1.zip", dir = arbeit, cores = kerne, verbose = FALSE)
unlesbar <- grepl("ERROR|X{2,}", roh)
if (any(unlesbar)) message("Nicht lesbar:\n  ", paste(substr(roh[unlesbar], 1, 60), collapse = "\n  "))
meldung <- character()
erg <- withCallingHandlers(tryCatch({
  utils::capture.output(e <- nops_eval(register = register, solutions = k$rds, scans = file.path(arbeit, "nops_scan_1.zip"), string_scans = string_zip,
                                       eval = exams_eval(partial = FALSE, negative = FALSE), string_points = STRING_PUNKTE,
                                       language = "de", interactive = FALSE, dir = arbeit))
  e
}, error = function(e) { meldung <<- c(meldung, conditionMessage(e)); NULL }),
warning = function(w) { meldung <<- c(meldung, conditionMessage(w)); invokeRestart("muffleWarning") },
message = function(w) { meldung <<- c(meldung, conditionMessage(w)); invokeRestart("muffleMessage") })

if (is.null(erg)) {
  bestanden <- FALSE; bericht <- c("Auswertung abgebrochen:", unique(trimws(meldung)))
} else {
  v <- merge(soll, data.frame(registration = as.character(erg$registration), ist = erg$points, exam = as.character(erg$exam)), all.x = TRUE)
  gut <- !is.na(v$ist) & abs(v$ist - v$soll) < 1e-6 & v$id == v$exam
  bestanden <- all(gut) && nrow(erg) == personen
  bericht <- sprintf("%d von %d %s mit richtiger Punktzahl und Klausur-ID", sum(gut), personen,
                     if (n_text) "Personen (Antwort- und Freitextbogen)" else "Bögen")
  if (!all(gut)) bericht <- c(bericht, utils::capture.output(print(v[!gut, ], row.names = FALSE)))
}
kopf <- c(sprintf("Generalprobe %s: %s (%s)", if (bestanden) "BESTANDEN" else "NICHT BESTANDEN", k$name, art),
          sprintf("%s, %d Varianten, %d Aufgaben, Matrikelnummer %d-stellig, .rds md5 %s",
                  format(Sys.time(), "%Y-%m-%d %H:%M"), n, m, L, unname(tools::md5sum(k$rds))))
writeLines(c(kopf, bericht))
if (file.access(k$ordner, 2) == 0) cat(c(kopf, bericht, ""), file = file.path(k$ordner, paste0(k$name, "-generalprobe.txt")), sep = "\n", append = TRUE)
if (!is.null(ziel) && is.null(echt)) message("Zum Drucken und Scannen: ", file.path(ziel, "probeboegen.pdf"))
quit(status = if (bestanden) 0 else 1)

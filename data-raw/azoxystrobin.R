# Data of the azoxystrobin mesocosm experiment (inst/extdata/azoxystrobin)
#
# Source: the data workbook of Amador P, Vega C, Navarro Pacheco NI,
# Moratalla-López J, Palacios J, Crettaz Minaglia MC, López I, Díaz M, Rico A
# (2024). Effects of the fungicide azoxystrobin in two habitats
# representative of Mediterranean coastal wetlands: a mesocosm experiment.
# Aquatic Toxicology 267, 106828. https://doi.org/10.1016/j.aquatox.2023.106828
# File `Amador_et_al_2024.xlsx`, supplied by the first author, MD5
# 86e35bdab33b30c446653bb75561b138. Licence of the data in the package:
# CC BY 4.0 (the authors' choice), with the citation of the article.
#
# The four raw files are those of the R package bmassa (version 0.7.0,
# inst/extdata/azoxystrobin), written from the workbook by its script
# data-raw/azoxystrobin.R, whose code is repeated below:
#   design.csv              one row per mesocosm: tank, treatment (W, eutrophic
#                           lake; S, water spring), habitat,
#                           concentration_ug_L, replicate, volume_L, depth_m,
#                           area_m2
#   phytoplankton.csv       Day, Treatment, Concentration and cells/mL of each
#                           taxon
#   zooplankton.csv         the same, individuals/L
#   macroinvertebrates.csv  the same, individuals in the two traps (30 x 10 cm
#                           each) of each mesocosm and date, together
# The workbook has no tank identifiers: within each day, treatment and
# concentration the three rows are the three replicates, always in the same
# order. Changes to the workbook, in the macroinvertebrates: the column
# "Palaemonetes zariquieyi" is the shrimp Dugastella valentina (as in the
# article); "Dytiscidae (larva pequeña)" becomes "Dytiscidae (small larva)";
# an unlabelled last column (a single individual) is left out.
#
# With the workbook (BTRETS_AZOXY_XLSX), the files are written from it; without
# it, they are copied from an installed bmassa. Either way their MD5 must be
# those below.
#
# taxa.csv: the classification of the taxon units of the vignette
# "azoxystrobin" in the Catalogue of Life, from standardize_taxa() (needs
# internet; run with BTRETS_AZOXY_TAXA=true), with the names cleaned as in the
# vignette (which checks that its names are those of this file).
#
# Packages: readxl (to read the workbook) or bmassa. Run from the package root
# in a UTF-8 locale (LC_ALL=C.UTF-8 Rscript data-raw/azoxystrobin.R).

out <- file.path("inst", "extdata", "azoxystrobin")
dir.create(out, recursive = TRUE, showWarnings = FALSE)
md5 <- c(design.csv = "a17ab15d2ce215ef28862267a21189d5",
         phytoplankton.csv = "8e059a7f3bbfb599b3a0cabf70f88b4a",
         zooplankton.csv = "3ad7ad298158dd06036bf8a94b2a50aa",
         macroinvertebrates.csv = "3a55b805a38c3407e0d56b681503a304")

xlsx <- Sys.getenv("BTRETS_AZOXY_XLSX")
if (nzchar(xlsx)) {
  stopifnot(unname(tools::md5sum(xlsx)) == "86e35bdab33b30c446653bb75561b138")
  read_sheet <- function(sheet) {
    d <- as.data.frame(readxl::read_excel(xlsx, sheet = sheet, .name_repair = "minimal"))
    names(d) <- trimws(names(d))
    d <- d[, nzchar(names(d)), drop = FALSE]
    stopifnot(identical(names(d)[1:3], c("Day", "Treatment", "Concentration")),
              !anyNA(d), !anyDuplicated(names(d)))
    d
  }
  phyto <- read_sheet("phyto")
  zoo <- read_sheet("zoo")
  macro <- read_sheet("minvertebrates")
  names(macro)[names(macro) == "Palaemonetes zariquieyi"] <- "Dugastella valentina"
  names(macro)[names(macro) == "Dytiscidae (larva pequeña)"] <- "Dytiscidae (small larva)"
  key <- function(d) paste(d$Day, d$Treatment, d$Concentration)
  stopifnot(identical(key(phyto), key(zoo)), identical(key(phyto), key(macro)),
            all(table(key(phyto)) == 3L))
  fq <- as.data.frame(readxl::read_excel(xlsx, sheet = "fq"))
  ec <- tapply(fq$EC, fq$Treatment, mean)
  stopifnot(ec[["W"]] > ec[["S"]])
  design <- expand.grid(replicate = 1:3, concentration_ug_L = c(0, 2, 20, 200),
                        treatment = c("W", "S"), stringsAsFactors = FALSE)
  design <- data.frame(
    tank = sprintf("%s-%g-%d", design$treatment, design$concentration_ug_L, design$replicate),
    treatment = design$treatment,
    habitat = ifelse(design$treatment == "W", "eutrophic_lake", "water_spring"),
    concentration_ug_L = design$concentration_ug_L, replicate = design$replicate,
    volume_L = 1230, depth_m = 0.8, area_m2 = round(pi * 0.7^2, 3), stringsAsFactors = FALSE)
  write_raw <- function(d, file) {
    utils::write.csv(d, file.path(out, file), row.names = FALSE, fileEncoding = "UTF-8")
  }
  write_raw(design, "design.csv")
  write_raw(phyto, "phytoplankton.csv")
  write_raw(zoo, "zooplankton.csv")
  write_raw(macro, "macroinvertebrates.csv")
} else {
  from <- system.file("extdata", "azoxystrobin", package = "bmassa")
  if (!nzchar(from)) stop("Give the workbook in BTRETS_AZOXY_XLSX or install bmassa.")
  file.copy(file.path(from, names(md5)), out, overwrite = TRUE)
}
stopifnot(identical(unname(tools::md5sum(file.path(out, names(md5)))), unname(md5)))
cat("design.csv, phytoplankton.csv, zooplankton.csv and macroinvertebrates.csv: MD5 ok\n")

# Classification of the taxon units of the vignette (needs internet).
if (identical(Sys.getenv("BTRETS_AZOXY_TAXA"), "true")) {
  suppressMessages(pkgload::load_all(".", quiet = TRUE))
  path <- function(file) file.path(out, file)
  phyto <- read.csv(path("phytoplankton.csv"), check.names = FALSE)
  zoo <- read.csv(path("zooplankton.csv"), check.names = FALSE)
  macro <- read.csv(path("macroinvertebrates.csv"), check.names = FALSE)
  # From here to standardize_taxa(), the code of the vignette.
  units <- rbind(
    data.frame(broad_group = "phytoplankton", raw_name = names(phyto)[-(1:3)]),
    data.frame(broad_group = "zooplankton", raw_name = names(zoo)[-(1:3)]),
    data.frame(broad_group = "macroinvertebrate", raw_name = names(macro)[-(1:3)]))
  units$taxon_id <- gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(units$raw_name)))
  nm <- sub(" \\(adult\\)$| larvae$| \\(small larva\\)$| pupa$| \\(lineal\\)$", "", units$raw_name)
  nm <- sub("(_| )spp?\\.?( [0-9]+)?( \\(small\\))?$", "", nm)
  fixes <- c(Dyctiosphaerium = "Dictyosphaerium", Ankystrodesmus = "Ankistrodesmus",
             Chroccoccus = "Chroococcus", Pseudonitzschia = "Pseudo-nitzschia",
             "Coccal < 5 um" = "Chlorophyta", Chidorus = "Chydorus", Leidigia = "Leydigia",
             Ciclopoida = "Cyclopoida", Nauplii = "Copepoda",
             "Brachionus havanensis" = "Brachionus havanaensis",
             Orthocladineae = "Orthocladiinae", "Physella Acuta" = "Physella acuta",
             Hydracarina = "Trombidiformes")
  fix <- nm %in% names(fixes)
  nm[fix] <- fixes[nm[fix]]
  units$scientific_name <- nm
  units <- units[!units$raw_name %in% c("Vorticella", "Coccal colony", "Pleurogyra"), ]
  hints <- data.frame(
    raw_name = c("Zygoptera", "Anisoptera", "Ciclopoida", "Calanoida", "Hirudinea"),
    phylum = c("Arthropoda", "Arthropoda", "Arthropoda", "Arthropoda", "Annelida"),
    class = c("Insecta", "Insecta", "Copepoda", "Copepoda", "Clitellata"),
    order = c("Odonata", "Odonata", "Cyclopoida", "Calanoida", NA))
  k <- match(units$raw_name, hints$raw_name)
  for (col in c("phylum", "class", "order")) units[[col]] <- hints[[col]][k]
  stopifnot(!anyDuplicated(units$taxon_id))
  taxa <- standardize_taxa(units[c("taxon_id", "broad_group", "scientific_name", "phylum",
                                   "class", "order")], quiet = TRUE)
  utils::write.csv(taxa, path("taxa.csv"), row.names = FALSE, fileEncoding = "UTF-8")
  cat(sprintf("taxa.csv: %d taxon units; COL release %s\n", nrow(taxa),
              unique(stats::na.omit(taxa$col_release))[1]))
  print(taxa[!is.na(taxa$note), c("taxon_id", "col_name", "note")])
}

# Independent check of get_traits() against the original files of the sources.
#
# Reads the sources directly with readxl and base R (without the code of
# data-raw/ or of the package), computes some values by hand and compares them
# with get_traits(). Run from the root of the package with BTRETS_DATABASES
# pointing to the original files, in a UTF-8 locale:
#   Rscript dev/validation/check_values.R
# Packages: readxl, pkgload; standardize_taxa() needs internet.

pkgload::load_all(".", quiet = TRUE)
db <- Sys.getenv("BTRETS_DATABASES", "data-raw/databases")
rd <- as.data.frame(readxl::read_excel(file.path(db, "rimet_druart_2018",
                                                 "Appendix-1-Phytoplankton metrics database-revised.xlsx"),
                                       sheet = 1, guess_max = 5000))
inv <- as.data.frame(readxl::read_excel(file.path(db, "amador_invertebrates", "traits.xlsx"),
                                        skip = 2, col_types = "text"))
res <- list()
check <- function(case, expected, got, tol = 1e-9) {
  ok <- isTRUE(all.equal(unname(expected), unname(got), tolerance = tol))
  res[[length(res) + 1L]] <<- data.frame(case = case, expected = paste(signif(expected, 6), collapse = ", "),
                                         got = paste(signif(got, 6), collapse = ", "), ok = ok)
}
val <- function(tr, id, trait, modality = NA) {
  d <- as.data.frame(tr)
  r <- d[d$taxon_id == id & d$trait == trait & (if (all(is.na(modality))) is.na(d$modality) else d$modality %in% modality), ]
  r$value
}
taxa <- function(...) {
  x <- data.frame(...)
  standardize_taxa(x, quiet = TRUE)
}

# French phytoplankton (Laplace-Treyture et al. 2021): semicolon-separated,
# "#NA" for missing values.
lt <- utils::read.table(file.path(db, "laplace_treyture_2021", "phytoplankton_traits_france_v2.csv"), sep = ";",
                        header = TRUE, quote = "\"", na.strings = "#NA", check.names = FALSE,
                        stringsAsFactors = FALSE, encoding = "UTF-8", comment.char = "")

# 1. Microcystis aeruginosa: a single row without morphotype in the Excel file
#    of Rimet and Druart, and a row in the French file; the biovolume pools both.
tx <- taxa(taxon_id = "a", broad_group = "phytoplankton", scientific_name = "Microcystis aeruginosa")
tr <- suppressWarnings(get_traits(tx))
row <- rd[rd$`Genus + species name` == "Microcystis aeruginosa", ]
row_lt <- lt[lt$Taxa_Name == "Microcystis aeruginosa", ]
check("M. aeruginosa: cell biovolume, geometric mean of the rows of both sources",
      exp(mean(log(c(row$`Cell biovolume µm3`, row_lt$Cell_Biovolume)))), val(tr, "a", "cell_biovolume_um3"))
check("M. aeruginosa: cells per colony", row$`Number of cells per colony`, val(tr, "a", "cells_per_colony"))
check("M. aeruginosa: colonial", row$Colonial, val(tr, "a", "colonial"))
check("M. aeruginosa: potential microcystin production (French file)", row_lt$Microcystin,
      val(tr, "a", "microcystin_potential"))
check("M. aeruginosa: aerotopes (French file)", row_lt$Aerotope, val(tr, "a", "aerotopes"))

# 2. Asterionella formosa: geometric mean of its rows in both files.
tx <- taxa(taxon_id = "b", broad_group = "phytoplankton", scientific_name = "Asterionella formosa")
tr <- suppressWarnings(get_traits(tx))
rows <- rd[rd$Genus == "Asterionella" & rd$Species %in% "formosa" & !grepl("single cell|cyst", rd$`Genus + species name`, ignore.case = TRUE), ]
rows_lt <- lt[lt$Taxa_Name == "Asterionella formosa", ]
check(sprintf("A. formosa: biovolume, geometric mean of %d rows (Rimet and Druart) and %d (French file)", nrow(rows),
              nrow(rows_lt)),
      exp(mean(log(c(rows$`Cell biovolume µm3`, rows_lt$Cell_Biovolume)))), val(tr, "b", "cell_biovolume_um3"))
check("A. formosa: colonial, mean of the rows", mean(rows$Colonial), val(tr, "b", "colonial"))

# 3. Baetidae (family, invertebrates): mean of the profiles of its genera, each
#    one divided by its sum, for Centroptilum luteolum (no data of its own).
tx <- taxa(taxon_id = "c", broad_group = "macroinvertebrate", scientific_name = "Centroptilum luteolum")
tr <- suppressWarnings(get_traits(tx, traits = "max_body_size"))
g <- inv[inv$Family == "Baetidae", ]
sz <- sapply(c("Size tiny", "Size small", "Size medium", "Size large"), function(n) as.numeric(g[[n]]))
sz <- sz / rowSums(sz)
check(sprintf("Baetidae: maximum body size, mean of %d genera (%s)", nrow(g), paste(g$Genus, collapse = ", ")),
      colMeans(sz), val(tr, "c", "max_body_size", c("tiny", "small", "medium", "large")))

# 4. Chironomidae identified to family.
tx <- taxa(taxon_id = "d", broad_group = "macroinvertebrate", scientific_name = "Chironomidae")
tr <- suppressWarnings(get_traits(tx, traits = "voltinism"))
g <- inv[inv$Family == "Chironomidae", ]
vo <- sapply(c("Volti semi", "Volti uni", "Volti multi"), function(n) as.numeric(g[[n]]))
vo <- vo / rowSums(vo)
check(sprintf("Chironomidae: voltinism, mean of %d genera", nrow(g)), colMeans(vo),
      val(tr, "d", "voltinism", c("semivoltine", "univoltine", "multivoltine")))

# 5. Genus with several species: Staurastrum sp. = geometric mean of the means
#    of its species (each species with the same weight). Which rows of the
#    Excel file belong to each species is given by the taxonomy of the COL XR
#    (record_taxa: a synonymy, for instance, takes a row of another genus to
#    S. dejectum); the values are read from the Excel file by row number.
#    The records of the French file (lines) are pooled with them.
tx <- taxa(taxon_id = "e", broad_group = "phytoplankton", scientific_name = "Staurastrum sp.")
tr <- suppressWarnings(get_traits(tx, traits = "cell_biovolume_um3"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id %in% c("rimet_druart_2018", "laplace_treyture_2021") & rt$genus %in% "Staurastrum" &
           !is.na(rt$species), ]
n_row <- as.integer(sub("^.*:", "", rt$record_id))
bv <- ifelse(rt$source_id == "rimet_druart_2018", rd[[grep("^Cell biovolume", names(rd))]][n_row - 1L],
             lt$Cell_Biovolume[n_row - 1L])
by_sp <- tapply(log(bv), rt$species, mean)
check(sprintf("Staurastrum: biovolume, geometric mean of %d species (rows of both files)", length(by_sp)),
      exp(mean(by_sp)), val(tr, "e", "cell_biovolume_um3"))
check("Staurastrum: n_values = number of species", length(by_sp),
      as.data.frame(tr)$n_values[1])

# 6. Planktothrix sp.: aerotopes, mean of its species in the French file (each
#    species with the same weight; species of the genus as given by the COL XR).
tx <- taxa(taxon_id = "f", broad_group = "phytoplankton", scientific_name = "Planktothrix sp.")
tr <- suppressWarnings(get_traits(tx, traits = "aerotopes"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "laplace_treyture_2021" & rt$genus %in% "Planktothrix" & !is.na(rt$species), ]
line <- as.integer(sub("^.*:", "", rt$record_id))
by_sp <- tapply(lt$Aerotope[line - 1L], rt$species, mean)
check(sprintf("Planktothrix: aerotopes, mean of %d species (French file)", length(by_sp)), mean(by_sp),
      val(tr, "f", "aerotopes"))

# 7. Daphnia magna (no row of its own in LakePulse): feeding type of the genus
#    Daphnia, the mean of its species, one row per taxon (pelagic row first).
lp <- utils::read.table(file.path(db, "beisner_2021", "Functionaltraitsmatrix.csv"), sep = ";", header = TRUE,
                        check.names = FALSE, stringsAsFactors = FALSE, fileEncoding = "UTF-8-BOM")
dap <- lp[grepl("^Daphnia\\.[a-z]+$", lp[[1]]) & !grepl("\\.spp?\\.?$", lp[[1]]), ]
dap <- dap[order(dap$Sample != "Pelagic"), ]
dap <- dap[!duplicated(dap[[1]]), ]
tx <- taxa(taxon_id = "g", broad_group = "zooplankton", scientific_name = "Daphnia magna")
tr <- suppressWarnings(get_traits(tx, traits = "feeding_type_crustacean"))
check(sprintf("Daphnia: share of D-filtration among %d species (LakePulse)", nrow(dap)),
      mean(dap$feeding.type == "D-Filtration"), val(tr, "g", "feeding_type_crustacean", "d_filtration"))

# 8. Keratella cochlearis: trophi and foot of the genus Keratella (Obertegger and
#    Wallace 2023, Table S2).
tmp <- tempfile()
dir.create(tmp)
xl <- utils::unzip(file.path(db, "obertegger_wallace_2023", "water-15-01459-s001.zip"), exdir = tmp)
ow <- as.data.frame(readxl::read_excel(xl, sheet = "Supplementary Table S2", col_types = "text"))
ker <- ow[ow$genus %in% "Keratella", ]
tx <- taxa(taxon_id = "h", broad_group = "zooplankton", scientific_name = "Keratella cochlearis")
tr <- suppressWarnings(get_traits(tx, traits = c("trophi_type", "foot")))
check(sprintf("Keratella: trophi type %s (share 1)", ker$`trophi type`), 1, val(tr, "h", "trophi_type", ker$`trophi type`))
check("Keratella: foot (no = 0)", as.numeric(ker$foot == "yes"), val(tr, "h", "foot"))

# 9. Gammarus pulex: dispersal strategy of the genus Gammarus (DISPERSE), the
#    fuzzy codes divided by their sum.
ds <- as.data.frame(readxl::read_excel(file.path(db, "sarremejane_2020", "DISPERSE.xlsx"), sheet = "Data", skip = 2))
gam <- ds[ds$`Genus (if coded at this level)` %in% "Gammarus", paste0("dis", 1:4)]
gam <- as.numeric(unlist(gam))
tx <- taxa(taxon_id = "i", broad_group = "macroinvertebrate", scientific_name = "Gammarus pulex")
tr <- suppressWarnings(get_traits(tx, traits = "dispersal_strategy"))
check("Gammarus: dispersal strategy, codes divided by their sum (DISPERSE)", gam / sum(gam),
      val(tr, "i", "dispersal_strategy", c("aquatic_passive", "aquatic_active", "aerial_passive", "aerial_active")))

# 10. Squalius (FISHMORPH): a species, and the genus as the arithmetic mean of
#     its species for a ratio (oral gape position).
fm <- utils::read.table(file.path(db, "brosse_2021", "FISHMORPH_Database.csv"), sep = ";", header = TRUE,
                        check.names = FALSE, stringsAsFactors = FALSE, fileEncoding = "latin1", quote = "\"",
                        comment.char = "")
sq <- fm[fm$`Genus species` == "Squalius pyrenaicus", ]
tx <- taxa(taxon_id = c("j", "k"), broad_group = "fish", scientific_name = c("Squalius pyrenaicus", "Squalius sp."))
tr <- suppressWarnings(get_traits(tx, traits = c("max_body_length_cm", "oral_gape_position")))
check("Squalius pyrenaicus: maximum body length (FISHMORPH row)", sq$MBl, val(tr, "j", "max_body_length_cm"))
check("Squalius pyrenaicus: oral gape position (FISHMORPH row)", sq$OGp, val(tr, "j", "oral_gape_position"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "brosse_2021" & rt$genus %in% "Squalius" & !is.na(rt$species), ]
line <- as.integer(sub("^.*:", "", rt$record_id))
og <- fm$OGp[line - 1L]
by_sp <- tapply(og, rt$species, function(v) mean(v, na.rm = TRUE))
by_sp <- by_sp[!is.na(by_sp)]
check(sprintf("Squalius sp.: oral gape position, arithmetic mean of %d species", length(by_sp)), mean(by_sp),
      val(tr, "k", "oral_gape_position"))

# 11. Pelophylax perezi: AmphiBIO (maximum body size; foraging strata recorded,
#     each with the same weight) and Trochet et al. (2014) (snout-to-vent length
#     of the rows of the species in the COL XR).
ab <- utils::read.csv(utils::unzip(file.path(db, "oliveira_2017", "AmphiBIO_v1.zip"), files = "AmphiBIO_v1.csv",
                                   exdir = tmp, junkpaths = TRUE), stringsAsFactors = FALSE, fileEncoding = "CP1252")
pp <- ab[ab$Species == "Pelophylax perezi", ]
tx <- taxa(taxon_id = "l", broad_group = "amphibian", scientific_name = "Pelophylax perezi")
tr <- suppressWarnings(get_traits(tx, traits = c("body_size_max_mm", "foraging_stratum", "snout_vent_length_mm")))
check("Pelophylax perezi: maximum body size (AmphiBIO row)", pp$Body_size_mm, val(tr, "l", "body_size_max_mm"))
st <- c(pp$Fos, pp$Ter, pp$Aqu, pp$Arb)
st[is.na(st)] <- 0
check("Pelophylax perezi: foraging strata recorded, each with the same weight (AmphiBIO)", st / sum(st),
      val(tr, "l", "foraging_stratum", c("fossorial", "terrestrial", "aquatic", "arboreal")))
trw <- as.data.frame(readxl::read_excel(file.path(db, "trochet_2014", "oo_32985.xlsx"), sheet = "Feuil1",
                                        col_names = FALSE, col_types = "text", .name_repair = "minimal"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "trochet_2014" & rt$species %in% "Pelophylax perezi", ]
svl <- as.numeric(trw[[9]][as.integer(sub("^.*:", "", rt$record_id))])
check(sprintf("Pelophylax perezi: snout-to-vent length, geometric mean of %d rows (%s; Trochet et al.)", length(svl),
              paste(rt$original_name, collapse = ", ")),
      exp(mean(log(svl))), val(tr, "l", "snout_vent_length_mm"))
unlink(tmp, recursive = TRUE)

out <- do.call(rbind, res)
print(out, right = FALSE)
writeLines(c("# Independent check against the original files", "",
             paste0("Run on ", format(Sys.Date()), " with ", R.version.string,
                    " (script: dev/validation/check_values.R)."), "",
             "| Case | Expected (original file, by hand) | get_traits() | Equal |", "|---|---|---|---|",
             sprintf("| %s | %s | %s | %s |", out$case, out$expected, out$got, ifelse(out$ok, "yes", "NO"))),
           "dev/validation/results.md")
if (!all(out$ok)) quit(status = 1)

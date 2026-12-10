# Independent check of get_traits() against the original files of the sources.
#
# Reads the sources directly with readxl and base R (without the code of
# data-raw/ or of the package), computes some values by hand and compares them
# with get_traits(). Since version 0.3.0 the values of a taxon with records of
# its own are the means of those records, which are checked here; the values
# of the nodes above them are estimates of the hierarchical models, checked
# in check_model.R, so for those only the number of records is checked here. Run from the root of the package with BTRETS_DATABASES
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

# 3. Baetis rhodani (invertebrates, coded by genus): the profile of the row of
#    Baetis divided by its sum.
tx <- taxa(taxon_id = "c", broad_group = "macroinvertebrate", scientific_name = "Baetis rhodani")
tr <- suppressWarnings(get_traits(tx, traits = "max_body_size"))
g <- inv[inv$Genus %in% "Baetis", ]
sz <- sapply(c("Size tiny", "Size small", "Size medium", "Size large"), function(n) as.numeric(g[[n]]))
check("Baetis: maximum body size, codes of its row divided by their sum", sz / sum(sz),
      val(tr, "c", "max_body_size", c("tiny", "small", "medium", "large")))

# 4. Chironomidae identified to family: a model estimate, whose records are
#    the rows of its genera with codes of voltinism and whose modalities sum
#    to 1.
tx <- taxa(taxon_id = "d", broad_group = "macroinvertebrate", scientific_name = "Chironomidae")
tr <- suppressWarnings(get_traits(tx, traits = "voltinism"))
g <- inv[inv$Family == "Chironomidae", ]
vo <- sapply(c("Volti semi", "Volti uni", "Volti multi"), function(n) as.numeric(g[[n]]))
check("Chironomidae: voltinism, records = genera with codes", sum(rowSums(vo, na.rm = TRUE) > 0),
      unique(as.data.frame(tr)$n_records[as.data.frame(tr)$trait == "voltinism"]))
check("Chironomidae: voltinism, modalities sum to 1", 1,
      sum(val(tr, "d", "voltinism", c("semivoltine", "univoltine", "multivoltine"))))

# 5. Genus with several species: Staurastrum. Which rows of the Excel file
#    belong to each species is given by the taxonomy of the COL XR
#    (record_taxa: a synonymy, for instance, takes a row of another genus to
#    S. dejectum); the values are read from the Excel file by row number, and
#    the records of the French file (lines) are pooled with them. The species
#    with most rows keeps the geometric mean of its rows; the genus (a model
#    estimate) has as records all the rows of the genus with a biovolume.
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id %in% c("rimet_druart_2018", "laplace_treyture_2021") & rt$genus %in% "Staurastrum", ]
n_row <- as.integer(sub("^.*:", "", rt$record_id))
bv <- ifelse(rt$source_id == "rimet_druart_2018", rd[[grep("^Cell biovolume", names(rd))]][n_row - 1L],
             lt$Cell_Biovolume[n_row - 1L])
sp_rows <- table(rt$species[!is.na(bv)])
top <- names(sp_rows)[which.max(sp_rows)]
tx <- taxa(taxon_id = c("e", "e2"), broad_group = "phytoplankton", scientific_name = c("Staurastrum sp.", top))
tr <- suppressWarnings(get_traits(tx, traits = "cell_biovolume_um3"))
check(sprintf("%s: biovolume, geometric mean of its %d rows (both files)", top, max(sp_rows)),
      exp(mean(log(bv[rt$species %in% top & !is.na(bv)]))), val(tr, "e2", "cell_biovolume_um3"))
d <- as.data.frame(tr)
check("Staurastrum: records = rows of the genus with a biovolume (both files)", sum(!is.na(bv)),
      d$n_records[d$taxon_id == "e"])

# 6. Planktothrix agardhii: aerotopes, mean of its rows in the French file
#    (rows of the species as given by the COL XR).
tx <- taxa(taxon_id = "f", broad_group = "phytoplankton", scientific_name = "Planktothrix agardhii")
tr <- suppressWarnings(get_traits(tx, traits = "aerotopes"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "laplace_treyture_2021" & rt$species %in% "Planktothrix agardhii", ]
line <- as.integer(sub("^.*:", "", rt$record_id))
check(sprintf("Planktothrix agardhii: aerotopes, mean of its %d rows (French file)", length(line)),
      mean(lt$Aerotope[line - 1L]), val(tr, "f", "aerotopes"))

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

# 10. Squalius (FISHMORPH): a species, and the number of records of the genus
#     for a ratio (oral gape position).
fm <- utils::read.table(file.path(db, "brosse_2021", "FISHMORPH_Database.csv"), sep = ";", header = TRUE,
                        check.names = FALSE, stringsAsFactors = FALSE, fileEncoding = "latin1", quote = "\"",
                        comment.char = "")
sq <- fm[fm$`Genus species` == "Squalius pyrenaicus", ]
tx <- taxa(taxon_id = c("j", "k"), broad_group = "fish", scientific_name = c("Squalius pyrenaicus", "Squalius sp."))
tr <- suppressWarnings(get_traits(tx, traits = "oral_gape_position"))
check("Squalius pyrenaicus: oral gape position (FISHMORPH row)", sq$OGp, val(tr, "j", "oral_gape_position"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "brosse_2021" & rt$genus %in% "Squalius", ]
line <- as.integer(sub("^.*:", "", rt$record_id))
d <- as.data.frame(tr)
check("Squalius: oral gape position, records = rows of the genus with a value (FISHMORPH)",
      sum(!is.na(fm$OGp[line - 1L])), d$n_records[d$taxon_id == "k"])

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

# 12. FishBase (Froese and Pauly 2026): species with records of their own. The
#     records of each species are those that the COL XR places in it
#     (record_taxa); their identifiers give the table and the key of the row.
fb <- function(table) {
  utils::read.csv(file.path(db, "froese_pauly_2026", paste0(table, ".csv")), stringsAsFactors = FALSE,
                  na.strings = "", check.names = FALSE, fileEncoding = "UTF-8", colClasses = "character")
}
fsp <- fb("species")
feco <- fb("ecology")
frep <- fb("reproduc")
fmat <- fb("maturity")
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "froese_pauly_2026", ]
rows_of <- function(species, table, d, key) {
  id <- rt$record_id[rt$species %in% species & grepl(paste0(":", table, ":"), rt$record_id, fixed = TRUE)]
  d[match(sub("^.*:", "", id), d[[key]]), , drop = FALSE]
}
yes <- function(x) as.numeric(x %in% c("-1", "1", "TRUE"))
tx <- taxa(taxon_id = c("m", "n", "o"), broad_group = "fish",
           scientific_name = c("Squalius pyrenaicus", "Anguilla anguilla", "Barbus barbus"))
tr <- suppressWarnings(get_traits(tx, traits = c("max_body_length_cm", "salinity_habitat", "trophic_level")))
r <- rows_of("Squalius pyrenaicus", "species", fsp, "SpecCode")
check(sprintf("Squalius pyrenaicus: maximum length, geometric mean of %d FishBase row(s)", nrow(r)),
      exp(mean(log(as.numeric(r$Length)))), val(tr, "m", "max_body_length_cm"))
r <- rows_of("Anguilla anguilla", "species", fsp, "SpecCode")
p <- cbind(yes(r$Fresh), yes(r$Brack), yes(r$Saltwater))
check("Anguilla anguilla: salinity of the habitat, flags of FishBase divided by their sum",
      colMeans(p / rowSums(p)), val(tr, "n", "salinity_habitat", c("freshwater", "brackish", "marine")))
r <- rows_of("Barbus barbus", "ecology", feco, "StockCode")
tl <- ifelse(is.na(r$DietTroph), as.numeric(r$FoodTroph), as.numeric(r$DietTroph))
check(sprintf("Barbus barbus: trophic level, mean of %d stock(s) (diet, or else food items)", sum(!is.na(tl))),
      mean(tl, na.rm = TRUE), val(tr, "o", "trophic_level"))
# The species with most studies of length at first maturity, and one with
# parental care.
lm_rows <- rt$species[grepl(":maturity:", rt$record_id, fixed = TRUE)]
lm_rows <- lm_rows[!is.na(lm_rows)]
lm_ok <- vapply(split(rt$record_id[grepl(":maturity:", rt$record_id, fixed = TRUE) & !is.na(rt$species)],
                      lm_rows), function(id) {
  v <- as.numeric(fmat$Lm[match(sub("^.*:", "", id), fmat$autoctr)])
  sum(!is.na(v) & v > 0)
}, numeric(1))
top <- names(lm_ok)[which.max(lm_ok)]
care_sp <- unique(rt$species[rt$record_id %in% paste0("froese_pauly_2026:reproduc:",
                                                       frep$StockCode[frep$ParentalCare %in% "maternal"])])
care_sp <- sort(care_sp[!is.na(care_sp)])[1]
tx <- taxa(taxon_id = c("p", "q"), broad_group = "fish", scientific_name = c(top, care_sp))
tr <- suppressWarnings(get_traits(tx, traits = c("length_at_maturity_cm", "parental_care", "parental_care_provider")))
r <- rows_of(top, "maturity", fmat, "autoctr")
lm <- as.numeric(r$Lm)
lm <- lm[!is.na(lm) & lm > 0]
d <- as.data.frame(tr)
check(sprintf("%s: length at first maturity, geometric mean of %d studies", top, length(lm)), exp(mean(log(lm))),
      val(tr, "p", "length_at_maturity_cm"))
check(sprintf("%s: length at first maturity, records = studies", top), length(lm),
      d$n_records[d$taxon_id == "p" & d$trait == "length_at_maturity_cm"])
r <- rows_of(care_sp, "reproduc", frep, "StockCode")
pc <- r$ParentalCare[!is.na(r$ParentalCare)]
check(sprintf("%s: parental care, share of %d stock(s) with a caring parent", care_sp, length(pc)),
      mean(pc != "none"), val(tr, "q", "parental_care"))
check(sprintf("%s: parent that cares, share of the female", care_sp), mean(pc[pc != "none"] == "maternal"),
      val(tr, "q", "parental_care_provider", "maternal"))

out <- do.call(rbind, res)
print(out, right = FALSE)
writeLines(c("# Independent check against the original files", "",
             paste0("Run on ", format(Sys.Date()), " with ", R.version.string,
                    " (script: dev/validation/check_values.R)."), "",
             "| Case | Expected (original file, by hand) | get_traits() | Equal |", "|---|---|---|---|",
             sprintf("| %s | %s | %s | %s |", out$case, out$expected, out$got, ifelse(out$ok, "yes", "NO"))),
           "dev/validation/results.md")
if (!all(out$ok)) quit(status = 1)

# Records of the life-history traits of European amphibians (Trochet et al. 2014)
#
# Builds, in data-raw/derived, records_trochet_2014.csv, names_trochet_2014.csv
# and trochet_amphibians_log.md (see data-raw/source_helpers.R) from
# Supplementary material 1 of the article (Zenodo 10.3897/BDJ.2.e4123.suppl1,
# CC BY 4.0), read from the folder of BTRETS_DATABASES (see data-raw/sources.R).
#
# One record per species (86). "DD" (data deficient) is a missing value. Used:
# the values of the adults (the columns that do not separate the sexes), the
# eggs and larvae, the clutch, parental care, the diets of juveniles and adults
# and the modes of displacement. Not used: the values by sex, limb and finger
# measures, coloration, activity, survival rates, mating systems, metabolism,
# defence, communication, territoriality, dispersal and migration distances
# (few species), habitat, topography, distribution and threats.
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/trochet_amphibians.R
# Packages used only here: readxl.

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "trochet_2014"
path <- source_files(source_id)
sheet <- "Feuil1"
raw <- as.data.frame(readxl::read_excel(path, sheet = sheet, col_names = FALSE, col_types = "text",
                                        .name_repair = "minimal"))
header <- unname(trimws(unlist(raw[4, ])))
d <- raw[-(1:4), , drop = FALSE]
excel_row <- seq_len(nrow(d)) + 4L
rs <- record_set(source_id)
log_lines <- c("# Records of the European amphibians of Trochet et al. (2014)", "",
               paste0("Built by `data-raw/trochet_amphibians.R` on ", format(Sys.Date()), " (", R.version.string,
                      ") from `", basename(path), "`, sheet \"", sheet, "\": ", nrow(d), " species."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

# Columns used, by position, with the name of row 4 of the sheet.
col <- function(j, name) {
  if (!identical(header[j], name)) stop("Column ", j, " is \"", header[j], "\", not \"", name, "\"")
  x <- trimws(d[[j]])
  x[x == "DD"] <- NA
  v <- suppressWarnings(as.numeric(x))
  bad <- !is.na(x) & is.na(v)
  if (any(bad)) stop("Values that are not numbers in column ", j, ": ", paste(unique(x[bad]), collapse = ", "))
  v
}
if (!identical(header[1], "Species") || nrow(d) != 86L) stop("Expected 86 species")
name <- trimws(d[[1]])
if (any(!grepl("^[A-Z][a-z]+ [a-z]+$", name)) || anyDuplicated(name)) stop("Unexpected species names")
say("## Records: %d species", nrow(d))
say("")
say("- Hints for the COL XR: phylum Chordata, class Amphibia")
say("")
record_id <- sprintf("%s:%03d", source_id, excel_row)
names_tab <- names_table(record_id, source_id, original_name = name, query = name, level = "species",
                         broad_group = "amphibian", hint_phylum = "Chordata", hint_class = "Amphibia")

say("## Traits")
say("")
add_values(rs, "sexual_dimorphism", record_id, col(2, "Presence of sexual dimorphism"), type = "binary")
add_values(rs, "explosive_breeding", record_id, col(69, "Explosive or prolonged"), type = "binary")
add_values(rs, "parental_care", record_id, col(70, "Presence of parental care"), type = "binary")
say("- sexual_dimorphism (column 2), explosive_breeding (column 69, \"Explosive or prolonged\": 1 explosive, 0 prolonged), parental_care (column 70)")
cont <- list(body_mass_g = c(5, "Adult body mass"), snout_vent_length_mm = c(9, "Adult snout-to-vent length"),
             total_length_mm = c(12, "Adult total length"), age_at_maturity_y = c(45, "Adult sexual maturity"),
             size_at_metamorphosis_mm = c(54, "Metamorphosis size"), clutch_size_n = c(55, "Number of eggs or offspring"),
             egg_diameter_mm = c(56, "Egg diameter"))
for (t in names(cont)) {
  x <- col(as.integer(cont[[t]][1]), cont[[t]][2])
  if (any(x <= 0, na.rm = TRUE)) stop("Non-positive values of ", t)
  add_values(rs, t, record_id, x)
  say("- %s (column %s, \"%s\"): %d records", t, cont[[t]][1], cont[[t]][2], sum(!is.na(x)))
}
# The values of the adults are the means of males and females where both are given.
for (p in list(c(9, 7, 8), c(12, 10, 11), c(5, 3, 4), c(45, 43, 44))) {
  a <- col(p[1], header[p[1]])
  mf <- (col(p[2], header[p[2]]) + col(p[3], header[p[3]])) / 2
  both <- !is.na(mf) & !is.na(a)
  say("  (%s: equal to the mean of males and females in %d of the %d species with both sexes)", header[p[1]],
      sum(abs(a[both] - mf[both]) <= 1e-6 * mf[both]), sum(both))
}

profile <- function(trait, cols) {
  m <- rs$mods[rs$mods$trait == trait, ]
  x <- vapply(seq_along(cols), function(i) col(cols[i], sub("^Food of (juveniles|adults): ", "", m$source_column[i])),
              numeric(nrow(d)))
  colnames(x) <- m$modality
  if (any(!x %in% c(0, 1, NA))) stop("Values other than 0 and 1 in ", trait)
  res <- add_profile(rs, trait, record_id, x, na_as_zero = FALSE)
  say("- %s (columns %d-%d): %d records%s", trait, min(cols), max(cols), res$kept,
      paste0(if (res$partial) sprintf("; %d species with some modalities missing, no record", res$partial) else "",
             if (res$all_zero) sprintf("; %d species with all modalities 0, no record", res$all_zero) else ""))
}
profile("egg_laying_mode", 51:53)
profile("oviposition_site", 59:68)
profile("diet_juvenile", 77:82)
profile("diet_adult", 83:88)
profile("locomotion_mode", 106:111)

write_source(rs, names_tab, log_lines, "trochet_amphibians_log.md")

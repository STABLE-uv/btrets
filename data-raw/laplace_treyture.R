# Records of the phytoplankton trait data set of French water bodies
# (Laplace-Treyture et al. 2021)
#
# Builds, in data-raw/derived, records_laplace_treyture_2021.csv,
# names_laplace_treyture_2021.csv and laplace_treyture_log.md (see
# data-raw/source_helpers.R) from the original file (Recherche Data Gouv
# 10.15454/GJGIAH, version 2.0, etalab 2.0), read from the folder of
# BTRETS_DATABASES (see data-raw/sources.R).
#
# One record per row (taxon) of the file: species, or genus for the taxa
# identified to genus; varieties, forms and subspecies are records of their
# species. Not used: the phytoplankton group (a grouping of taxa, not a trait),
# the carbon content (computed from the biovolume with conversion factors, as
# the conversions of bmassa), the numbers of plastids and protuberances (given
# as censored classes such as ">2") and the tolerances (free text).
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/laplace_treyture.R

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "laplace_treyture_2021"
path <- source_files(source_id)
# Semicolon-separated, "." as decimal mark, "#NA" for missing values (UTF-8).
d <- utils::read.csv2(path, na.strings = "#NA", dec = ".", stringsAsFactors = FALSE,
                      check.names = FALSE, encoding = "UTF-8")
file_line <- seq_len(nrow(d)) + 1L # line 1 holds the column names
rs <- record_set(source_id)
log_lines <- c("# Records of Laplace-Treyture et al. (2021)", "",
               paste0("Built by `data-raw/laplace_treyture.R` on ", format(Sys.Date()), " (",
                      R.version.string, ") from `", basename(path), "`: ", nrow(d), " rows."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

expected <- c("Taxa_Name", "Author", "Phytobs_Taxa_Code", "Phytoplankton_Group", "Phylum", "Class", "Order",
              "Family", "Genus", "Species", "Life_Form", "Life_Form2", "Phytobs_Cell_Form", "Phytobs_Ind_Form",
              "Min_Width", "Max_Width", "Min_Length", "max_Lenght", "Cell_Biovolume", "Ind_Biovolume", "Carbon",
              "Min_Size_Ind", "Max_Size_Ind", "Ignatiades_Size_Class", "Motility", "Flagellum", "Nb_Flagellum",
              "Aerotope", "Contractile_Vacuole", "Mucilage", "Akinete", "Heterocyte", "Cyst", "Plast", "Nb_Plast",
              "Sheath", "Tractus", "Siciliceous_Skeleton", "Lorica", "Plate", "Scale", "Ornamentation",
              "Protuberance", "Protuberance_Type", "Protuberance_Size", "Nb_Protuberance", "Chlo_B", "Chlo_C",
              "Xanthophyll", "Phycobilin", "Toxin", "Microcystin", "Anatoxin-a", "Anatoxin-a(S)",
              "Cylindrospermopsin", "Saxitoxin", "BMAA", "Nutrition", "Reproduction", "Water_Type",
              "Water_Trophy", "Tolerance", "Reynolds_Group")
if (!identical(names(d), expected)) {
  stop("Unexpected columns:\n", paste(setdiff(union(names(d), expected), intersect(names(d), expected)),
                                      collapse = ", "))
}
if (nrow(d) != 636L) stop("Expected 636 taxa, found ", nrow(d))
if (anyDuplicated(d$Taxa_Name)) stop("Duplicated taxa")

# Names ---------------------------------------------------------------------------------
# The name is taken from Taxa_Name (first word: genus; first two words: species
# when the column Species has a name), checked against the columns Genus and
# Species without regard to case (one row has "WIllea" in those columns).
blank <- function(x) is.na(x) | trimws(x) == ""
words <- strsplit(trimws(d$Taxa_Name), " +")
genus <- vapply(words, `[`, "", 1L)
binomial <- ifelse(blank(d$Species), NA_character_, vapply(words, function(w) paste(w[1:2], collapse = " "), ""))
bad <- tolower(genus) != tolower(trimws(d$Genus)) |
  (!is.na(binomial) & tolower(binomial) != tolower(trimws(d$Species)))
if (any(bad)) stop("Taxa_Name differs from Genus or Species: ", paste(d$Taxa_Name[bad], collapse = ", "))
case <- genus != trimws(d$Genus)
if (any(!grepl("^[A-Z][a-zà-ÿ-]+$", genus))) stop("Unexpected genus names")
if (any(!is.na(binomial) & !grepl("^[A-Z][a-zà-ÿ-]+ [a-zà-ÿ-]+$", binomial))) {
  stop("Unexpected species names")
}
level <- ifelse(is.na(binomial), "genus", "species")
query <- translit(ifelse(level == "species", binomial, genus))
changed <- query != ifelse(level == "species", binomial, genus)
title <- function(x) ifelse(is.na(x), NA_character_, paste0(substr(x, 1, 1), tolower(substring(x, 2))))
infra <- level == "species" & d$Taxa_Name != binomial
say("## Records: %d", nrow(d))
say("")
say("- Species: %d (of them %d varieties, forms or subspecies, records of their species)",
    sum(level == "species"), sum(infra))
say("- Genus (taxa identified to genus): %d", sum(level == "genus"))
if (any(case)) say("- Genus written otherwise in the column Genus (name taken from Taxa_Name): %s",
                   paste(sprintf("%s (%s)", d$Taxa_Name[case], d$Genus[case]), collapse = "; "))
say("- Names with diacritics, looked up without them: %s",
    paste(sprintf("%s -> %s", ifelse(level == "species", binomial, genus)[changed], query[changed]),
          collapse = "; "))
say("- Hints for the COL XR: class (written in capitals in the source), order and family; the phyla of the source (such as BACILLARIOPHYTA, MIOZOA) are not used, as they do not follow the COL XR.")
say("")

record_id <- sprintf("%s:%04d", source_id, file_line)
names_tab <- names_table(record_id, source_id, original_name = translit(d$Taxa_Name), query = query,
                         level = level, broad_group = "phytoplankton", hint_class = title(d$Class),
                         hint_order = d$Order, hint_family = d$Family)

# Traits --------------------------------------------------------------------------------
say("## Traits")
say("")
code_of <- function(trait, x) {
  m <- rs$mods[rs$mods$trait == trait, ]
  code <- m$modality[match(trimws(x), m$source_column)]
  bad <- !is.na(x) & is.na(code)
  if (any(bad)) stop("Values of ", trait, " not in data-raw/modalities.csv: ", paste(unique(x[bad]), collapse = ", "))
  code
}
categ <- c(life_form = "Life_Form", life_form_secondary = "Life_Form2", cell_form_phytobs = "Phytobs_Cell_Form",
           individual_form_phytobs = "Phytobs_Ind_Form", size_class_min_sieburth = "Min_Size_Ind",
           size_class_max_sieburth = "Max_Size_Ind", size_class_ignatiades = "Ignatiades_Size_Class",
           protuberance_type = "Protuberance_Type", protuberance_size = "Protuberance_Size",
           trophic_mode = "Nutrition", water_type = "Water_Type", trophic_state_preference = "Water_Trophy",
           functional_group_padisak = "Reynolds_Group")
for (t in names(categ)) {
  code <- code_of(t, d[[categ[[t]]]])
  add_category(rs, t, record_id, code)
  say("- %s (column %s): %d records", t, categ[[t]], sum(!is.na(code)))
}

cont <- c(cell_width_min_um = "Min_Width", cell_width_max_um = "Max_Width", cell_length_min_um = "Min_Length",
          cell_length_max_um = "max_Lenght", cell_biovolume_um3 = "Cell_Biovolume",
          individual_biovolume_um3 = "Ind_Biovolume", flagella_number = "Nb_Flagellum")
for (t in names(cont)) {
  x <- as.numeric(d[[cont[[t]]]])
  if (t != "flagella_number" && any(x <= 0, na.rm = TRUE)) stop("Non-positive values of ", t)
  add_values(rs, t, record_id, x)
  say("- %s (column %s): %d records", t, cont[[t]], sum(!is.na(x)))
}
inv <- which(d$Min_Width > d$Max_Width)
if (length(inv)) say("  (minimum width above the maximum, kept as given: %s)",
                     paste(sprintf("%s, %g > %g", d$Taxa_Name[inv], d$Min_Width[inv], d$Max_Width[inv]), collapse = "; "))
inv <- which(d$Min_Length > d$max_Lenght)
if (length(inv)) say("  (minimum length above the maximum, kept as given: %s)", paste(d$Taxa_Name[inv], collapse = "; "))

bin <- c(motile_or_buoyant = "Motility", flagellate = "Flagellum", aerotopes = "Aerotope",
         contractile_vacuoles = "Contractile_Vacuole", mucilage = "Mucilage", akinetes = "Akinete",
         heterocytes = "Heterocyte", cysts = "Cyst", plastids = "Plast", sheath = "Sheath", tractus = "Tractus",
         siliceous_skeleton = "Siciliceous_Skeleton", lorica = "Lorica", external_plates = "Plate", scales = "Scale",
         ornamentation = "Ornamentation", protuberances = "Protuberance", chlorophyll_b = "Chlo_B",
         chlorophyll_c = "Chlo_C", xanthophylls = "Xanthophyll", phycobilins = "Phycobilin", toxin_potential = "Toxin",
         microcystin_potential = "Microcystin", anatoxin_a_potential = "Anatoxin-a",
         anatoxin_a_s_potential = "Anatoxin-a(S)", cylindrospermopsin_potential = "Cylindrospermopsin",
         saxitoxin_potential = "Saxitoxin", bmaa_potential = "BMAA")
for (t in names(bin)) {
  x <- as.numeric(d[[bin[[t]]]])
  add_values(rs, t, record_id, x, type = "binary")
}
say("- Binary traits (0 or 1; columns %s): %d records each", paste(bin, collapse = ", "), nrow(d))
# Consistency of the number of flagella with their presence.
if (any((d$Nb_Flagellum > 0) != (d$Flagellum == 1))) stop("Number of flagella inconsistent with Flagellum")

# Reproduction: "Asexual...", "Sexual..." or "Sexual and asexual".
r <- trimws(d$Reproduction)
both <- r == "Sexual and asexual"
repro <- cbind(asexual = as.numeric(startsWith(r, "Asexual") | both),
               sexual = as.numeric(startsWith(r, "Sexual")))
repro[is.na(r), ] <- NA
if (any(rowSums(repro, na.rm = TRUE) == 0 & !is.na(r))) stop("Unexpected reproduction modes: ",
                                                             paste(unique(r[rowSums(repro) == 0]), collapse = ", "))
add_profile(rs, "reproduction_mode", record_id, repro)
say("- reproduction_mode (column Reproduction): %d records; asexual %d, sexual %d, both %d",
    sum(!is.na(r)), sum(repro[, 1] == 1 & repro[, 2] == 0, na.rm = TRUE),
    sum(repro[, 1] == 0 & repro[, 2] == 1, na.rm = TRUE), sum(both, na.rm = TRUE))
say("")
say("Not used: Phytoplankton_Group, Carbon, Nb_Plast, Nb_Protuberance, Tolerance, Phytobs_Taxa_Code and Author.")

write_source(rs, names_tab, log_lines, "laplace_treyture_log.md")

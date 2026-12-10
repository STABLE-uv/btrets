# Records of FishBase (Froese & Pauly 2026, release 06/2026)
#
# Builds, in data-raw/derived, records_froese_pauly_2026.csv,
# names_froese_pauly_2026.csv and fishbase_log.md (see data-raw/source_helpers.R)
# from the tables of the release v26.06 written by data-raw/download_fishbase.R
# (CSV files in the folder froese_pauly_2026 of BTRETS_DATABASES; licence
# CC BY-NC 4.0).
#
# Scope: the species of FishBase that live in fresh or brackish waters (field
# Fresh or Brack set); species known only from marine waters are left out.
# Only values observed for each species are used: values that FishBase
# estimates from relatives or from empirical equations (table estimate, growth
# parameters derived from Lmax, tmax or Lm), values it marks as doubtful or
# presumed, and uncertain categories ("anadromous?") are left out.
#
# Records:
#   species   one record per species: maximum length, maximum weight, maximum
#             age in the wild, salinity of the waters, position in the water
#             column, migration, body shape
#   ecology   one record per stock (StockCode): trophic level from the diet composition
#             (DietTroph) or, without it, from the food items (FoodTroph);
#             feeding type
#   reproduc  one record per stock (StockCode): reproductive guilds, parental care,
#             fertilization
#   maturity  one record per study: length and age at first maturity
#   popgrowth one record per study: growth coefficient K of von Bertalanffy
#   fecundity one record per study: maximum absolute fecundity
# The maximum length replaces the one of FISHMORPH, which comes from an
# earlier version of FishBase (2020). Lengths of any type (standard, total,
# fork, not given) are pooled, as in FISHMORPH; disc widths and other
# measures are left out.
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/fishbase.R

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "froese_pauly_2026"
paths <- source_files(source_id)
rs <- record_set(source_id)
log_lines <- c("# Records of FishBase (Froese & Pauly 2026, release 06/2026)", "",
               paste0("Built by `data-raw/fishbase.R` on ", format(Sys.Date()), " (", R.version.string,
                      ") from the tables of FishBase written by `data-raw/download_fishbase.R`."), "")
# Notes of category() go after the line of their trait, the next one logged.
pending <- character()
say <- function(...) {
  log_lines <<- c(log_lines, sprintf(...), pending)
  pending <<- character()
}

read_fb <- function(table, columns) {
  p <- paths[[paste0(source_id, "/", table, ".csv")]]
  d <- utils::read.csv(p, stringsAsFactors = FALSE, na.strings = "", check.names = FALSE,
                       fileEncoding = "UTF-8", colClasses = "character")
  # The species code is SpecCode or Speccode, depending on the table.
  names(d)[tolower(names(d)) == "speccode"] <- "SpecCode"
  miss <- setdiff(columns, names(d))
  if (length(miss)) stop("Columns not found in ", table, ": ", paste(miss, collapse = ", "))
  for (j in columns) d[[j]] <- trimws(d[[j]])
  say("- `%s.csv`: %d rows", table, nrow(d))
  d
}

# Yes/no fields: 1 (or -1, TRUE) is yes and 0 (FALSE) is no.
flag <- function(x, what) {
  out <- rep(NA_real_, length(x))
  out[x %in% c("-1", "1", "TRUE")] <- 1
  out[x %in% c("0", "FALSE")] <- 0
  bad <- !is.na(x) & is.na(out)
  if (any(bad)) stop("Unexpected values in ", what, ": ", paste(unique(x[bad]), collapse = ", "))
  out
}

# Positive numbers; 0 and negative values are not measurements and are left
# out (counted in the log).
positive <- function(x, what) {
  v <- suppressWarnings(as.numeric(x))
  bad <- !is.na(x) & is.na(v)
  if (any(bad)) stop("Values that are not numbers in ", what, ": ", paste(utils::head(unique(x[bad])), collapse = ", "))
  nonpos <- !is.na(v) & v <= 0
  if (any(nonpos)) say("  - %s: %d values of 0 or less left out", what, sum(nonpos))
  v[nonpos] <- NA
  v
}

# Categories through the column source_column of data-raw/modalities.csv;
# the values in `missing` are no value (counted in the log).
category <- function(trait, x, missing = character()) {
  m <- rs$mods[rs$mods$trait == trait, ]
  gone <- x %in% missing
  if (any(gone)) pending <<- c(pending, sprintf("  - left out: %s", tab_counts(x[gone])))
  x[gone] <- NA
  code <- m$modality[match(x, m$source_column)]
  bad <- !is.na(x) & is.na(code)
  if (any(bad)) stop("Values of ", trait, " not in data-raw/modalities.csv: ",
                     paste(unique(x[bad]), collapse = " | "))
  code
}

tab_counts <- function(x) {
  t <- sort(table(x, useNA = "ifany"), decreasing = TRUE)
  n <- names(t)
  n[is.na(n)] <- "none given"
  paste(sprintf("%s %d", n, as.integer(t)), collapse = "; ")
}

species_count <- function(code, x) length(unique(code[!is.na(x)]))

say("## Tables")
say("")
sp <- read_fb("species", c("SpecCode", "Genus", "Species", "FamCode", "Fresh", "Brack", "Saltwater", "DemersPelag",
                           "AnaCat", "BodyShapeI", "Length", "LTypeMaxM", "Weight", "LongevityWild"))
fam <- read_fb("families", c("FamCode", "Family", "Order"))
eco <- read_fb("ecology", c("StockCode", "SpecCode", "DietTroph", "FoodTroph", "FoodRemark", "FeedingType"))
rep <- read_fb("reproduc", c("StockCode", "SpecCode", "RepGuild1", "RepGuild2", "ParentalCare", "Fertilization"))
mat <- read_fb("maturity", c("autoctr", "SpecCode", "Lm", "Type1", "tm", "Comment"))
gro <- read_fb("popgrowth", c("AutoCtr", "SpecCode", "K", "Auxim", "Data"))
fec <- read_fb("fecundity", c("autoctr", "SpecCode", "FecundityMax"))
if (anyDuplicated(sp$SpecCode) || anyDuplicated(fam$FamCode) || anyDuplicated(eco$StockCode) ||
    anyDuplicated(rep$StockCode) || anyDuplicated(mat$autoctr) || anyDuplicated(gro$AutoCtr) ||
    anyDuplicated(fec$autoctr)) stop("Duplicated keys in the tables of FishBase")

# Species in scope ----------------------------------------------------------

fresh <- flag(sp$Fresh, "Fresh")
brack <- flag(sp$Brack, "Brack")
marine <- flag(sp$Saltwater, "Saltwater")
in_scope <- fresh %in% 1 | brack %in% 1
name <- paste(sp$Genus, sp$Species)
binomial <- grepl("^[A-Z][a-z]+ [a-z][a-z-]*$", name)
say("")
say("## Species")
say("")
say("- In FishBase: %d; in fresh or brackish waters: %d (only fresh %d, fresh and brackish %d, only brackish %d; also marine %d)",
    nrow(sp), sum(in_scope), sum(fresh %in% 1 & !brack %in% 1), sum(fresh %in% 1 & brack %in% 1),
    sum(!fresh %in% 1 & brack %in% 1), sum(in_scope & marine %in% 1))
if (any(in_scope & !binomial)) {
  say("- Left out, names that are not binomials: %d (%s)", sum(in_scope & !binomial),
      paste(utils::head(name[in_scope & !binomial], 20), collapse = "; "))
}
keep <- in_scope & binomial
sp <- sp[keep, ]
name <- name[keep]
fresh <- fresh[keep]
brack <- brack[keep]
marine <- marine[keep]
if (anyDuplicated(name)) stop("Two species codes for the same name: ", paste(name[duplicated(name)], collapse = ", "))
fi <- match(sp$FamCode, fam$FamCode)
if (anyNA(fi)) stop("Species without family: ", paste(name[is.na(fi)], collapse = ", "))
say("- Kept: %d species of %d families and %d orders", nrow(sp), length(unique(fam$Family[fi])),
    length(unique(fam$Order[fi])))
say("- Hints for the COL XR: phylum Chordata, order and family (FishBase)")
say("")

# Records of a table: those of species in scope, by the species code.
species_rows <- function(d, table, key) {
  i <- match(d$SpecCode, sp$SpecCode)
  ok <- !is.na(i)
  say("- `%s`: %d rows of %d species in scope", table, sum(ok), length(unique(i[ok])))
  list(d = d[ok, , drop = FALSE], i = i[ok], record_id = sprintf("%s:%s:%s", source_id, table, d[[key]][ok]))
}
names_parts <- list()
add_names <- function(record_id, i) {
  names_parts[[length(names_parts) + 1L]] <<- names_table(
    record_id, source_id, original_name = name[i], query = name[i], level = "species",
    broad_group = "fish", hint_phylum = "Chordata", hint_order = fam$Order[fi[i]],
    hint_family = fam$Family[fi[i]])
}

say("## Traits")
say("")

# Species table: one record per species --------------------------------------

rid <- sprintf("%s:species:%s", source_id, sp$SpecCode)
add_names(rid, seq_len(nrow(sp)))

ltype <- toupper(sp$LTypeMaxM)
x <- positive(sp$Length, "Length")
other_measure <- !is.na(x) & ltype %in% c("WD", "OT", "DL")
x[other_measure] <- NA
add_values(rs, "max_body_length_cm", rid, x)
say("- max_body_length_cm (species, Length): %d records; length type %s; left out, disc widths and other measures %d",
    sum(!is.na(x)), tab_counts(ltype[!is.na(x)]), sum(other_measure))
x <- positive(sp$Weight, "Weight")
add_values(rs, "body_mass_max_g", rid, x)
say("- body_mass_max_g (species, Weight): %d records", sum(!is.na(x)))
x <- positive(sp$LongevityWild, "LongevityWild")
add_values(rs, "longevity_max_y", rid, x)
say("- longevity_max_y (species, LongevityWild): %d records", sum(!is.na(x)))

sal <- cbind(freshwater = fresh, brackish = brack, marine = marine)
res <- add_profile(rs, "salinity_habitat", rid, sal, na_as_zero = FALSE)
say("- salinity_habitat (species, Fresh, Brack, Saltwater): %d records", res$kept)

x <- category("vertical_habitat", sp$DemersPelag, missing = "unknown")
add_category(rs, "vertical_habitat", rid, x)
say("- vertical_habitat (species, DemersPelag): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))
mig <- sp$AnaCat
x <- category("migration", mig, missing = c("unknown", unique(mig[grepl("\\?$", mig)])))
add_category(rs, "migration", rid, x)
say("- migration (species, AnaCat): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))
shape <- sp$BodyShapeI
shape[shape %in% "other (see remarks)"] <- "other"
x <- category("body_shape", shape)
add_category(rs, "body_shape", rid, x)
say("- body_shape (species, BodyShapeI): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))

# Ecology: one record per stock -------------------------------------------------

say("")
r <- species_rows(eco, "ecology", "StockCode")
add_names(r$record_id, r$i)
diet <- positive(r$d$DietTroph, "DietTroph")
food <- positive(r$d$FoodTroph, "FoodTroph")
low <- !is.na(diet) & diet < 2
if (any(low)) say("  - DietTroph below 2, not a trophic level of a consumer: %d left out", sum(low))
diet[low] <- NA
presumed <- !is.na(food) & grepl("presumed", r$d$FoodRemark, ignore.case = TRUE)
if (any(presumed)) say("  - FoodTroph presumed, not computed from food items: %d left out", sum(presumed))
food[presumed] <- NA
x <- ifelse(is.na(diet), food, diet)
single <- is.na(diet) & !is.na(food) & grepl("single food item", r$d$FoodRemark, fixed = TRUE)
add_values(rs, "trophic_level", r$record_id, x)
say("- trophic_level (ecology, DietTroph or else FoodTroph): %d records of %d species (%d from the diet, %d from the food items, %d of them tentative, from a single food item); range %s-%s",
    sum(!is.na(x)), species_count(r$i, x), sum(!is.na(diet)), sum(is.na(diet) & !is.na(food)), sum(single),
    format(min(x, na.rm = TRUE), digits = 3), format(max(x, na.rm = TRUE), digits = 3))
feeding <- r$d$FeedingType
x <- category("feeding_type_fish", feeding, missing = unique(feeding[grepl("troph\\.", feeding)]))
add_category(rs, "feeding_type_fish", r$record_id, x)
say("- feeding_type_fish (ecology, FeedingType): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))

# Reproduction: one record per stock ---------------------------------------------

say("")
r <- species_rows(rep, "reproduc", "StockCode")
add_names(r$record_id, r$i)
x <- category("reproductive_guild", r$d$RepGuild1)
add_category(rs, "reproductive_guild", r$record_id, x)
say("- reproductive_guild (reproduc, RepGuild1): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))
x <- category("spawning_guild", tolower(r$d$RepGuild2))
add_category(rs, "spawning_guild", r$record_id, x)
say("- spawning_guild (reproduc, RepGuild2, case ignored): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))
none <- r$d$ParentalCare %in% "none"
care <- category("parental_care_provider", r$d$ParentalCare, missing = "none")
x <- ifelse(none, 0, ifelse(is.na(care), NA, 1))
add_values(rs, "parental_care", r$record_id, x, type = "binary")
say("- parental_care (reproduc, ParentalCare: \"none\" 0, a parent 1): %d records, %d with care",
    sum(!is.na(x)), sum(x %in% 1))
add_category(rs, "parental_care_provider", r$record_id, care)
say("- parental_care_provider (reproduc, ParentalCare, stocks with care): %d records: %s", sum(!is.na(care)),
    tab_counts(care[!is.na(care)]))
x <- category("fertilization", r$d$Fertilization, missing = "other")
add_category(rs, "fertilization", r$record_id, x)
say("- fertilization (reproduc, Fertilization): %d records: %s", sum(!is.na(x)), tab_counts(x[!is.na(x)]))

# Maturity: one record per study -------------------------------------------------

say("")
r <- species_rows(mat, "maturity", "autoctr")
add_names(r$record_id, r$i)
comment <- tolower(r$d$Comment)
doubt_all <- grepl("^doubtful[.,]", comment)
doubt_tm <- doubt_all | grepl("doubtful tm[ .,]|doubtful tm$", comment)
doubt_lm <- doubt_all | grepl("doubtful lm[ .,]|doubtful lm$", comment)
ltype <- toupper(r$d$Type1)
x <- positive(r$d$Lm, "Lm")
other_measure <- !is.na(x) & ltype %in% c("WD", "OT", "DL")
say("  - Lm: left out %d marked doubtful and %d disc widths or other measures", sum(!is.na(x) & doubt_lm),
    sum(other_measure & !doubt_lm))
x[doubt_lm | other_measure] <- NA
add_values(rs, "length_at_maturity_cm", r$record_id, x)
say("- length_at_maturity_cm (maturity, Lm): %d records of %d species; length type %s", sum(!is.na(x)),
    species_count(r$i, x), tab_counts(ltype[!is.na(x)]))
x <- positive(r$d$tm, "tm")
say("  - tm: left out %d marked doubtful", sum(!is.na(x) & doubt_tm))
x[doubt_tm] <- NA
add_values(rs, "age_at_maturity_y", r$record_id, x)
say("- age_at_maturity_y (maturity, tm): %d records of %d species", sum(!is.na(x)), species_count(r$i, x))

# Growth: one record per study ---------------------------------------------------

say("")
r <- species_rows(gro, "popgrowth", "AutoCtr")
add_names(r$record_id, r$i)
x <- positive(r$d$K, "K")
doubtful <- !is.na(x) & r$d$Auxim %in% "doubtful"
derived <- !is.na(x) & r$d$Data %in% c("Lmax tmax", "Lmax Lm tm")
say("  - K: left out %d marked doubtful (Auxim) and %d derived from Lmax, tmax or Lm (Data)", sum(doubtful),
    sum(derived & !doubtful))
x[doubtful | derived] <- NA
add_values(rs, "growth_coefficient_k", r$record_id, x)
say("- growth_coefficient_k (popgrowth, K): %d records of %d species", sum(!is.na(x)), species_count(r$i, x))

# Fecundity: one record per study ------------------------------------------------

say("")
r <- species_rows(fec, "fecundity", "autoctr")
add_names(r$record_id, r$i)
x <- positive(r$d$FecundityMax, "FecundityMax")
add_values(rs, "fecundity_max_n", r$record_id, x)
say("- fecundity_max_n (fecundity, FecundityMax): %d records of %d species", sum(!is.na(x)), species_count(r$i, x))

names_tab <- do.call(rbind, names_parts)
write_source(rs, names_tab, log_lines, "fishbase_log.md")

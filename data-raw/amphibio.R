# Records of AmphiBIO, the ecological traits of amphibians (Oliveira et al. 2017)
#
# Builds, in data-raw/derived, records_oliveira_2017.csv,
# names_oliveira_2017.csv and amphibio_log.md (see data-raw/source_helpers.R)
# from the original file (figshare 10.6084/m9.figshare.4644424.v5, CC BY), read
# from the folder of BTRETS_DATABASES (see data-raw/sources.R).
#
# One record per species. The categories of habitat (foraging stratum), diet,
# diel and seasonal activity are coded 1 when recorded in the literature and NA
# otherwise (Oliveira et al. 2017): for a species with at least one category
# recorded, the others are taken as 0, and the profile gives the same weight to
# each category recorded; a species with none has no record for the trait. The
# developmental modes (direct, larval, viviparous) are coded 0 or 1. The minimum
# and maximum values of the continuous traits are kept as separate traits.
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/amphibio.R

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "oliveira_2017"
path <- source_files(source_id)
tmp <- tempfile("amphibio")
dir.create(tmp)
csv <- utils::unzip(path, files = "AmphiBIO_v1.csv", exdir = tmp, junkpaths = TRUE)
d <- utils::read.csv(csv, stringsAsFactors = FALSE, fileEncoding = "CP1252")
unlink(tmp, recursive = TRUE)
file_line <- seq_len(nrow(d)) + 1L
rs <- record_set(source_id)
log_lines <- c("# Records of AmphiBIO (Oliveira et al. 2017)", "",
               paste0("Built by `data-raw/amphibio.R` on ", format(Sys.Date()), " (", R.version.string,
                      ") from `AmphiBIO_v1.csv` of `", basename(path), "`: ", nrow(d), " rows."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

cont <- c(body_mass_max_g = "Body_mass_g", body_size_max_mm = "Body_size_mm",
          age_at_maturity_min_y = "Age_at_maturity_min_y", age_at_maturity_max_y = "Age_at_maturity_max_y",
          size_at_maturity_min_mm = "Size_at_maturity_min_mm", size_at_maturity_max_mm = "Size_at_maturity_max_mm",
          longevity_max_y = "Longevity_max_y", litter_size_min_n = "Litter_size_min_n",
          litter_size_max_n = "Litter_size_max_n", reproductive_output_per_year = "Reproductive_output_y",
          offspring_size_min_mm = "Offspring_size_min_mm", offspring_size_max_mm = "Offspring_size_max_mm")
fuzzy <- c("foraging_stratum", "diet_items", "diel_activity", "seasonal_activity", "developmental_mode")
fuzzy_cols <- rs$mods$source_column[rs$mods$trait %in% fuzzy]
expected <- c("id", "Order", "Family", "Genus", "Species", fuzzy_cols[!fuzzy_cols %in% c("Dir", "Lar", "Viv")],
              unname(cont), "Dir", "Lar", "Viv", "OBS")
if (!setequal(names(d), expected)) {
  stop("Unexpected columns: ", paste(setdiff(union(names(d), expected), intersect(names(d), expected)), collapse = ", "))
}
if (anyDuplicated(d$Species)) stop("Duplicated species")

# Names: a few epithets are written with a capital letter or a space inside.
name <- trimws(d$Species)
w <- strsplit(name, " +")
fixed <- vapply(w, function(x) paste(x[1], tolower(paste(x[-1], collapse = ""))), "")
fixed[lengths(w) == 2L] <- vapply(w[lengths(w) == 2L], function(x) paste(x[1], tolower(x[2])), "")
changed <- fixed != name
if (any(!grepl("^[A-Z][a-z]+ [a-z-]+$", fixed))) stop("Unexpected names: ", paste(name[!grepl("^[A-Z][a-z]+ [a-z-]+$", fixed)], collapse = ", "))
# Rows whose species is not in the genus of the column Genus (and whose family
# does not hold that species) are left out: the identity of their values is
# uncertain.
genus_ok <- vapply(strsplit(fixed, " "), `[`, "", 1L) == trimws(d$Genus)
if (sum(!genus_ok) > 5L) stop("Species not in their genus: ", paste(name[!genus_ok], collapse = ", "))
say("## Records: %d species (of %d rows)", sum(genus_ok), nrow(d))
say("")
say("- Rows left out, species not in the genus of the column Genus: %s",
    paste(sprintf("%s (Genus %s, Family %s)", name[!genus_ok], d$Genus[!genus_ok], d$Family[!genus_ok]), collapse = "; "))
say("- Names written otherwise, looked up as: %s",
    paste(sprintf("%s -> %s", name[changed], fixed[changed]), collapse = "; "))
say("- Hints for the COL XR: phylum Chordata, class Amphibia, order and family (Amphibian Species of the World)")
say("")

d <- d[genus_ok, ]
name <- name[genus_ok]
fixed <- fixed[genus_ok]
record_id <- sprintf("%s:%04d", source_id, file_line[genus_ok])
names_tab <- names_table(record_id, source_id, original_name = name, query = fixed, level = "species",
                         broad_group = "amphibian", hint_phylum = "Chordata", hint_class = "Amphibia",
                         hint_order = trimws(d$Order), hint_family = trimws(d$Family))

say("## Traits")
say("")
for (t in fuzzy) {
  m <- rs$mods[rs$mods$trait == t, ]
  x <- as.matrix(d[m$source_column])
  colnames(x) <- m$modality
  if (any(!x %in% c(0, 1, NA))) stop("Values other than 0, 1 and NA in ", t)
  res <- add_profile(rs, t, record_id, x, na_as_zero = TRUE)
  say("- %s (columns %s): %d records%s", t, paste(m$source_column, collapse = ", "), res$kept,
      if (res$all_zero) sprintf(" (%d species with all modes 0, no record)", res$all_zero) else "")
}
for (t in names(cont)) {
  x <- as.numeric(d[[cont[[t]]]])
  if (any(x <= 0, na.rm = TRUE)) stop("Non-positive values of ", t)
  add_values(rs, t, record_id, x)
  say("- %s (%s): %d records", t, cont[[t]], sum(!is.na(x)))
}
pairs <- list(c("Age_at_maturity_min_y", "Age_at_maturity_max_y"), c("Size_at_maturity_min_mm", "Size_at_maturity_max_mm"),
              c("Litter_size_min_n", "Litter_size_max_n"), c("Offspring_size_min_mm", "Offspring_size_max_mm"))
for (p in pairs) {
  inv <- which(d[[p[1]]] > d[[p[2]]])
  if (length(inv)) say("  (%s above %s, kept as given: %s)", p[1], p[2],
                       paste(sprintf("%s, %g > %g", name[inv], d[[p[1]]][inv], d[[p[2]]][inv]), collapse = "; "))
}
say("")
say("Not used: OBS (comments) and id.")

write_source(rs, names_tab, log_lines, "amphibio_log.md")

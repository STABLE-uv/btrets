# Records of FISHMORPH, the morphological traits of freshwater fishes
# (Brosse et al. 2021)
#
# Builds, in data-raw/derived, records_brosse_2021.csv, names_brosse_2021.csv
# and fishmorph_log.md (see data-raw/source_helpers.R) from the original file
# (Rodare 10.14278/rodare.1316, version 1.1, CC BY 4.0), read from the folder of
# BTRETS_DATABASES (see data-raw/sources.R).
#
# One record per species (subspecies are records of their species). The nine
# traits used are ratios of measurements on photographs or drawings, some of
# them 0, averaged with arithmetic or geometric means (column `mean` of
# data-raw/vocabulary.csv). The maximum body length (MBl) is not used: FISHMORPH
# took it from FishBase (version of 2020), and btrets takes it from the
# release of FishBase it includes (data-raw/fishbase.R).
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/fishmorph.R

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "brosse_2021"
path <- source_files(source_id)
# Semicolon-separated, "." as decimal mark, Latin-1.
d <- utils::read.csv2(path, dec = ".", stringsAsFactors = FALSE, check.names = FALSE, fileEncoding = "latin1")
file_line <- seq_len(nrow(d)) + 1L
rs <- record_set(source_id)
log_lines <- c("# Records of FISHMORPH (Brosse et al. 2021)", "",
               paste0("Built by `data-raw/fishmorph.R` on ", format(Sys.Date()), " (", R.version.string,
                      ") from `", basename(path), "`: ", nrow(d), " rows."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

traits <- c(body_elongation = "BEl", vertical_eye_position = "VEp",
            relative_eye_size = "REs", oral_gape_position = "OGp", relative_maxillary_length = "RMl",
            body_lateral_shape = "BLs", pectoral_fin_vertical_position = "PFv", pectoral_fin_size = "PFs",
            caudal_peduncle_throttling = "CPt")
expected <- c("SpecCode", "Suporder", "Order", "Family", "Genus species", "MBl", traits, "Type of illustration",
              "Reference")
if (!identical(names(d), unname(expected))) stop("Unexpected columns: ", paste(names(d), collapse = ", "))

name <- trimws(d[["Genus species"]])
words <- strsplit(name, " +")
ok <- vapply(words, function(w) length(w) %in% 2:3 && grepl("^[A-Z][a-z]+$", w[1]) &&
               all(grepl("^[a-z][a-z-]*$", w[-1])), logical(1))
if (!all(ok)) stop("Unexpected names: ", paste(name[!ok], collapse = ", "))
query <- vapply(words, function(w) paste(w[1:2], collapse = " "), "")
sub_sp <- lengths(words) == 3L
if (anyDuplicated(query)) stop("Two rows for the same species: ", paste(query[duplicated(query)], collapse = ", "))
say("## Records: %d species (%d of them subspecies, records of their species: %s)", nrow(d), sum(sub_sp),
    paste(name[sub_sp], collapse = "; "))
say("")
say("- Hints for the COL XR: phylum Chordata, order and family (FishBase)")
say("")

record_id <- sprintf("%s:%04d", source_id, file_line)
names_tab <- names_table(record_id, source_id, original_name = name, query = query, level = "species",
                         broad_group = "fish", hint_phylum = "Chordata", hint_order = trimws(d$Order),
                         hint_family = trimws(d$Family))

say("## Traits")
say("")
for (t in names(traits)) {
  x <- as.numeric(d[[traits[[t]]]])
  add_values(rs, t, record_id, x)
  say("- %s (%s): %d records, %d of them 0; range %s-%s", t, traits[[t]], sum(!is.na(x)), sum(x == 0, na.rm = TRUE),
      format(min(x, na.rm = TRUE), digits = 3), format(max(x, na.rm = TRUE), digits = 3))
}

write_source(rs, names_tab, log_lines, "fishmorph_log.md")

# Records of the fuzzy-coded traits of freshwater invertebrate genera
# (Amador Crespo, traits.xlsx)
#
# Builds, in data-raw/derived/:
#   records_amador_invertebrates.csv  one row per record (row of the source),
#                                     trait and modality, in the vocabulary of
#                                     btrets (affinities as given)
#   names_amador_invertebrates.csv    one row per record: the original name, the
#                                     name to look up in the COL XR, the hints
#                                     and the resolution of the record
#   invertebrate_traits_log.md        counts and checks
# from the original file, read from the folder of BTRETS_DATABASES (see
# data-raw/sources.R).
#
# The file has three rows of headers: the trait, the modality and a short code
# (row 3), which is used here. The last three columns give, for each genus, the
# taxonomic level at which the Tachet, PondFX and Poff et al. (2006) data were
# used (empty: not used; none of them: other sources and expert consultation).
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/invertebrate_traits.R
# Packages used only here: readxl.

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "amador_invertebrates"
out_dir <- "data-raw/derived"
path <- source_files(source_id)
d <- as.data.frame(readxl::read_excel(path, sheet = 1, skip = 2, col_types = "text"))
excel_row <- seq_len(nrow(d)) + 3L
vocab <- utils::read.csv("data-raw/vocabulary.csv", stringsAsFactors = FALSE)
mods <- utils::read.csv("data-raw/modalities.csv", stringsAsFactors = FALSE, check.names = FALSE)
log_lines <- c("# Records of the traits of invertebrate genera (traits.xlsx)", "",
               paste0("Built by `data-raw/invertebrate_traits.R` on ", format(Sys.Date()), " (",
                      R.version.string, ") from `", basename(path), "`: ", nrow(d), " genera."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

expected <- c("Genus", "Family", "Order", "(Sub)Phylum", "Arthropod?",
              mods$source_column[mods$trait %in% traits_of(vocab, source_id)],
              "Tachet Database", "PondFX Database", "Poff et al. (2006)")
if (!identical(names(d), expected)) {
  stop("Unexpected columns in ", basename(path), ":\n",
       paste(setdiff(union(names(d), expected), intersect(names(d), expected)), collapse = ", "))
}
if (anyDuplicated(d$Genus)) stop("Duplicated genera: ", paste(d$Genus[duplicated(d$Genus)], collapse = ", "))

# Resolution: the finest level at which the data of the three sources were used.
lv <- c(Genus = "genus", Family = "family", Order = "order", Phylum = "phylum")
src_cols <- c("Tachet Database", "PondFX Database", "Poff et al. (2006)")
for (s in src_cols) {
  bad <- !is.na(d[[s]]) & !d[[s]] %in% names(lv)
  if (any(bad)) stop("Unexpected levels in '", s, "': ", paste(unique(d[[s]][bad]), collapse = ", "))
}
resolution <- apply(d[src_cols], 1, function(v) {
  v <- v[!is.na(v)]
  if (!length(v)) "unknown" else unname(lv[names(lv)[min(match(v, names(lv)))]])
})
say("Resolution of the records (finest level of the Tachet, PondFX and Poff et al. data):")
say("")
for (r in names(table(resolution))) say("- %s: %d", r, sum(resolution == r))
say("")

# Broad group: hint for the matching with the COL XR (zooplankton or
# macroinvertebrate); it does not restrict the traits.
zoo_orders <- c("Calanoida", "Cyclopoida", "Harpacticoida", "Cladocera", "Podocopida")
zoo_phyla <- c("Rotifera", "Ciliophora")
broad_group <- ifelse(d$Order %in% zoo_orders | d$`(Sub)Phylum` %in% zoo_phyla,
                      "zooplankton", "macroinvertebrate")
translit <- function(x) iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT")
query <- translit(trimws(d$Genus))
level <- ifelse(grepl("(idae|aceae)$", query), "family", "genus")
# Phylum hint from the column "(Sub)Phylum" (classes and subphyla to their
# phylum in the COL XR), so that homonyms in other phyla are told apart.
phylum_alias <- c(Crustacea = "Arthropoda", Insecta = "Arthropoda", Arachnida = "Arthropoda",
                  Gastropoda = "Mollusca", Bivalvia = "Mollusca")
sub_phylum <- trimws(d$`(Sub)Phylum`)
hint_phylum <- ifelse(sub_phylum %in% names(phylum_alias), phylum_alias[sub_phylum], sub_phylum)
if (any(level == "family")) say("Names of a family in the genus column: %s", paste(query[level == "family"], collapse = ", "))

rec_id <- sprintf("%s:%04d", source_id, excel_row)
out <- list()
dev_rows <- character()
for (t in traits_of(vocab, source_id)) {
  m <- mods[mods$trait == t, ]
  x <- sapply(m$source_column, function(n) as.numeric(d[[n]]))
  if (anyNA(x)) stop("Missing affinities for ", t, " in Excel rows ",
                     paste(excel_row[rowSums(is.na(x)) > 0], collapse = ", "))
  if (any(x < 0)) stop("Negative affinities for ", t)
  s <- rowSums(x)
  if (any(s == 0)) stop("All affinities 0 for ", t, " in Excel rows ", paste(excel_row[s == 0], collapse = ", "))
  dev <- which(abs(s - 1) > 0.02)
  if (length(dev)) dev_rows <- c(dev_rows, sprintf("%s (Excel row %d), %s: sum %s", d$Genus[dev], excel_row[dev], t,
                                                   format(s[dev])))
  for (j in seq_len(nrow(m))) {
    out[[length(out) + 1L]] <- data.frame(record_id = rec_id, trait = t, modality = m$modality[j],
                                          value = x[, j], stringsAsFactors = FALSE)
  }
}
say("Affinities are kept as given; the build of the reference divides them by their sum (rounding to two decimals makes many sums 0.99 or 1.01).")
say("")
say("Sums of affinities that differ from 1 by more than 0.02 (%d): %s", length(dev_rows),
    if (length(dev_rows)) paste(dev_rows, collapse = "; ") else "none")

records <- do.call(rbind, out)
records <- records[order(records$record_id, match(records$trait, vocab$trait),
                         match(paste(records$trait, records$modality), paste(mods$trait, mods$modality)),
                         method = "radix"), ]
rownames(records) <- NULL
names_tab <- data.frame(
  record_id = rec_id, source_id = source_id, original_name = d$Genus, query = query,
  level = level, broad_group = broad_group, hint_phylum = unname(hint_phylum), hint_class = NA_character_,
  hint_order = d$Order, hint_family = ifelse(level == "family", NA_character_, d$Family),
  resolution = resolution, species_unplaced = NA_character_, stringsAsFactors = FALSE)

utils::write.csv(records, file.path(out_dir, "records_amador_invertebrates.csv"), row.names = FALSE,
                 fileEncoding = "UTF-8")
utils::write.csv(names_tab, file.path(out_dir, "names_amador_invertebrates.csv"), row.names = FALSE,
                 fileEncoding = "UTF-8")
writeLines(log_lines, file.path(out_dir, "invertebrate_traits_log.md"), useBytes = TRUE)
cat(sprintf("invertebrate_traits.R: %d records, %d trait values\n", nrow(names_tab), nrow(records)))

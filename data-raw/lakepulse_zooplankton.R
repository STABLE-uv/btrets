# Records of the zooplankton functional trait database for Canadian lakes
# (LakePulse; Beisner et al. 2021)
#
# Builds, in data-raw/derived, records_beisner_2021.csv, names_beisner_2021.csv
# and lakepulse_zooplankton_log.md (see data-raw/source_helpers.R) from the
# original file (Zenodo 10.5281/zenodo.6209170, CC BY 4.0), read from the folder
# of BTRETS_DATABASES (see data-raw/sources.R).
#
# The file has one row per taxon and sample type: crustaceans of the pelagic
# samples and subfossil cladocerans of the sediments; a taxon found in both has
# two rows, with the same feeding type, habitat and trophic group. One record is
# kept per taxon (the row of the pelagic sample when there are two).
# Not used: the mean length, measured on the pelagic samples or taken from the
# literature for the sediments, as the lengths of the littoral cladocerans of
# the pelagic samples are far below those of the literature (a 5- to 14-fold
# difference for the taxa found in both samples); and the copepodids of the
# calanoids and cyclopoids, which are stages, not taxa.
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/lakepulse_zooplankton.R

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "beisner_2021"
path <- source_files(source_id)
d <- utils::read.csv2(path, dec = ".", stringsAsFactors = FALSE, check.names = FALSE,
                      fileEncoding = "UTF-8-BOM")
file_line <- seq_len(nrow(d)) + 1L
rs <- record_set(source_id)
log_lines <- c("# Records of the LakePulse zooplankton traits (Beisner et al. 2021)", "",
               paste0("Built by `data-raw/lakepulse_zooplankton.R` on ", format(Sys.Date()), " (",
                      R.version.string, ") from `", basename(path), "`: ", nrow(d), " rows."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

expected <- c("Species name", "mean length_mm", "feeding.type", "habitat", "trophic.group", "Sample")
if (!identical(names(d), expected)) stop("Unexpected columns: ", paste(names(d), collapse = ", "))
if (!all(d$Sample %in% c("Pelagic", "Sediments"))) stop("Unexpected sample types")

# Names ("Genus.species", "Genus.sp.", "Genus.spp." and a few group names) ----------------
name <- trimws(d[["Species name"]])
words <- strsplit(name, ".", fixed = TRUE)
stage <- grepl("copepodid", name)
groups <- c(harpacticoid = "Harpacticoida", ostracod = "Ostracoda")
group_level <- c(harpacticoid = "order", ostracod = "class")
genus_only <- vapply(words, function(w) length(w) == 1L || w[2] %in% c("sp", "spp"), logical(1)) &
  !name %in% names(groups)
query <- ifelse(name %in% names(groups), groups[name],
                ifelse(genus_only, vapply(words, `[`, "", 1L),
                       vapply(words, function(w) paste(w[1:2], collapse = " "), "")))
level <- ifelse(name %in% names(groups), group_level[name], ifelse(genus_only, "genus", "species"))
query[stage] <- NA
level[stage] <- NA
ok <- stage | name %in% names(groups) | grepl("^[A-Z][a-z]+( [a-z]+)?$", query)
if (!all(ok)) stop("Unexpected names: ", paste(name[!ok], collapse = ", "))

# One record per taxon: the pelagic row first.
key <- ifelse(stage, NA, paste(level, query))
ord <- order(key, d$Sample != "Pelagic", method = "radix")
first <- !duplicated(key[ord]) & !is.na(key[ord])
keep <- rep(FALSE, nrow(d))
keep[ord[first]] <- TRUE
# The traits of the rows dropped must be those of the row kept.
traits_cols <- c("feeding.type", "habitat", "trophic.group")
same <- vapply(seq_len(nrow(d)), function(i) {
  if (is.na(key[i]) || keep[i]) return(TRUE)
  j <- which(keep & key == key[i])
  identical(unlist(d[i, traits_cols]), unlist(d[j, traits_cols]))
}, logical(1))
if (!all(same)) stop("Rows of the same taxon with different traits: ", paste(name[!same], collapse = ", "))
say("## Records: %d (of %d rows)", sum(keep), nrow(d))
say("")
say("- Rows left out: copepodids (stages): %s; second row of a taxon (same traits as the row kept): %d (%s)",
    paste(name[stage], collapse = ", "), sum(!keep & !stage),
    paste(sprintf("%s [%s]", name[!keep & !stage], d$Sample[!keep & !stage]), collapse = ", "))
say("- Species: %d; genus (\"sp.\", \"spp.\"): %d; harpacticoids as the order Harpacticoida and ostracods as the class Ostracoda",
    sum(keep & level == "species"), sum(keep & level == "genus"))
say("")

record_id <- sprintf("%s:%03d", source_id, file_line)
names_tab <- names_table(record_id, source_id, original_name = name, query = query, level = level,
                         broad_group = "zooplankton", hint_phylum = "Arthropoda")[keep, ]
k <- which(keep)

# Traits -------------------------------------------------------------------------------
code_of <- function(trait, x) {
  m <- rs$mods[rs$mods$trait == trait, ]
  code <- m$modality[match(trimws(x), m$source_column)]
  bad <- !is.na(x) & is.na(code)
  if (any(bad)) stop("Values of ", trait, " not in data-raw/modalities.csv: ", paste(unique(x[bad]), collapse = ", "))
  code
}
add_category(rs, "feeding_type_crustacean", record_id[k], code_of("feeding_type_crustacean", d$feeding.type[k]))
add_category(rs, "lake_zone", record_id[k], code_of("lake_zone", d$habitat[k]))
tg <- strsplit(trimws(d$trophic.group[k]), "/", fixed = TRUE)
m <- rs$mods[rs$mods$trait == "trophic_group_zooplankton", ]
bad <- setdiff(unlist(tg), m$source_column)
if (length(bad)) stop("Unexpected trophic groups: ", paste(bad, collapse = ", "))
x <- t(vapply(tg, function(g) as.numeric(m$source_column %in% g), numeric(nrow(m))))
colnames(x) <- m$modality
add_profile(rs, "trophic_group_zooplankton", record_id[k], x)
say("## Traits")
say("")
say("- feeding_type_crustacean (feeding.type): %s",
    paste(sprintf("%s %d", names(table(d$feeding.type[k])), as.integer(table(d$feeding.type[k]))), collapse = ", "))
say("- lake_zone (habitat): %s",
    paste(sprintf("%s %d", names(table(d$habitat[k])), as.integer(table(d$habitat[k]))), collapse = ", "))
say("- trophic_group_zooplankton (trophic.group; two groups separated by \"/\" give 1 to each): %s",
    paste(sprintf("%s %d", names(table(d$trophic.group[k])), as.integer(table(d$trophic.group[k]))), collapse = ", "))
say("")
say("Not used: the mean length (see the head of the script).")

write_source(rs, names_tab, log_lines, "lakepulse_zooplankton_log.md")

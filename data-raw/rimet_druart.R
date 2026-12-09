# Records of the phytoplankton trait database of Rimet and Druart (2018)
#
# Builds, in data-raw/derived/:
#   records_rimet_druart_2018.csv  one row per record (row of the source) and
#                                  trait (and modality of the categorical and
#                                  fuzzy traits), in the vocabulary of btrets
#   names_rimet_druart_2018.csv    one row per record: the original name, the
#                                  name to look up in the COL XR, the hints
#                                  and the resolution of the record
#   rimet_druart_log.md            counts, checks and the rows left out
# from the original file (Zenodo 10.5281/zenodo.1164834, CC BY 4.0), read from
# the folder of BTRETS_DATABASES (see data-raw/sources.R).
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/rimet_druart.R
# Packages used only here: readxl.

source("data-raw/sources.R")

source_id <- "rimet_druart_2018"
out_dir <- "data-raw/derived"
path <- source_files(source_id)
sheet <- "Phytoplankton traits database"
d <- as.data.frame(readxl::read_excel(path, sheet = sheet, guess_max = 5000))
excel_row <- seq_len(nrow(d)) + 1L # row 1 holds the column names
vocab <- utils::read.csv("data-raw/vocabulary.csv", stringsAsFactors = FALSE)
mods <- utils::read.csv("data-raw/modalities.csv", stringsAsFactors = FALSE, check.names = FALSE)
log_lines <- c("# Records of Rimet and Druart (2018)", "",
               paste0("Built by `data-raw/rimet_druart.R` on ", format(Sys.Date()), " (",
                      R.version.string, ") from `", basename(path), "`, sheet \"", sheet,
                      "\": ", nrow(d), " rows."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

# Columns of the source, found by the start of their names (the names hold
# non-ASCII characters such as "µm").
col <- function(prefix) {
  j <- which(names(d) == prefix)
  if (length(j) == 0L) j <- which(startsWith(names(d), prefix))
  if (length(j) != 1L) stop("Column not found (or not unique): ", prefix)
  d[[j]]
}
name <- trimws(col("Genus + species name"))
genus <- trimws(col("Genus"))
species <- trimws(col("Species"))
uncertainty <- col("Determination uncertainty level")

# Rows that are not taxa ---------------------------------------------------------
# Cysts, counting morphotypes, size groups and composites describe how a taxon
# was counted, not its traits; their values would mix with those of the taxon.
low <- tolower(name)
exclude <- rep(NA_character_, nrow(d))
# "plein" (a full lorica, with its cell) is a record of the taxon; "vide" (an
# empty lorica) is not.
rules <- list(
  "cyst (a stage, not a taxon)" = "(^|\\s)cysts?(\\s|$)|stomatocyst",
  "composite of several taxa" = "\\+|/ ?[a-z]+ [a-z]",
  "group of taxa defined by size or form" = "^centric|indetermined|small colony|^micro |^volvocale",
  "counting morphotype (single cells of a colonial taxon)" = "single cell",
  "stage (zoospore)" = "zoospore",
  "empty lorica" = " vide$",
  "morphotype of a cell" = "large cell|long cell|short cell|barrel cell|grande cell|sp\\. filaments"
)
for (r in names(rules)) {
  hit <- is.na(exclude) & grepl(rules[[r]], low)
  exclude[hit] <- r
}

# Name to look up and rank of each record ---------------------------------------
translit <- function(x) iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT")
epithet_ok <- !is.na(species) & grepl("^[a-z\u00e0-\u00ff-]+$", species) &
  !species %in% c("sp", "spp")
# A one-word name with the ending of a family, order or class is not a genus.
higher_suffix <- "(aceae|idae|ales|phyceae|ophyceae|mycetes|inae|oideae)$"
genus_ok <- !is.na(genus) & grepl("^[A-Z][a-z\u00e0-\u00ff-]+$", genus) &
  !grepl(higher_suffix, genus)
# "cf." and "aff.": the identification is certain only to the genus. Such a
# record is looked up as its genus and kept as one more species of the genus,
# under the name of the source (see data-raw/build_reference.R), so that it
# counts in the genus without being taken for the species it was compared to.
qualified <- grepl("(^|\\s)(cf|aff)\\.?(\\s|$)", name)
bare_epithet <- sub("^(cf|aff)\\.? *", "", species)
unplaced <- ifelse(qualified & genus_ok & !is.na(bare_epithet) &
                     grepl("^[a-zà-ÿ-]+$", bare_epithet) & !bare_epithet %in% c("sp", "spp"),
                   paste(genus, "cf.", bare_epithet), NA_character_)
level <- ifelse(genus_ok & epithet_ok & !qualified, "species", ifelse(genus_ok, "genus", NA_character_))
exclude[is.na(exclude) & is.na(level)] <- "identified above genus"
query <- ifelse(level == "species", paste(genus, species), genus)
query <- translit(query)
changed <- !is.na(query) & query != ifelse(level == "species", paste(genus, species), genus)
keep <- is.na(exclude)

say("## Rows left out (%d)", sum(!keep))
say("")
say("| Excel row | Name | Reason |")
say("|---|---|---|")
for (i in which(!keep)) say("| %d | %s | %s |", excel_row[i], name[i], exclude[i])
say("")
say("## Records kept: %d", sum(keep))
say("")
say("- Species (named with genus and epithet; varieties, forms and colony size classes are records of their species): %d",
    sum(keep & level == "species"))
say("- Genus (\"Genus sp.\", \"cf.\" and other identifications to genus): %d, of them %d with \"cf.\" or \"aff.\" before an epithet (kept as species of their genus under the name of the source)",
    sum(keep & level == "genus"), sum(keep & !is.na(unplaced)))
if (any(changed & keep)) {
  say("- Names with diacritics, looked up without them: %s",
      paste(sprintf("%s -> %s", ifelse(level == "species", paste(genus, species), genus)[changed & keep],
                    query[changed & keep]), collapse = "; "))
}
say("")

# Traits -----------------------------------------------------------------------
k <- which(keep)
rec_id <- sprintf("%s:%04d", source_id, excel_row)
out <- list()
add <- function(trait, modality, value, rows) {
  out[[length(out) + 1L]] <<- data.frame(record_id = rec_id[rows], trait = trait,
                                         modality = modality, value = value,
                                         stringsAsFactors = FALSE)
}

continuous <- c(cell_length_um = "Cell length", cell_width_um = "Cell width",
                cell_thickness_um = "Cell thickness", cell_surface_um2 = "Cell surface area",
                cell_biovolume_um3 = "Cell biovolume", cells_per_colony = "Number of cells per colony",
                max_linear_dimension_um = "Maximal length of the algal object")
for (t in names(continuous)) {
  x <- as.numeric(col(continuous[[t]]))
  bad <- k[!is.na(x[k]) & !(x[k] > 0)]
  if (length(bad)) stop("Non-positive values of ", t, " in Excel rows ", paste(excel_row[bad], collapse = ", "))
  r <- k[!is.na(x[k])]
  add(t, NA_character_, x[r], r)
  say("- %s: %d records (%d without value)", t, length(r), length(k) - length(r))
}

binary <- c(motile = "Mobility apparatus", flagellate = "Mobility apparatus: Flagella",
            raphe = "Mobility apparatus: Raphe", colonial = "Colonial", filamentous = "Filament")
for (t in names(binary)) {
  j <- which(names(d) == binary[[t]])
  if (length(j) != 1L) stop("Column not found: ", binary[[t]])
  x <- as.numeric(d[[j]])
  if (any(!x[k] %in% c(0, 1, NA))) stop("Values other than 0 and 1 in ", binary[[t]])
  r <- k[!is.na(x[k])]
  add(t, NA_character_, x[r], r)
  say("- %s: %d records", t, length(r))
}

categorical <- c(cell_shape = "Geometrical shape of the cell", size_fraction = "Nano/microphytoplankton",
                 functional_group_reynolds = "Functional groups (Reynolds 2002)",
                 functional_group_padisak = "Functional groups (Padisak 2009)",
                 mbfg_kruk = "Morpho-classification (Kruk 2010)")
for (t in names(categorical)) {
  x <- trimws(as.character(col(categorical[[t]])))
  m <- mods[mods$trait == t, ]
  code <- m$modality[match(x, m$source_column)]
  bad <- k[!is.na(x[k]) & is.na(code[k])]
  if (length(bad)) stop("Values of ", t, " not in data-raw/modalities.csv: ",
                        paste(unique(x[bad]), collapse = ", "))
  r <- k[!is.na(code[k])]
  add(t, code[r], rep(1, length(r)), r)
  say("- %s: %d records (%d without value)", t, length(r), length(k) - length(r))
}

# Trophic mode: one of three columns of 0 and 1.
tm <- sapply(c(autotrophic = "Autotrophic", mixotrophic = "Mixotrophic",
               heterotrophic = "Heterotrophic"), function(n) as.numeric(d[[n]]))
if (any(rowSums(tm[k, , drop = FALSE]) != 1)) stop("Trophic mode: not exactly one column with 1")
add("trophic_mode", colnames(tm)[max.col(tm[k, , drop = FALSE])], rep(1, length(k)), k)
say("- trophic_mode: %d records", length(k))

# Brettum: weights 0-10 of six classes of total phosphorus, divided by 10.
bm <- mods[mods$trait == "trophic_preference_brettum", ]
w <- sapply(bm$source_column, function(n) as.numeric(d[[n]]))
has <- k[rowSums(!is.na(w[k, , drop = FALSE])) == ncol(w)]
partial <- k[rowSums(!is.na(w[k, , drop = FALSE])) %in% seq_len(ncol(w) - 1L)]
if (length(partial)) stop("Brettum weights incomplete in Excel rows ", paste(excel_row[partial], collapse = ", "))
s <- rowSums(w[has, , drop = FALSE])
if (any(abs(s - 10) > 1e-9)) say("- Brettum weights not summing to 10 in Excel rows %s",
                                paste(excel_row[has][abs(s - 10) > 1e-9], collapse = ", "))
for (j in seq_len(ncol(w))) add("trophic_preference_brettum", bm$modality[j], w[has, j] / 10, has)
say("- trophic_preference_brettum: %d records (weights divided by 10)", length(has))

records <- do.call(rbind, out)
records <- records[order(records$record_id, match(records$trait, vocab$trait), method = "radix"), ]
rownames(records) <- NULL
names_tab <- data.frame(
  record_id = rec_id[k], source_id = source_id, original_name = name[k], query = query[k],
  level = level[k], broad_group = "phytoplankton", hint_phylum = NA_character_, hint_class = d$Class[k],
  hint_order = d$Order[k], hint_family = d$Family[k], resolution = level[k],
  species_unplaced = translit(unplaced[k]),
  stringsAsFactors = FALSE)

utils::write.csv(records, file.path(out_dir, "records_rimet_druart_2018.csv"), row.names = FALSE,
                 fileEncoding = "UTF-8")
utils::write.csv(names_tab, file.path(out_dir, "names_rimet_druart_2018.csv"), row.names = FALSE,
                 fileEncoding = "UTF-8")
writeLines(log_lines, file.path(out_dir, "rimet_druart_log.md"), useBytes = TRUE)
cat(sprintf("rimet_druart.R: %d records kept, %d rows left out, %d trait values\n",
            nrow(names_tab), sum(!keep), nrow(records)))

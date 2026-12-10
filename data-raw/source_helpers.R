# Helpers shared by the scripts that read the sources (data-raw/<source>.R)
#
# Each script writes, in data-raw/derived/:
#   records_<source_id>.csv  one row per record, trait and modality
#                            (record_id, trait, modality, value), in the
#                            vocabulary of btrets (data-raw/vocabulary.csv,
#                            data-raw/modalities.csv)
#   names_<source_id>.csv    one row per record: the original name, the name
#                            to look up in the COL XR, the hints and the
#                            resolution of the record
# and a log with the counts and the decisions taken. Run the scripts from the
# package root after source("data-raw/sources.R").

translit <- function(x) iconv(x, from = "UTF-8", to = "ASCII//TRANSLIT")

read_vocabulary <- function() {
  list(vocab = utils::read.csv("data-raw/vocabulary.csv", stringsAsFactors = FALSE,
                               na.strings = c("", "NA")),
       mods = utils::read.csv("data-raw/modalities.csv", stringsAsFactors = FALSE,
                              check.names = FALSE))
}

# Traits fed by a source (column source_id of the vocabulary: one or more
# sources separated by ";").
traits_of <- function(vocab, source_id) {
  vocab$trait[vapply(strsplit(vocab$source_id, ";", fixed = TRUE),
                     function(s) source_id %in% s, logical(1))]
}

# Collector of the records of a source.
record_set <- function(source_id) {
  v <- read_vocabulary()
  rs <- new.env(parent = emptyenv())
  rs$source_id <- source_id
  rs$vocab <- v$vocab
  rs$mods <- v$mods
  rs$out <- list()
  rs$used <- character()
  rs
}

check_trait <- function(rs, trait, type) {
  v <- rs$vocab[rs$vocab$trait == trait, ]
  if (nrow(v) != 1L) stop("Trait not in data-raw/vocabulary.csv: ", trait)
  if (v$trait_type != type) stop("Trait ", trait, " is ", v$trait_type, ", not ", type)
  if (!trait %in% traits_of(rs$vocab, rs$source_id)) {
    stop("Trait ", trait, " is not listed for ", rs$source_id, " in data-raw/vocabulary.csv")
  }
  rs$used <- union(rs$used, trait)
}

push <- function(rs, d) rs$out[[length(rs$out) + 1L]] <- d

# Continuous or binary values (NA: no value; no record).
add_values <- function(rs, trait, record_id, value, type = c("continuous", "binary")) {
  type <- match.arg(type)
  check_trait(rs, trait, type)
  keep <- !is.na(value)
  if (type == "binary" && any(!value[keep] %in% c(0, 1))) {
    stop("Values other than 0 and 1 for the binary trait ", trait)
  }
  if (type == "continuous" && any(value[keep] < 0)) stop("Negative values for ", trait)
  push(rs, data.frame(record_id = record_id[keep], trait = trait, modality = NA_character_,
                      value = as.numeric(value[keep]), stringsAsFactors = FALSE))
}

# One category per record, given as the identifier of the modality (NA: no
# value).
add_category <- function(rs, trait, record_id, modality) {
  check_trait(rs, trait, "categorical")
  allowed <- rs$mods$modality[rs$mods$trait == trait]
  keep <- !is.na(modality)
  bad <- setdiff(unique(modality[keep]), allowed)
  if (length(bad)) stop("Categories not in data-raw/modalities.csv for ", trait, ": ",
                        paste(bad, collapse = ", "))
  push(rs, data.frame(record_id = record_id[keep], trait = trait, modality = modality[keep],
                      value = 1, stringsAsFactors = FALSE))
}

# A profile per record: a matrix with one column per modality (affinities, or
# 0/1 for groups of categories that can co-occur). Rows without any value, or
# whose values are all 0, give no record (no information); `na_as_zero` says
# whether an NA in a row with other values is a 0 (a category not used) or
# makes the row unusable.
add_profile <- function(rs, trait, record_id, x, na_as_zero = TRUE) {
  check_trait(rs, trait, "fuzzy")
  m <- rs$mods$modality[rs$mods$trait == trait]
  if (!identical(sort(colnames(x)), sort(m))) {
    stop("Modalities of ", trait, " differ from data-raw/modalities.csv: ",
         paste(setdiff(union(colnames(x), m), intersect(colnames(x), m)), collapse = ", "))
  }
  x <- x[, m, drop = FALSE]
  if (any(x < 0, na.rm = TRUE)) stop("Negative affinities for ", trait)
  any_value <- rowSums(!is.na(x)) > 0
  partial <- any_value & rowSums(is.na(x)) > 0
  if (na_as_zero) {
    x[any_value, ][is.na(x[any_value, ])] <- 0
  } else {
    any_value <- any_value & !partial
  }
  keep <- any_value & rowSums(x, na.rm = TRUE) > 0
  k <- which(keep)
  push(rs, data.frame(record_id = rep(record_id[k], times = ncol(x)), trait = trait,
                      modality = rep(m, each = length(k)), value = as.vector(x[k, , drop = FALSE]),
                      stringsAsFactors = FALSE))
  invisible(list(kept = sum(keep), partial = sum(partial), all_zero = sum(any_value & !keep)))
}

names_table <- function(record_id, source_id, original_name, query, level, broad_group,
                        hint_phylum = NA_character_, hint_class = NA_character_,
                        hint_order = NA_character_, hint_family = NA_character_,
                        resolution = level, species_unplaced = NA_character_) {
  data.frame(record_id = record_id, source_id = source_id, original_name = original_name,
             query = query, level = level, broad_group = broad_group, hint_phylum = hint_phylum,
             hint_class = hint_class, hint_order = hint_order, hint_family = hint_family,
             resolution = resolution, species_unplaced = species_unplaced, stringsAsFactors = FALSE)
}

# Writes the records, the names and the log of a source.
write_source <- function(rs, names_tab, log_lines, log_file) {
  out_dir <- "data-raw/derived"
  missing <- setdiff(traits_of(rs$vocab, rs$source_id), rs$used)
  if (length(missing)) stop("Traits listed for ", rs$source_id, " without records: ",
                            paste(missing, collapse = ", "))
  records <- do.call(rbind, rs$out)
  if (!all(records$record_id %in% names_tab$record_id)) stop("Records without a name")
  if (anyDuplicated(names_tab$record_id)) stop("Duplicated record identifiers")
  if (anyDuplicated(records[c("record_id", "trait", "modality")])) stop("Duplicated values")
  ord_mod <- match(paste(records$trait, records$modality), paste(rs$mods$trait, rs$mods$modality))
  records <- records[order(match(records$record_id, names_tab$record_id),
                           match(records$trait, rs$vocab$trait), ord_mod, method = "radix"), ]
  rownames(records) <- NULL
  names_tab <- names_tab[names_tab$record_id %in% records$record_id, ]
  utils::write.csv(records, file.path(out_dir, paste0("records_", rs$source_id, ".csv")),
                   row.names = FALSE, fileEncoding = "UTF-8")
  utils::write.csv(names_tab, file.path(out_dir, paste0("names_", rs$source_id, ".csv")),
                   row.names = FALSE, fileEncoding = "UTF-8")
  writeLines(log_lines, file.path(out_dir, log_file), useBytes = TRUE)
  cat(sprintf("%s: %d records, %d trait values\n", rs$source_id, nrow(names_tab), nrow(records)))
  invisible(list(records = records, names = names_tab))
}

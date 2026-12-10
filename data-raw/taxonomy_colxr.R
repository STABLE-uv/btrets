# Taxonomic normalization of the names of the records with the Catalogue of
# Life eXtended Release (COL XR), through standardize_taxa() of this package
# (the same function that users apply to their own taxa, so that the nodes of
# the reference and the taxa of the users are classified by the same rules).
#
# Builds, in data-raw/derived/:
#   taxa_colxr.csv      one row per distinct query (name, broad group and
#                       hints) with the answer of standardize_taxa(); it is
#                       also the cache: queries already in it are not sent
#                       again unless BTRETS_COLXR_REFRESH = "true"
#   taxa_colxr_log.md   counts and the names to review
# from data-raw/derived/names_*.csv (written by the scripts of each source),
# with the corrections of data-raw/taxa_manual.csv (misspelt names, checked by
# hand against the closest names given by the COL XR, and names that the COL
# XR places by mistake in another order, sent as their genus): the corrected
# name is the one sent.
#
# Internet (api.gbif.org) is needed only for queries not yet in the cache.
# Run from the package root, after the scripts of the sources, in a UTF-8
# locale:  Rscript data-raw/taxonomy_colxr.R
# Packages used only here: pkgload, curl, jsonlite.

pkgload::load_all(".", export_all = TRUE, quiet = TRUE)

out_dir <- "data-raw/derived"
cache_file <- file.path(out_dir, "taxa_colxr.csv")
refresh <- tolower(Sys.getenv("BTRETS_COLXR_REFRESH", "false")) == "true"

files <- list.files(out_dir, pattern = "^names_.*\\.csv$", full.names = TRUE)
nm <- do.call(rbind, lapply(files, utils::read.csv, stringsAsFactors = FALSE, encoding = "UTF-8"))
key_cols <- c("query", "broad_group", "hint_phylum", "hint_class", "hint_order", "hint_family")
nm$query_key <- do.call(paste, c(lapply(nm[key_cols], function(v) ifelse(is.na(v), "", v)), sep = "|"))
q <- unique(nm[c("query_key", key_cols)])

cached <- if (file.exists(cache_file) && !refresh) {
  utils::read.csv(cache_file, stringsAsFactors = FALSE, encoding = "UTF-8")
} else {
  NULL
}
todo <- if (is.null(cached)) q else q[!q$query_key %in% cached$query_key, , drop = FALSE]
cat(sprintf("%d distinct queries, %d to send\n", nrow(q), nrow(todo)))

manual <- utils::read.csv("data-raw/taxa_manual.csv", stringsAsFactors = FALSE)
# Queries are sent in parts of 1000, and the cache is written after each part,
# so that an interrupted run keeps the answers already received.
parts <- split(seq_len(nrow(todo)), ceiling(seq_len(nrow(todo)) / 1000))
for (p in parts) {
  part <- todo[p, , drop = FALSE]
  sent <- part$query
  fix <- match(sent, manual$query)
  sent[!is.na(fix)] <- manual$corrected[fix[!is.na(fix)]]
  tx <- data.frame(taxon_id = part$query_key, broad_group = part$broad_group,
                   scientific_name = sent, phylum = part$hint_phylum, class = part$hint_class,
                   order = part$hint_order, family = part$hint_family, stringsAsFactors = FALSE)
  res <- withCallingHandlers(standardize_taxa(tx), btrets_warning_not_estimable = function(w) {
    message(conditionMessage(w))
    invokeRestart("muffleWarning")
  })
  new <- data.frame(query_key = res$taxon_id, res[c("broad_group", "scientific_name")],
                    res[c(main_ranks, "col_id", "col_name", "col_rank", "col_status", "match_type",
                          "match_confidence", "col_release", "note")],
                    stringsAsFactors = FALSE)
  new$note[!is.na(fix)] <- append_note(new$note[!is.na(fix)],
                                       paste("name corrected by hand:", part$query[!is.na(fix)], "->",
                                             sent[!is.na(fix)]))
  new$queried_on <- format(Sys.Date())
  cached <- rbind(cached[cached$query_key %in% q$query_key, names(new), drop = FALSE], new)
  utils::write.csv(cached[order(cached$query_key, method = "radix"), ], cache_file, row.names = FALSE,
                   fileEncoding = "UTF-8")
  cat(sprintf("%d of %d queries answered\n", max(p), nrow(todo)))
}
cached <- cached[cached$query_key %in% q$query_key, ]
cached <- cached[order(cached$query_key, method = "radix"), ]
utils::write.csv(cached, cache_file, row.names = FALSE, fileEncoding = "UTF-8")

log_lines <- c("# Taxonomic normalization with the Catalogue of Life (COL XR)", "",
               paste0("Built by `data-raw/taxonomy_colxr.R` on ", format(Sys.Date()), " (",
                      R.version.string, "); ", nrow(cached), " distinct queries; release: ",
                      paste(unique(stats::na.omit(cached$col_release)), collapse = ", "), "."), "",
               "## Match types", "")
tab <- table(cached$match_type)
log_lines <- c(log_lines, sprintf("- %s: %d", names(tab), as.integer(tab)), "", "## Ranks of the answers", "")
tab <- table(cached$col_rank, useNA = "ifany")
log_lines <- c(log_lines, sprintf("- %s: %d", names(tab), as.integer(tab)), "",
               "## Names not found or placed in their genus", "",
               "| Name | Broad group | Match | Note |", "|---|---|---|---|")
rev <- cached[cached$match_type %in% c("none", "higher_rank"), ]
log_lines <- c(log_lines, sprintf("| %s | %s | %s | %s |", rev$scientific_name, rev$broad_group,
                                  rev$match_type, gsub("\\|", "/", rev$note)))
writeLines(log_lines, file.path(out_dir, "taxa_colxr_log.md"), useBytes = TRUE)
cat(sprintf("taxonomy_colxr.R: %d queries; %s\n", nrow(cached),
            paste(sprintf("%s %d", names(table(cached$match_type)), as.integer(table(cached$match_type))),
                  collapse = ", ")))

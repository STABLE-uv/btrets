# Reference tables -------------------------------------------------------------

#' Reference tables of the traits
#'
#' `get_reference()` returns the tables from which [get_traits()] takes its
#' values: the vocabulary of traits and modalities, the nodes of the taxonomy
#' with their trait values, the harmonized records of the sources from which
#' the nodes were computed, and the sources. Use it to inspect what a value
#' rests on.
#'
#' @return A list of class `btrets_reference` with these data frames (and a
#'   list):
#'   * `traits`: one row per trait: `trait`, `trait_type` (`"continuous"`,
#'     `"binary"`, `"categorical"` or `"fuzzy"`), `unit`, `broad_groups` (the
#'     broad groups the trait is defined for, separated by `;`), `source_id`,
#'     `label`, `definition`, and the number of species and genera with data
#'     (`n_species`, `n_genera`).
#'   * `modalities`: the categories of the categorical traits and the
#'     modalities of the fuzzy-coded traits: `trait`, `modality`, `label` and
#'     `position` (order within the trait).
#'   * `nodes`: one row per trait and node of the taxonomy with data:
#'     `node_id`, `trait`, `level` (`"species"`, `"genus"`, `"family"`,
#'     `"order"`, `"class"` or `"phylum"`), `name`, `kingdom`, `path` (names
#'     from the kingdom down to the node, separated by `|`), `value` (for
#'     continuous traits, the geometric mean, in the unit of the trait; for
#'     binary traits, the proportion; `NA` for the others), `n_values` (values
#'     averaged: records in a species node, child nodes in the others, or the
#'     records identified at the rank of the node when none of its children has
#'     data), `sd_log10` (continuous traits: standard deviation of the log10
#'     of those values), `resolution` (taxonomic levels at which the sources
#'     resolved the data below the node, separated by `;`; `"unknown"` for data
#'     from expert consultation) and `sources` (`source_id`, separated by `;`).
#'   * `node_values`: the values of the categorical and fuzzy-coded traits by
#'     node (`node_id`) and `modality`; modalities without a row have the
#'     value 0.
#'   * `records`: the harmonized records: `record_id`, `trait`, `modality`
#'     and `value` (continuous traits in their unit; binary traits 0 or 1;
#'     categorical traits 1 for the category of the record; fuzzy-coded traits
#'     the affinities of the source divided by their sum).
#'   * `record_taxa`: one row per record: `record_id`, `source_id`,
#'     `original_name` (as in the source), `query` (the name looked up),
#'     `col_id`, `col_name`, `level` and the classification (`kingdom` to
#'     `species`) in the Catalogue of Life eXtended Release, `resolution`,
#'     `match_type` and `note` (of [standardize_taxa()]).
#'   * `sources`: `source_id`, `citation`, `doi`, `licence`.
#'   * `info`: `data_version`, `built_on`, `col_release` (release of the
#'     Catalogue of Life eXtended Release used for the taxonomy) and
#'     `r_version`.
#'
#' @details
#' The tables were built outside the package (`data-raw/` in the source
#' repository): each source is read and harmonized to the vocabulary of the
#' package, its names are matched with the Catalogue of Life eXtended Release
#' by [standardize_taxa()], and the value of every node is computed from the
#' bottom up. A species node is the mean of its records. A node of a higher
#' rank is the mean of its children with data (the nodes of the next rank
#' below it in the classification), each child with the same weight, or, when
#' none of its children has data, the mean of the records identified at its
#' rank (such as "Genus sp."). Means are geometric for continuous traits and
#' arithmetic for the others, so the value of a binary trait is a proportion
#' and that of a categorical or fuzzy-coded trait a profile that sums to 1.
#'
#' @export
#' @examples
#' ref <- get_reference()
#' ref
#' ref$traits[, c("trait", "trait_type", "unit", "n_species", "n_genera")]
#' head(ref$nodes[ref$nodes$level == "family", c("trait", "name", "value", "n_values")])
get_reference <- function() {
  structure(ref_tables, class = "btrets_reference")
}

#' @export
print.btrets_reference <- function(x, ...) {
  check_dots_empty(...)
  cat("<btrets_reference> data version ", x$info$data_version, ", built on ", x$info$built_on,
      "; taxonomy of the ", x$info$col_release, "\n", sep = "")
  tr <- x$traits
  for (s in x$sources$source_id) {
    t <- tr[tr$source_id == s, ]
    n_rec <- sum(x$record_taxa$source_id == s)
    cat(sprintf("  %-22s %4d records; %2d traits (%s) for %s\n", s, n_rec, nrow(t),
                paste(sprintf("%d %s", as.integer(table(factor(t$trait_type, levels = trait_type_levels))),
                              trait_type_levels)[table(factor(t$trait_type, levels = trait_type_levels)) > 0],
                      collapse = ", "),
                paste(unique(unlist(strsplit(t$broad_groups, ";", fixed = TRUE))), collapse = ", ")))
  }
  n <- table(factor(x$nodes$level, levels = node_levels))
  cat("Nodes (trait x taxon): ", paste(sprintf("%s %d", names(n), as.integer(n)), collapse = ", "),
      "\n", sep = "")
  invisible(x)
}

# Reference given to a function: the default one or an object of the same
# class.
check_reference <- function(reference, arg = "reference", call = sys.call(-1)) {
  if (!inherits(reference, "btrets_reference")) {
    abort_input(sprintf(
      "`%s` must be the result of get_reference(), not %s.", arg, describe_value(reference)
    ), call = call)
  }
  invisible(reference)
}

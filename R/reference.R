# Reference tables -------------------------------------------------------------

#' Reference tables of the traits
#'
#' `get_reference()` returns the tables from which [get_traits()] takes its
#' values: the vocabulary of traits and modalities, the nodes of the taxonomy
#' with the estimates of the models of the traits, the variance components of
#' those models, the harmonized records of the sources to which they were
#' fitted, and the sources. Use it to inspect what a value rests on.
#'
#' @return A list of class `btrets_reference` with these data frames (and a
#'   list):
#'   * `traits`: one row per trait: `trait`, `trait_type` (`"continuous"`,
#'     `"binary"`, `"categorical"` or `"fuzzy"`), `unit`, `mean` (continuous
#'     traits: `"geometric"` or `"arithmetic"`), `broad_groups` (the broad
#'     groups the trait is defined for, separated by `;`), `source_id` (the
#'     sources that feed the trait, separated by `;`), `label`, `definition`,
#'     `scale` of the model (`"log10"` for the continuous traits with geometric
#'     means, `"linear"` for the others), `lowest_level` (the lowest level with
#'     random intercepts in the model: the data do not resolve the levels
#'     below it), `within_taxon` (whether the variation between records of a
#'     taxon is estimated), and the number of records, species and genera with
#'     data (`n_records`, `n_species`, `n_genera`).
#'   * `modalities`: the categories of the categorical traits and the
#'     modalities of the fuzzy-coded traits: `trait`, `modality`, `label` and
#'     `position` (order within the trait).
#'   * `nodes`: one row per trait and node of the taxonomy with data, from the
#'     kingdom down to `lowest_level`, and a root per trait: `node_id`,
#'     `trait`, `level` (`"species"`, `"genus"`, `"family"`, `"order"`,
#'     `"class"`, `"phylum"`, `"kingdom"` or `"root"`), `name` (`"all"` for the
#'     root), `kingdom`, `path` (names from the kingdom down to the node,
#'     separated by `|`), `value` (the estimate of the model for the node, or
#'     the mean of its own records for the nodes of `lowest_level`, on the
#'     scale of the trait: \eqn{10^\eta}{10^eta} on the log10 scale, the
#'     geometric mean; the arithmetic mean or the probability of a binary
#'     trait on the linear scale; `NA` for categorical and fuzzy-coded traits,
#'     whose estimates are in `node_values`), `pev` (its conditional variance,
#'     on the scale of the model), `b` (the weight of the estimate of its
#'     parent in its own, for the joint draws of
#'     [simulate()][simulate.btrets_traits()]: given the parent, the node has
#'     mean `value` + `b` (parent - its `value`) and variance `pev` - `b`^2
#'     `pev` of the parent; 0 at the level with fixed intercepts and for the
#'     nodes that keep the mean of their own records; `NA` at the root),
#'     `vfun` (binary traits: the variance function of the node,
#'     \eqn{p(1-p)}{p (1 - p)} at its estimate, at least \eqn{10^{-6}}{1e-6},
#'     which scales the variances of the levels below it; see
#'     [get_traits()]), `estimable` (`FALSE` above the level with
#'     fixed intercepts, where the model gives no estimate), `n_records`
#'     (records below the node), `resolution` (taxonomic levels at which the
#'     sources resolved the data below the node, separated by `;`; `"tribe"`
#'     and `"subfamily"` for data coded at those levels, records of their
#'     family; `"unknown"` for data from expert consultation) and `sources`
#'     (`source_id`, separated by `;`).
#'   * `node_values`: the estimates (`value`, between 0 and 1), conditional
#'     variances (`pev`) and variance functions (`vfun`) of the categories and
#'     modalities of the categorical and fuzzy-coded traits by node
#'     (`node_id`) and `modality`; modalities without a row have estimate 0
#'     and variance 0 (an observed 0 taken as known).
#'   * `components`: the variance components of the models: one row per
#'     `trait`, `modality` (`NA` for continuous and binary traits) and `level`
#'     (`"kingdom"` to `"species"`, and `"within"`, the variation between
#'     records of a taxon), with `role` (`"random"`, `"fixed"`, `"none"`: a
#'     level whose variation cannot be estimated, or `"finer"`: below the
#'     lowest random level), `df` (nodes that the level adds to the level
#'     above; for `"within"`, records minus nodes of the lowest random
#'     level), `variance` (on the scale of the model; `Inf` for the fixed level) and,
#'     for the random levels of binary, categorical and fuzzy-coded traits,
#'     `vmean`: the mean of the variance function over the parents of the
#'     nodes of the level (for `"within"`, over the taxa of the records), by
#'     which the variance function of a node is divided to scale the variance
#'     of the level below it (see [get_traits()]).
#'   * `records`: the harmonized records: `record_id`, `trait`, `modality`
#'     and `value` (continuous traits in their unit; binary traits 0 or 1;
#'     categorical traits 1 for the category of the record; fuzzy-coded traits
#'     the affinities of the source divided by their sum).
#'   * `record_taxa`: one row per record: `record_id`, `source_id`,
#'     `broad_group`, `original_name` (as in the source), `query` (the name
#'     looked up),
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
#' package, and its names are matched with the Catalogue of Life eXtended
#' Release by [standardize_taxa()]. For each trait (and each category or
#' modality), a hierarchical model with random intercepts for the nested
#' taxonomic levels (see [get_traits()]) was fitted by REML (Patterson and
#' Thompson 1971) to the records of all its sources (a trait fed by several
#' sources pools their records). The restricted likelihood was computed
#' exactly on the tree of the taxa, as the likelihood with flat priors on the
#' fixed intercepts (Harville 1974): the fits are those of *lme4* (Bates et al.
#' 2015), which cannot fit the many categories and modalities whose records of
#' a taxon never differ (their variation between records is then 0). Every record has a path from the kingdom to the species: a rank
#' missing in the middle of a classification is a node of its own, and a
#' record identified above the species (such as "Navicula sp.", or a genus
#' coded as a whole) is a species of its own, unknown, of its taxon. The
#' estimate of every node and its conditional variance were then computed
#' exactly on the tree of the taxa (the BLUPs of the model with the GLS
#' estimates of the fixed intercepts, and their prediction error variances,
#' Henderson 1975).
#'
#' @references
#' Patterson HD, Thompson R (1971). Recovery of inter-block information when
#' block sizes are unequal. *Biometrika* 58: 545-554.
#' \doi{10.1093/biomet/58.3.545}
#'
#' Harville DA (1974). Bayesian inference for variance components using only
#' error contrasts. *Biometrika* 61: 383-385. \doi{10.1093/biomet/61.2.383}
#'
#' Henderson CR (1975). Best linear unbiased estimation and prediction under a
#' selection model. *Biometrics* 31: 423-447. \doi{10.2307/2529430}
#'
#' Bates D, Mächler M, Bolker B, Walker S (2015). Fitting linear mixed-effects
#' models using *lme4*. *Journal of Statistical Software* 67(1): 1-48.
#' \doi{10.18637/jss.v067.i01}
#'
#' @export
#' @examples
#' ref <- get_reference()
#' ref
#' ref$traits[, c("trait", "trait_type", "unit", "lowest_level", "n_species")]
#' head(ref$nodes[ref$nodes$level == "family", c("trait", "name", "value", "pev", "n_records")])
#' ref$components[ref$components$trait == "cell_biovolume_um3", c("level", "role", "df", "variance")]
get_reference <- function() {
  structure(ref_tables, class = "btrets_reference")
}

#' @export
print.btrets_reference <- function(x, ...) {
  check_dots_empty(...)
  cat("<btrets_reference> data version ", x$info$data_version, ", built on ", x$info$built_on,
      "; taxonomy of the ", x$info$col_release, "\n", sep = "")
  tr <- x$traits
  rt <- x$record_taxa
  w <- max(nchar(x$sources$source_id))
  for (s in x$sources$source_id) {
    t <- tr[vapply(strsplit(tr$source_id, ";", fixed = TRUE), function(v) s %in% v, logical(1)), ]
    n_type <- table(factor(t$trait_type, levels = trait_type_levels))
    groups <- broad_group_levels[broad_group_levels %in% rt$broad_group[rt$source_id == s]]
    cat(sprintf("  %-*s %5d records; %2d traits (%s) for %s\n", w, s, sum(rt$source_id == s), nrow(t),
                paste(sprintf("%d %s", as.integer(n_type), trait_type_levels)[n_type > 0], collapse = ", "),
                paste(groups, collapse = ", ")))
  }
  n <- table(factor(x$nodes$level[x$nodes$level != "root"], levels = setdiff(node_levels, "root")))
  cat("Nodes (trait x taxon): ", paste(sprintf("%s %d", names(n), as.integer(n)), collapse = ", "),
      "\n", sep = "")
  n_models <- length(unique(paste(x$components$trait, x$components$modality)))
  cat(sprintf("Models: %d (%d traits; one per category or modality of the categorical and fuzzy-coded traits)\n",
              n_models, nrow(tr)))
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

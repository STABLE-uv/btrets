# Traits of a list of taxa ------------------------------------------------------------

#' Traits available in the reference
#'
#' `list_traits()` describes the traits of the reference: their type, unit,
#' mean, the broad groups they are defined for, their modalities, their
#' sources and how their model resolves the taxa.
#'
#' @param broad_group `NULL` (default: all traits) or one broad group
#'   (`"phytoplankton"`, `"bacterioplankton"`, `"zooplankton"`,
#'   `"macroinvertebrate"`, `"fish"` or `"amphibian"`): only the traits defined
#'   for it.
#' @param reference Reference tables, from [get_reference()] (default).
#'
#' @return A data frame with one row per trait, in the order of the reference:
#'   `trait`, `trait_type` (`"continuous"`, `"binary"`, `"categorical"` or
#'   `"fuzzy"`), `unit` of the values that [get_traits()] returns, `mean`
#'   (continuous traits: `"geometric"`, modelled on the log10 scale, or
#'   `"arithmetic"`, on the linear scale, for ratios, counts and positions that
#'   can be 0; `NA` for the other traits, whose values are proportions or
#'   affinities on the linear scale), `broad_groups` (separated by `;`),
#'   `modalities` (categories or fuzzy modalities, separated by `;`; `NA` for
#'   continuous and binary traits), `label`, `definition`, `source_id` (the
#'   sources that feed the trait, separated by `;`), `lowest_level` (the lowest
#'   taxonomic level that the data of the trait resolve: below it, a taxon takes
#'   the value of its node at that level, as the species of a trait coded by
#'   genus), `within_taxon` (whether the variation between records of a taxon
#'   is estimated, or the records of a taxon are taken as known), and the
#'   number of records, species and genera with data (`n_records`,
#'   `n_species`, `n_genera`). Zero rows if no trait is defined for
#'   `broad_group`.
#'
#' @export
#' @examples
#' list_traits("phytoplankton")[, c("trait", "trait_type", "unit", "n_species")]
#' list_traits("macroinvertebrate")[, c("trait", "lowest_level", "modalities")]
list_traits <- function(broad_group = NULL, reference = get_reference()) {
  if (!is.null(broad_group)) check_choice(broad_group, broad_group_levels)
  check_reference(reference)
  tr <- reference$traits
  m <- reference$modalities
  mods <- vapply(tr$trait, function(t) {
    v <- m$modality[m$trait == t]
    if (length(v)) paste(v[order(m$position[m$trait == t])], collapse = ";") else NA_character_
  }, character(1), USE.NAMES = FALSE)
  out <- data.frame(trait = tr$trait, trait_type = tr$trait_type, unit = tr$unit, mean = tr$mean,
                    broad_groups = tr$broad_groups, modalities = mods, label = tr$label,
                    definition = tr$definition, source_id = tr$source_id,
                    lowest_level = tr$lowest_level, within_taxon = tr$within_taxon,
                    n_records = tr$n_records, n_species = tr$n_species, n_genera = tr$n_genera,
                    stringsAsFactors = FALSE)
  if (!is.null(broad_group)) out <- out[trait_applies(out$broad_groups, broad_group), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Traits of a list of taxa
#'
#' `get_traits()` gives the traits of each taxon of `taxa` from the
#' hierarchical models of the reference: for each trait, a mean and a standard
#' deviation, and a prediction interval, from the taxon's own records or, when
#' it has none, from its closest relatives with data (its genus, then its
#' family...). The further the relatives, the larger the standard deviation.
#' Every value comes with the level and name of the node it was taken from and
#' the sources behind it.
#'
#' @param taxa A data frame with one row per taxon: `taxon_id` (unique; text
#'   or numbers), `broad_group` (`"phytoplankton"`, `"bacterioplankton"`,
#'   `"zooplankton"`, `"macroinvertebrate"`, `"fish"` or `"amphibian"`) and the
#'   classification in columns `kingdom`, `phylum`, `class`, `order`, `family`,
#'   `genus` and `species` (the binomial, "Genus epithet"), as returned by
#'   [standardize_taxa()]; missing columns are taken as unknown. The rank of a
#'   taxon is its lowest rank with a name. Other columns are ignored, except
#'   `scientific_name`, which is copied to the result.
#' @param traits `NULL` (default: for each taxon, the traits defined for its
#'   broad group) or a character vector of traits (see [list_traits()]).
#' @param max_level Highest taxonomic level from which values may be taken:
#'   `"species"`, `"genus"`, `"family"`, `"order"`, `"class"`, `"phylum"`,
#'   `"kingdom"` or `"root"` (default: no limit, as in *bmassa*; the root is all
#'   the taxa with data for the trait). The standard deviation already grows
#'   with the levels taken from relatives; a lower `max_level` leaves the
#'   taxa with distant relatives without values.
#' @param level Level of the prediction intervals (default 0.95).
#' @param reference Reference tables, from [get_reference()] (default).
#'
#' @return A data frame of class `btrets_traits` with one row per taxon,
#'   trait and modality (one row per taxon and trait for continuous and binary
#'   traits, and for the traits that could not be given), in the order of
#'   `taxa`, then of the traits and modalities of the reference. Columns:
#'   * `taxon_id`, `broad_group` and `scientific_name` (if in `taxa`).
#'   * `trait`, `trait_type` (`"continuous"`, `"binary"`, `"categorical"` or
#'     `"fuzzy"`) and `modality` (category or fuzzy modality; `NA` for
#'     continuous and binary traits).
#'   * `value`: the mean predicted for the taxon. For continuous traits, in
#'     `unit`: the geometric mean (`sd_scale = "log10"`: \eqn{10^\eta}{10^eta})
#'     or the arithmetic mean, as given by `mean` in [list_traits()]; for
#'     binary traits, the probability that the taxon has the trait; for
#'     categorical traits, the probability of each category; for fuzzy-coded
#'     traits, the affinity for each modality (the categories and modalities of
#'     a taxon sum to 1).
#'   * `unit`: the unit of the trait (see [list_traits()]): a unit of measure
#'     (such as `"um3"`, `"mm"`, `"g"` or `"years"`), `"count"` or `"ratio"`
#'     for continuous traits; `"proportion"` for binary and categorical
#'     traits; `"affinity"` for fuzzy-coded traits.
#'   * `sd`, `sd_scale`: the standard deviation of the prediction, on the scale
#'     of the model: `"log10"` (the SD of the log10 of the value) for the
#'     continuous traits averaged with geometric means, `"linear"` (in `unit`,
#'     or as a proportion or affinity) for the others.
#'   * `lower`, `upper`, `level`: the prediction interval at `level`, in
#'     `unit` (cut at 0 for continuous traits on the linear scale, and at 0 and
#'     1 for proportions and affinities).
#'   * `interval` (`"prediction"`) and `uncertainty`: the components in `sd`,
#'     separated by `;`: `"parameter"` (the estimate of the node, smaller the
#'     more records below it), `"between_taxa"` (the variation of the levels
#'     below the node: the taxon's own genus, species... when they have no
#'     data), `"within_taxon"` (the variation between records of a taxon:
#'     varieties, subspecies, sources); `"none"` when the value of the sources
#'     is taken as known (see Details).
#'   * `match_level`, `match_name`: level and name of the node the value comes
#'     from (`match_level` above the rank of the taxon: the value of its
#'     relatives; `"root"`, `"all"`: all the taxa with data for the trait).
#'   * `n_records`: records of the sources below the node.
#'   * `resolution`: taxonomic levels at which the sources resolved the data
#'     below the node (separated by `;`; `"tribe"` and `"subfamily"` for data
#'     coded at those levels, which are records of their family; `"unknown"`
#'     for data from expert consultation).
#'   * `sources`: `source_id` of the sources below the node (see
#'     [cite_sources()]).
#'   * `status`: `"estimated"`, `"not_estimable"` (no data for the taxon or its
#'     relatives up to `max_level`, a classification that cannot be matched,
#'     or relatives too distant for the model: see Details) or
#'     `"not_applicable"` (trait not defined for the broad group of the
#'     taxon); `reason` says why a value is missing.
#'
#'   The settings (`max_level`, `level`, version of the reference) are in the
#'   attribute `"settings"`, and the classification of the taxa and the node
#'   of each value, for [simulate()][simulate.btrets_traits()], in the
#'   attribute `"matching"`. Zero rows of `taxa` give zero rows with these
#'   columns.
#'
#' @details
#' **Model.** For each trait, and each category or modality of the
#' categorical and fuzzy-coded traits, the reference holds a hierarchical
#' model fitted to the records of the sources, as the models of typical masses
#' of *bmassa*:
#' \deqn{y = \mu + a_{kingdom} + a_{phylum} + \dots + a_{species} + e}{y = mu + a_kingdom + a_phylum + ... + a_species + e}
#' with \eqn{y} the log10 of the value (traits averaged with geometric means),
#' the value (those averaged with arithmetic means), 0 or 1 (binary traits),
#' the indicator of a category, or the affinity of a record divided by its
#' sum (fuzzy-coded traits); random intercepts
#' \eqn{a_\ell \sim N(0, \sigma^2_\ell)}{a_l ~ N(0, s2_l)} for the levels with
#' at least ten taxa more than the level above; fixed intercepts for the
#' lowest level above them that holds fewer (such as the three orders of
#' amphibians); and \eqn{e \sim N(0, \sigma^2_{within})}{e ~ N(0, s2_within)},
#' the variation between records of a taxon, when thirty or more records
#' repeat a taxon and they are at least a tenth of the taxa of the lowest
#' level (otherwise the records of a taxon are averaged and taken as
#' known).
#' The variances were fitted by REML (see [get_reference()]). For a
#' taxon matched to node \eqn{j}, the trait is predicted as
#' \deqn{y \sim N(\eta_j,\ \tau^2), \quad \tau^2 = V_j + \sum_{\ell\ \mathrm{missing}} \sigma^2_\ell + \sigma^2_{within}}{y ~ N(eta_j, tau^2), tau^2 = V_j + sum(s2_l, missing levels) + s2_within}
#' where \eqn{\eta_j} is the estimate of the node (the path from the root: the
#' fixed intercepts plus the random effects of the node and its ancestors; for
#' a taxon with records of its own, see below), \eqn{V_j} its conditional
#' variance and the sum runs over the random levels below the node (the
#' taxon's own genus and species, when they have no data).
#'
#' **Binary, categorical and fuzzy-coded traits** (version 0.6.0). A
#' probability or an affinity near 0 or 1 varies less between taxa than one
#' near 0.5, as the variance \eqn{p(1-p)} of a binomial variable: the
#' variances of the levels below the node, and between records, scale with
#' the variance function of the node at its estimate,
#' \eqn{v_j = \eta_j (1 - \eta_j)}{v_j = eta_j (1 - eta_j)} (at least
#' \eqn{10^{-6}}{1e-6}):
#' \deqn{\tau^2 = V_j + v_j \sum_{\ell\ \mathrm{missing}} \frac{\sigma^2_\ell}{\bar v_\ell} + v_j \frac{\sigma^2_{within}}{\bar v_{within}}}{tau^2 = V_j + v_j sum(s2_l / vbar_l, missing levels) + v_j s2_within / vbar_within}
#' with \eqn{\bar v_\ell}{vbar_l} the mean of \eqn{v} over the parents of
#' the nodes of level \eqn{\ell} in the data (for the records, over their
#' taxa; `vmean` in the `components` of [get_reference()]), so that
#' \eqn{\sigma^2_\ell}{s2_l} is the variance of the level for a typical node.
#' A taxon of a node near 0 or 1 gets a small SD, one of a node near 0.5 the
#' largest. The variances are fitted as for the other traits; scaled in this
#' way, the intervals of the taxa left out one at a time hold about 95 \% of
#' them whatever the probability (`vignette("validation", package =
#' "btrets")`).
#' `value` is \eqn{\eta_j}{eta_j} (\eqn{10^{\eta_j}}{10^eta_j} on the log10
#' scale), `sd` is \eqn{\tau}{tau} and the interval
#' \eqn{\eta_j \pm z\tau}{eta_j +/- z tau} (back-transformed on the log10
#' scale). The categories and modalities have models of their own: their
#' means, kept between 0 and 1, are divided by their sum (a change of a few
#' hundredths at most), and their SDs are those of each model.
#'
#' A taxon with records of its own, at the lowest level resolved by the data
#' of the trait (`lowest_level` in [list_traits()]: the species, or the genus
#' of a trait coded by genus), keeps the mean of its \eqn{n} records, with
#' \eqn{V_j = \sigma^2_{within}/n}{V_j = s2_within / n} (times
#' \eqn{v_j/\bar v_{within}}{v_j / vbar_within} for binary, categorical and
#' fuzzy-coded traits, with \eqn{v_j} at the estimate of the model for the
#' taxon): its SD is that of a new record of the taxon. Where the variation between records of a taxon is
#' not estimated (most sources give one record per taxon), the records are
#' taken as known: `sd = 0` and `uncertainty = "none"`. The model gives the
#' values of the other taxa, from their relatives. The levels below
#' `lowest_level` add nothing: a species of a genus coded as a whole takes the
#' value of its genus.
#'
#' **Matching.** For a taxon, `get_traits()` takes, for each trait, the first
#' node with data from its own rank up to `max_level`. Nodes are matched by
#' level, name and kingdom; without a kingdom, a name present in several
#' kingdoms is not matched (`"not_estimable"`). A missing value in the
#' classification of a taxon only skips that level (it is then one of the
#' missing levels of the sum). A value needs the variances of the levels it
#' crosses: a taxon whose node at the level with fixed intercepts is not in the
#' data (a fish of a class without data), or that crosses a level with too few
#' taxa to estimate its variance, is `"not_estimable"`.
#'
#' **Simulation.** The values of taxa that share relatives are correlated:
#' they rest on the estimates of the same nodes. To carry the uncertainty of
#' the traits to an analysis of several taxa, use
#' [simulate()][simulate.btrets_traits()]: joint draws of all the values, with
#' the errors that the models share between taxa (normal on the scale of the
#' model for continuous traits, beta for binary traits, Dirichlet for the
#' categories and modalities of a taxon).
#'
#' @section Missing values and zeros:
#' A value of 0 (a binary trait absent, a category or modality without
#' affinity) is a datum, not a missing value. Traits without data are never
#' filled with zeros: they are rows with `value = NA`, `status` and `reason`.
#'
#' @references
#' Henderson CR (1975). Best linear unbiased estimation and prediction under a
#' selection model. *Biometrics* 31: 423-447. \doi{10.2307/2529430}
#'
#' Rimet F, Druart J-C (2018). A trait database for Phytoplankton of temperate
#' lakes. *Annales de Limnologie - International Journal of Limnology* 54: 18.
#' \doi{10.1051/limn/2018009}
#'
#' Reynolds CS, Huszar V, Kruk C, Naselli-Flores L, Melo S (2002). Towards a
#' functional classification of the freshwater phytoplankton. *Journal of
#' Plankton Research* 24: 417-428. \doi{10.1093/plankt/24.5.417}
#'
#' Padisák J, Crossetti LO, Naselli-Flores L (2009). Use and misuse in the
#' application of the phytoplankton functional classification: a critical
#' review with updates. *Hydrobiologia* 621: 1-19.
#' \doi{10.1007/s10750-008-9645-0}
#'
#' Kruk C, Huszar VLM, Peeters ETHM, Bonilla S, Costa L, Lürling M, Reynolds
#' CS, Scheffer M (2010). A morphological classification capturing functional
#' variation in phytoplankton. *Freshwater Biology* 55: 614-627.
#' \doi{10.1111/j.1365-2427.2009.02298.x}
#'
#' Poff NL, Olden JD, Vieira NKM, Finn DS, Simmons MP, Kondratieff BC (2006).
#' Functional trait niches of North American lotic insects: traits-based
#' ecological applications in light of phylogenetic relationships. *Journal of
#' the North American Benthological Society* 25: 730-755.
#' \doi{10.1899/0887-3593(2006)025[0730:FTNONA]2.0.CO;2}
#'
#' @seealso [check_coverage()] for the level each trait would come from,
#'   [pivot_traits()] for a table with one row per taxon,
#'   [simulate()][simulate.btrets_traits()] for joint draws of the values,
#'   [cite_sources()] for the sources to cite.
#' @export
#' @examples
#' tr <- get_traits(example_taxa)
#' tr
#' d <- as.data.frame(tr)
#' d[d$taxon_id == "t02" & d$trait %in% c("cell_biovolume_um3", "colonial"),
#'   c("trait", "value", "sd", "sd_scale", "lower", "upper", "match_level")]
#' # The SD grows when the value comes from relatives:
#' d[d$trait == "max_body_length_cm" & d$status == "estimated",
#'   c("scientific_name", "value", "sd", "match_level", "uncertainty")]
#' # Only from the taxa themselves or their genus:
#' tr_genus <- get_traits(example_taxa, traits = "max_body_size", max_level = "genus")
#' unique(as.data.frame(tr_genus)[, c("taxon_id", "match_level", "status")])
get_traits <- function(taxa, traits = NULL, max_level = "root", level = 0.95, reference = get_reference()) {
  check_data_frame(taxa)
  check_reference(reference)
  check_choice(max_level, node_levels)
  check_level(level)
  if (!is.null(traits)) check_traits_arg(traits, reference)
  tx <- check_taxa_table(taxa)
  m <- match_taxa_traits(tx, traits, max_level, reference)
  out <- expand_values(m, level, reference)
  if ("scientific_name" %in% names(tx)) {
    out <- cbind(out[c("taxon_id", "broad_group")],
                 scientific_name = tx$scientific_name[match(out$taxon_id, tx$taxon_id)],
                 out[setdiff(names(out), c("taxon_id", "broad_group"))], stringsAsFactors = FALSE)
  }
  rownames(out) <- NULL
  attr(out, "settings") <- list(max_level = max_level, level = level,
                                data_version = reference$info$data_version,
                                col_release = reference$info$col_release)
  # For simulate(): the classification of the taxa and the node of each pair
  # of taxon and trait estimated.
  est <- m$status == "estimated"
  attr(out, "matching") <- list(
    taxa = tx[c("taxon_id", main_ranks)],
    node_id = stats::setNames(reference$nodes$node_id[m$node[est]],
                              paste(m$taxon_id[est], m$trait[est], sep = "\u001f")))
  class(out) <- c("btrets_traits", "data.frame")
  n_ne <- sum(m$status == "not_estimable")
  if (n_ne > 0L) {
    warn_not_estimable(sprintf(paste(
      "%d of %d combinations of taxon and trait could not be estimated (no data up to the %s,",
      "relatives too distant for the model, or a classification that cannot be matched);",
      "see `status` and `reason`."), n_ne, sum(m$status != "not_applicable"), max_level))
  }
  out
}

#' @export
print.btrets_traits <- function(x, ...) {
  check_dots_empty(...)
  d <- as.data.frame(x)
  s <- attr(x, "settings")
  pairs <- d[!duplicated(paste(d$taxon_id, d$trait, sep = "\u001f")), , drop = FALSE]
  cat(sprintf("<btrets_traits> %d taxa, %d traits; max_level = %s, level = %s; reference %s (%s)\n",
              length(unique(d$taxon_id)), length(unique(stats::na.omit(d$trait))), s$max_level,
              format(s$level), s$data_version, s$col_release))
  est <- pairs$status == "estimated"
  lv <- table(factor(pairs$match_level[est], levels = node_levels))
  lv <- lv[lv > 0]
  cat(sprintf("  %d of %d combinations of taxon and trait estimated%s\n", sum(est),
              sum(pairs$status != "not_applicable"),
              if (length(lv)) paste0(" (from ", paste(sprintf("%s %d", names(lv), as.integer(lv)),
                                                      collapse = ", "), ")") else ""))
  if (any(est)) {
    u <- pairs$uncertainty[est]
    rel <- grepl("between_taxa", u, fixed = TRUE)
    cat(sprintf(paste("  mean, sd and %s%% prediction interval: from own records %d (taken as known, sd = 0: %d),",
                      "from relatives %d\n"), format(100 * s$level), sum(!rel), sum(u == "none"), sum(rel)))
  }
  if (any(pairs$status == "not_estimable")) {
    cat(sprintf("  not estimable: %d\n", sum(pairs$status == "not_estimable")))
  }
  if (any(pairs$status == "not_applicable")) {
    cat(sprintf("  not applicable (trait not defined for the broad group): %d\n",
                sum(pairs$status == "not_applicable")))
  }
  cat("Use as.data.frame() for the table, pivot_traits() for one row per taxon and cite_sources() for the sources.\n")
  invisible(x)
}

#' @export
as.data.frame.btrets_traits <- function(x, ...) {
  attr(x, "settings") <- NULL
  attr(x, "matching") <- NULL
  class(x) <- "data.frame"
  x
}

# Internal ------------------------------------------------------------------------

# Whether a trait (broad groups separated by ";") is defined for a broad group.
trait_applies <- function(broad_groups, group) {
  vapply(strsplit(broad_groups, ";", fixed = TRUE), function(g) group %in% g, logical(1))
}

check_traits_arg <- function(traits, reference, call = sys.call(-1)) {
  if (!is.character(traits) || length(traits) == 0L || anyNA(traits)) {
    abort_input(sprintf("`traits` must be NULL or a character vector of traits, not %s.",
                        describe_value(traits)), call = call)
  }
  bad <- setdiff(traits, reference$traits$trait)
  if (length(bad)) {
    abort_input(sprintf("Unknown %s: %s. See list_traits() for the traits of the reference.",
                        if (length(bad) == 1L) "trait" else "traits",
                        format_items(quote_items(bad), max = 10L)), call = call)
  }
  if (anyDuplicated(traits)) {
    abort_input(sprintf("`traits` has duplicated values: %s.",
                        format_items(quote_items(unique(traits[duplicated(traits)])))), call = call)
  }
  invisible(traits)
}

# The table of taxa as a plain data frame with text columns `taxon_id`,
# `broad_group`, the ranks (NA when missing or empty) and `scientific_name`.
check_taxa_table <- function(taxa, arg = "taxa", call = sys.call(-1)) {
  check_columns(taxa, c("taxon_id", "broad_group"), arg = arg, call = call)
  tx <- as_plain_data_frame(taxa)
  id <- tx$taxon_id
  if (!(is.character(id) || is.factor(id) || is.numeric(id))) {
    abort_input(sprintf("Column 'taxon_id' of `%s` must be text or numbers, not %s.", arg,
                        class(id)[1L]), call = call)
  }
  if (anyNA(id)) {
    abort_input(sprintf("Column 'taxon_id' of `%s` has missing values in %s.", arg,
                        format_rows(which(is.na(id)))), rows = which(is.na(id)), call = call)
  }
  tx$taxon_id <- as.character(id)
  check_unique_key(tx, "taxon_id", arg = arg, call = call)
  check_text_column(tx, "broad_group", arg, call = call)
  tx$broad_group <- as_text(tx$broad_group)
  check_values_in(tx, "broad_group", broad_group_levels, allow_na = FALSE, arg = arg, call = call)
  present <- intersect(main_ranks, names(tx))
  if (!length(present)) {
    abort_input(sprintf(paste(
      "`%s` has no classification: it needs some of the columns %s. Run standardize_taxa()",
      "on a table with `taxon_id`, `broad_group` and `scientific_name` to get them."),
      arg, format_items(quote_items(main_ranks), max = Inf)), call = call)
  }
  for (r in main_ranks) {
    if (!r %in% names(tx)) {
      tx[[r]] <- rep(NA_character_, nrow(tx))
      next
    }
    check_text_column(tx, r, arg, allow_na = TRUE, call = call)
    v <- trimws(gsub("\\s+", " ", as_text(tx[[r]])))
    v[!is.na(v) & !nzchar(v)] <- NA_character_
    tx[[r]] <- v
  }
  one_word <- which(!is.na(tx$species) & !grepl(" ", tx$species, fixed = TRUE))
  if (length(one_word)) {
    abort_input(sprintf(paste(
      "Column 'species' of `%s` must hold the binomial (\"Genus epithet\"), as standardize_taxa()",
      "gives it; %s %s a single word."), arg, format_rows(one_word),
      if (length(one_word) == 1L) "has" else "have"), rows = one_word, call = call)
  }
  if ("scientific_name" %in% names(tx)) {
    check_text_column(tx, "scientific_name", arg, allow_na = TRUE, call = call)
    tx$scientific_name <- as_text(tx$scientific_name)
  }
  tx
}

# One row per taxon and trait: the node used (or why none), in the order of
# the taxa and of the traits of the reference.
match_taxa_traits <- function(tx, traits, max_level, reference) {
  tr <- reference$traits
  nodes <- reference$nodes
  n <- nrow(tx)
  if (n == 0L) {
    return(empty_match())
  }
  # Pairs of taxon and trait: with `traits = NULL`, the traits defined for the
  # broad group of each taxon (one row with trait NA when there are none);
  # otherwise every trait asked for, with whether it applies.
  sel <- if (is.null(traits)) tr$trait else tr$trait[tr$trait %in% traits]
  groups <- unique(tx$broad_group)
  ok_by_group <- lapply(stats::setNames(groups, groups), function(g) {
    trait_applies(tr$broad_groups[match(sel, tr$trait)], g)
  })
  ok <- ok_by_group[tx$broad_group]
  if (is.null(traits)) {
    n_ok <- vapply(ok, sum, integer(1))
    p <- data.frame(i = rep(seq_len(n), pmax(n_ok, 1L)),
                    trait = unlist(lapply(ok, function(o) if (any(o)) sel[o] else NA_character_),
                                   use.names = FALSE),
                    applies = rep(n_ok > 0L, pmax(n_ok, 1L)), stringsAsFactors = FALSE)
  } else {
    p <- data.frame(i = rep(seq_len(n), each = length(sel)), trait = rep(sel, times = n),
                    applies = unlist(ok, use.names = FALSE), stringsAsFactors = FALSE)
  }
  p$taxon_id <- tx$taxon_id[p$i]
  p$broad_group <- tx$broad_group[p$i]
  p$node <- NA_integer_
  p$match_level <- NA_character_
  p$match_name <- NA_character_
  p$status <- ifelse(p$applies, "not_estimable", "not_applicable")
  p$reason <- ifelse(p$applies, NA_character_,
                     ifelse(is.na(p$trait),
                            sprintf("no traits for the broad group '%s' in the reference", p$broad_group),
                            sprintf("trait not defined for the broad group '%s'", p$broad_group)))
  # Rank of each taxon: its lowest level with a name (the kingdom at most).
  ranked <- setdiff(node_levels, "root")
  own <- rep(NA_integer_, n)
  for (k in rev(seq_along(ranked))) own[!is.na(tx[[ranked[k]]])] <- k
  top <- match(max_level, node_levels)
  keys <- node_keys(nodes)
  todo <- which(p$applies)
  no_rank <- todo[is.na(own[p$i[todo]])]
  p$reason[no_rank] <- "no classification"
  above <- todo[!is.na(own[p$i[todo]]) & own[p$i[todo]] > top]
  p$reason[above] <- sprintf("identified to %s, above `max_level` (%s)", node_levels[own[p$i[above]]],
                             max_level)
  todo <- todo[!todo %in% c(no_rank, above)]
  homonym <- rep(FALSE, nrow(p))
  other_kingdom <- rep(NA_character_, nrow(p))
  for (k in seq_len(top)) {
    if (!length(todo)) break
    lv <- node_levels[k]
    if (lv == "root") {
      hit <- keys$root[p$trait[todo]]
      done <- todo[!is.na(hit)]
      p$node[done] <- hit[!is.na(hit)]
      p$match_level[done] <- "root"
      p$match_name[done] <- "all"
      p$status[done] <- "estimated"
      p$reason[done] <- NA_character_
      todo <- todo[is.na(hit)]
      next
    }
    cand <- todo[own[p$i[todo]] <= k & !is.na(tx[[lv]][p$i[todo]])]
    if (!length(cand)) next
    nm <- tx[[lv]][p$i[cand]]
    kg <- tx$kingdom[p$i[cand]]
    hit <- rep(NA_integer_, length(cand))
    with_k <- !is.na(kg)
    hit[with_k] <- lookup_nodes(keys, lv, "full", paste(p$trait[cand[with_k]], nm[with_k], kg[with_k],
                                                        sep = "\u001f"))
    # Without a kingdom, the name must be unique across kingdoms.
    if (any(!with_k)) {
      kn <- paste(p$trait[cand[!with_k]], nm[!with_k], sep = "\u001f")
      m1 <- lookup_nodes(keys, lv, "name", kn)
      multi <- !is.na(m1) & keys$repeated[m1]
      homonym[cand[!with_k][multi]] <- TRUE
      m1[multi] <- NA_integer_
      hit[!with_k] <- m1
    }
    # A name in another kingdom only: reported, not used.
    miss_k <- which(is.na(hit) & with_k)
    if (length(miss_k)) {
      alt <- lookup_nodes(keys, lv, "name", paste(p$trait[cand[miss_k]], nm[miss_k], sep = "\u001f"))
      found <- !is.na(alt)
      other_kingdom[cand[miss_k][found]] <- sprintf("%s %s is in the kingdom %s in the reference, not %s",
                                                     lv, nm[miss_k][found], nodes$kingdom[alt[found]],
                                                     kg[miss_k][found])
    }
    done <- cand[!is.na(hit)]
    p$node[done] <- hit[!is.na(hit)]
    p$match_level[done] <- lv
    p$match_name[done] <- nodes$name[hit[!is.na(hit)]]
    p$status[done] <- "estimated"
    p$reason[done] <- NA_character_
    if (length(done)) todo <- todo[!todo %in% done]
  }
  if (length(todo)) {
    r <- sprintf("no data for the taxon or its relatives up to the %s", max_level)
    r <- ifelse(homonym[todo], paste0(r, "; a name of its classification is in several kingdoms of the ",
                                      "reference: give the kingdom"), r)
    r <- ifelse(is.na(other_kingdom[todo]), r, paste0(r, "; ", other_kingdom[todo],
                                                      " (check the classification with standardize_taxa())"))
    p$reason[todo] <- r
  }
  # A value needs the variances of the levels below the node: a level crossed
  # whose variation the data cannot estimate (the level with fixed
  # intercepts, or one with too few taxa) leaves the pair without value.
  est <- which(p$status == "estimated")
  if (length(est)) {
    ml <- model_lookup(reference)
    bad <- ml$cross_bad[cbind(match(p$trait[est], rownames(ml$cross_bad)), match(p$match_level[est], node_levels))]
    no <- est[!is.na(bad) | !nodes$estimable[p$node[est]]]
    if (length(no)) {
      bl <- bad[match(no, est)]
      given <- !is.na(bl) & !is.na(tx[cbind(p$i[no], match(ifelse(is.na(bl), "kingdom", bl), names(tx)))])
      p$reason[no] <- ifelse(is.na(bl), "the relatives with data are too distant for the model of the trait",
                             sprintf("its %s is %s, and the data of the trait cannot estimate the variation between %s",
                                     bl, ifelse(given, "not in the data of the trait", "not given"),
                                     level_plurals[bl]))
      p$status[no] <- "not_estimable"
      p$node[no] <- NA_integer_
      p$match_level[no] <- NA_character_
      p$match_name[no] <- NA_character_
    }
  }
  p[c("taxon_id", "broad_group", "trait", "node", "match_level", "match_name", "status", "reason")]
}

# Models of the reference, by trait and by model (trait and modality), for
# the predictions: the roles of the levels, the variance of the levels below
# each level of match (the random ones) and of the records of a taxon, and the
# highest level below each level of match whose variation the data cannot
# estimate. Computed once per session for a table of components, as
# node_keys().
model_lookup <- function(reference) {
  comp <- reference$components
  if (!identical(node_keys_memory$components, comp)) {
    key <- paste(comp$trait, ifelse(is.na(comp$modality), "", comp$modality), sep = "\u001f")
    models <- unique(key)
    first <- !duplicated(paste(comp$trait, comp$level))
    traits <- unique(comp$trait)
    role <- matrix(NA_character_, length(traits), length(main_ranks) + 1L,
                   dimnames = list(traits, c(main_ranks, "within")))
    role[cbind(match(comp$trait[first], traits), match(comp$level[first], colnames(role)))] <- comp$role[first]
    variance <- matrix(NA_real_, length(models), length(main_ranks) + 1L,
                       dimnames = list(models, c(main_ranks, "within")))
    variance[cbind(match(key, models), match(comp$level, colnames(variance)))] <- comp$variance
    # Binary, categorical and fuzzy-coded traits (version 0.6.0): the variance
    # of a level for the children of a node is its variance times the
    # variance function of the node over `vmean`.
    vmean <- variance
    vmean[] <- NA_real_
    if (!is.null(comp$vmean)) {
      vmean[cbind(match(key, models), match(comp$level, colnames(vmean)))] <- comp$vmean
    }
    trait_of <- comp$trait[match(models, key)]
    below <- lapply(node_levels, function(l) {
      if (l == "root") main_ranks else main_ranks[seq_along(main_ranks) > match(l, main_ranks)]
    })
    is_random <- role[trait_of, main_ranks, drop = FALSE] == "random"
    v <- variance[, main_ranks, drop = FALSE]
    v[!is_random] <- 0
    missing_var <- vapply(below, function(b) rowSums(v[, b, drop = FALSE]), numeric(length(models)))
    missing_var <- matrix(missing_var, nrow = length(models), dimnames = list(models, node_levels))
    hetero <- rowSums(!is.na(vmean)) > 0L
    vu <- v / vmean[, main_ranks, drop = FALSE]
    vu[!is_random | is.na(vu)] <- 0
    missing_unit <- vapply(below, function(b) rowSums(vu[, b, drop = FALSE]), numeric(length(models)))
    missing_unit <- matrix(missing_unit, nrow = length(models), dimnames = list(models, node_levels))
    between <- vapply(below, function(b) rowSums(role[, b, drop = FALSE] == "random") > 0L, logical(length(traits)))
    between <- matrix(between, nrow = length(traits), dimnames = list(traits, node_levels))
    cross_bad <- vapply(below, function(b) {
      if (!length(b)) return(rep(NA_character_, length(traits)))
      apply(role[, b, drop = FALSE], 1L, function(r) {
        w <- which(r %in% c("none", "fixed"))
        if (length(w)) b[min(w)] else NA_character_
      })
    }, character(length(traits)))
    cross_bad <- matrix(cross_bad, nrow = length(traits), dimnames = list(traits, node_levels))
    within <- variance[, "within"]
    within[is.na(within)] <- 0
    within_unit <- within / vmean[, "within"]
    within_unit[is.na(within_unit)] <- 0
    node_keys_memory$model <- list(models = models, missing_var = missing_var, within = within,
                                   hetero = hetero, missing_unit = missing_unit, within_unit = within_unit,
                                   within_role = role[, "within"], between = between,
                                   cross_bad = cross_bad, role = role, variance = variance, vmean = vmean)
    node_keys_memory$components <- comp
  }
  node_keys_memory$model
}

# Keys of the nodes for the matching, by level: `idx` (rows of the nodes of
# the level), `full` (trait, name and kingdom) and `name` (trait and name),
# with `repeated` (names found in several kingdoms, by row of the nodes).
# Computed once per session for a table of nodes: the reference of the package
# keeps the same table between calls, so identical() compares two pointers.
node_keys_memory <- new.env(parent = emptyenv())
node_keys <- function(nodes) {
  if (!identical(node_keys_memory$nodes, nodes)) {
    name <- paste(nodes$trait, nodes$name, sep = "\u001f")
    full <- paste(name, nodes$kingdom, sep = "\u001f")
    ranked <- setdiff(node_levels, "root")
    by_level <- lapply(stats::setNames(ranked, ranked), function(lv) {
      idx <- which(nodes$level == lv)
      list(idx = idx, full = full[idx], name = name[idx])
    })
    key <- paste(nodes$level, name, sep = "\u001f")
    root <- which(nodes$level == "root")
    node_keys_memory$keys <- list(level = by_level,
                                  repeated = duplicated(key) | duplicated(key, fromLast = TRUE),
                                  root = stats::setNames(root, nodes$trait[root]))
    node_keys_memory$nodes <- nodes
  }
  node_keys_memory$keys
}

# Keys of the values of categorical and fuzzy-coded traits (node and modality),
# computed once per session for a table of values, as for node_keys().
node_value_keys <- function(nv) {
  if (!identical(node_keys_memory$node_values, nv)) {
    node_keys_memory$value_keys <- paste(nv$node_id, nv$modality, sep = "\u001f")
    node_keys_memory$node_values <- nv
  }
  node_keys_memory$value_keys
}

# Rows of the nodes of level `lv` whose key (`what`: "full" or "name") is `x`
# (the first one; NA when absent).
lookup_nodes <- function(keys, lv, what, x) {
  kl <- keys$level[[lv]]
  kl$idx[match(x, kl[[what]])]
}

empty_match <- function() {
  data.frame(taxon_id = character(), broad_group = character(), trait = character(),
             node = integer(), match_level = character(), match_name = character(),
             status = character(), reason = character(), stringsAsFactors = FALSE)
}

# From the matched pairs to the values: one row per modality of the estimated
# categorical and fuzzy traits, one row per pair otherwise, with the mean, SD
# and interval of the prediction.
expand_values <- function(m, level, reference) {
  tr <- reference$traits
  nodes <- reference$nodes
  mods <- reference$modalities
  ti <- match(m$trait, tr$trait)
  type <- tr$trait_type[ti]
  multi <- !is.na(type) & type %in% c("categorical", "fuzzy") & m$status == "estimated"
  n_mod <- tabulate(match(mods$trait, tr$trait), nbins = nrow(tr))
  reps <- ifelse(multi, n_mod[ti], 1L)
  idx <- rep(seq_len(nrow(m)), reps)
  # Built from vectors: subsetting the data frame with repeated rows would make
  # unique row names, slow with many rows.
  out <- data.frame(taxon_id = m$taxon_id[idx], broad_group = m$broad_group[idx], trait = m$trait[idx],
                    stringsAsFactors = FALSE)
  n_out <- length(idx)
  out$trait_type <- type[idx]
  out$modality <- rep(NA_character_, n_out)
  out$value <- rep(NA_real_, n_out)
  out$unit <- rep(NA_character_, n_out)
  est <- m$status[idx] == "estimated"
  out$unit[est] <- tr$unit[ti[idx][est]]
  out$sd <- rep(NA_real_, n_out)
  out$sd_scale <- rep(NA_character_, n_out)
  out$sd_scale[est] <- tr$scale[ti[idx][est]]
  out$lower <- rep(NA_real_, n_out)
  out$upper <- rep(NA_real_, n_out)
  out$level <- rep(NA_real_, n_out)
  out$interval <- rep(NA_character_, n_out)
  out$uncertainty <- rep(NA_character_, n_out)
  out$match_level <- m$match_level[idx]
  out$match_name <- m$match_name[idx]
  nd <- m$node[idx]
  out$n_records <- nodes$n_records[nd]
  out$resolution <- nodes$resolution[nd]
  out$sources <- nodes$sources[nd]
  out$status <- m$status[idx]
  out$reason <- m$reason[idx]
  rows <- which(est)
  if (length(rows)) {
    single <- rows[!multi[idx[rows]]]
    many <- rows[multi[idx[rows]]]
    est_v <- rep(NA_real_, n_out)
    pev <- rep(NA_real_, n_out)
    vfun <- rep(NA_real_, n_out)
    est_v[single] <- nodes$value[nd[single]]
    pev[single] <- nodes$pev[nd[single]]
    if (!is.null(nodes$vfun)) vfun[single] <- nodes$vfun[nd[single]]
    if (length(many)) {
      # Modalities of each row, in the order of the reference: the rows of a
      # pair are consecutive, and `pos` is the position of the row in its pair.
      pos <- seq_along(many) - match(idx[many], idx[many]) + 1L
      mm <- mods[order(match(mods$trait, tr$trait), mods$position), ]
      first <- match(tr$trait, mm$trait)
      out$modality[many] <- mm$modality[first[ti[idx[many]]] + pos - 1L]
      nv <- reference$node_values
      key <- paste(nodes$node_id[nd[many]], out$modality[many], sep = "\u001f")
      k <- match(key, node_value_keys(nv))
      # node_values leaves out the modalities with estimate 0 and variance 0:
      # an observed 0 taken as known.
      est_v[many] <- ifelse(is.na(k), 0, nv$value[k])
      pev[many] <- ifelse(is.na(k), 0, nv$pev[k])
      if (!is.null(nv$vfun)) vfun[many] <- ifelse(is.na(k), 0, nv$vfun[k])
    }
    ml <- model_lookup(reference)
    model <- paste(out$trait, ifelse(is.na(out$modality), "", out$modality), sep = "\u001f")
    mi <- match(model[rows], ml$models)
    li <- match(out$match_level[rows], node_levels)
    # Binary, categorical and fuzzy-coded traits: the variances of the levels
    # below the node and between records scale with its variance function.
    het <- ml$hetero[mi] & !is.na(vfun[rows])
    vf_r <- ifelse(het, vfun[rows], 0)
    tau2 <- pev[rows] + ifelse(het, vf_r * ml$missing_unit[cbind(mi, li)], ml$missing_var[cbind(mi, li)]) +
      ifelse(het, vf_r * ml$within_unit[mi], ml$within[mi])
    sd <- sqrt(pmax(tau2, 0))
    z <- stats::qnorm(1 - (1 - level) / 2)
    log_scale <- out$sd_scale[rows] == "log10"
    bounded <- out$trait_type[rows] != "continuous"
    v <- est_v[rows]
    # Categories and modalities: kept between 0 and 1 and divided by their sum.
    if (length(many)) {
      v[bounded] <- pmin(pmax(v[bounded], 0), 1)
      grp <- idx[rows]
      sc <- bounded & multi[grp]
      tot <- numeric(length(v))
      g <- grp[sc]
      tot[sc] <- rowsum(v[sc], g)[as.character(g), 1L]
      sc <- sc & tot > 0
      v[sc] <- v[sc] / tot[sc]
    }
    lo <- ifelse(log_scale, v * 10^(-z * sd), v - z * sd)
    up <- ifelse(log_scale, v * 10^(z * sd), v + z * sd)
    lo <- ifelse(log_scale, lo, pmax(lo, 0))
    up <- ifelse(bounded, pmin(up, 1), up)
    out$value[rows] <- v
    out$sd[rows] <- sd
    out$lower[rows] <- lo
    out$upper[rows] <- up
    out$level[rows] <- level
    out$interval[rows] <- "prediction"
    tn <- match(out$trait[rows], rownames(ml$between))
    # Components of the SD: one of the eight combinations of the three.
    code <- 4L * (pev[rows] > 0) + 2L * ml$between[cbind(tn, li)] +
      (ml$within_role[out$trait[rows]] %in% "random")
    labels <- c("none", "within_taxon", "between_taxa", "between_taxa;within_taxon", "parameter",
                "parameter;within_taxon", "parameter;between_taxa", "parameter;between_taxa;within_taxon")
    out$uncertainty[rows] <- labels[code + 1L]
  }
  out$n_records <- as.integer(out$n_records)
  rownames(out) <- NULL
  out
}

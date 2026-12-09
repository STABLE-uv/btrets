# Traits of a list of taxa ------------------------------------------------------------

#' Traits available in the reference
#'
#' `list_traits()` describes the traits of the reference: their type, unit,
#' the broad groups they are defined for, their modalities and their source.
#'
#' @param broad_group `NULL` (default: all traits) or one broad group
#'   (`"phytoplankton"`, `"bacterioplankton"`, `"zooplankton"`,
#'   `"macroinvertebrate"`, `"fish"` or `"amphibian"`): only the traits defined
#'   for it.
#' @param reference Reference tables, from [get_reference()] (default).
#'
#' @return A data frame with one row per trait, in the order of the reference:
#'   `trait`, `trait_type` (`"continuous"`, `"binary"`, `"categorical"` or
#'   `"fuzzy"`), `unit` of the values that [get_traits()] returns, `broad_groups`
#'   (separated by `;`), `modalities` (categories or fuzzy modalities,
#'   separated by `;`; `NA` for continuous and binary traits), `label`,
#'   `definition`, `source_id`, and the number of species and genera with data
#'   (`n_species`, `n_genera`). Zero rows if no trait is defined for
#'   `broad_group`.
#'
#' @export
#' @examples
#' list_traits("phytoplankton")[, c("trait", "trait_type", "unit", "n_species")]
#' list_traits("macroinvertebrate")[, c("trait", "modalities")]
list_traits <- function(broad_group = NULL, reference = get_reference()) {
  if (!is.null(broad_group)) check_choice(broad_group, broad_group_levels)
  check_reference(reference)
  tr <- reference$traits
  m <- reference$modalities
  mods <- vapply(tr$trait, function(t) {
    v <- m$modality[m$trait == t]
    if (length(v)) paste(v[order(m$position[m$trait == t])], collapse = ";") else NA_character_
  }, character(1), USE.NAMES = FALSE)
  out <- data.frame(trait = tr$trait, trait_type = tr$trait_type, unit = tr$unit,
                    broad_groups = tr$broad_groups, modalities = mods, label = tr$label,
                    definition = tr$definition, source_id = tr$source_id,
                    n_species = tr$n_species, n_genera = tr$n_genera, stringsAsFactors = FALSE)
  if (!is.null(broad_group)) out <- out[trait_applies(out$broad_groups, broad_group), , drop = FALSE]
  rownames(out) <- NULL
  out
}

#' Traits of a list of taxa
#'
#' `get_traits()` gives the traits of each taxon of `taxa` from the reference
#' of the package: the values of its own node of the taxonomy or, when it has
#' no data for a trait, those of its closest relatives with data (its genus,
#' then its family...), up to `max_level`. Every value comes with the level and
#' name of the node it was taken from and the sources behind it.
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
#'   `"species"`, `"genus"`, `"family"` (default), `"order"`, `"class"` or
#'   `"phylum"`. The default was chosen by the authors of the package and is
#'   not taken from a reference: the further up, the more taxa get values and
#'   the more different the relatives they come from.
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
#'   * `value`: for continuous traits, the geometric mean of the node, in
#'     `unit`; for binary traits, the proportion of the values averaged in the
#'     node that have the trait (0 or 1 for a species with a single record);
#'     for categorical traits, the proportion of the values in each category;
#'     for fuzzy-coded traits, the affinity for each modality (they sum to 1).
#'   * `unit`: `"um"`, `"um2"`, `"um3"`, `"cells"`, `"proportion"` or
#'     `"affinity"`.
#'   * `sd_log10`: for continuous traits, the standard deviation of the log10
#'     of the values averaged in the node (`NA` with a single value, and for
#'     the other traits).
#'   * `match_level`, `match_name`: level and name of the node the value comes
#'     from (`match_level` above the rank of the taxon: the value of its
#'     relatives).
#'   * `n_values`: number of values averaged in the node (records in a species
#'     node; child nodes with data in the others, or the records identified at
#'     the rank of the node when none of its children has data).
#'   * `resolution`: taxonomic levels at which the sources resolved the data
#'     below the node (separated by `;`; `"unknown"` for data from expert
#'     consultation).
#'   * `sources`: `source_id` of the sources below the node (see
#'     [cite_sources()]).
#'   * `status`: `"estimated"`, `"not_estimable"` (no data for the taxon or its
#'     relatives up to `max_level`, or a classification that cannot be matched)
#'     or `"not_applicable"` (trait not defined for the broad group of the
#'     taxon); `reason` says why a value is missing.
#'
#'   The settings (`max_level`, version of the reference) are in the attribute
#'   `"settings"`. Zero rows of `taxa` give zero rows with these columns.
#'
#' @details
#' The values of the nodes are computed when the reference is built (see
#' [get_reference()]): a species node is the mean of its records, and a node
#' of a higher rank is the mean of its children with data, each child with the
#' same weight. For a taxon, `get_traits()` takes, for each trait, the first
#' node with data from its own rank up to `max_level`. Nodes are matched by
#' level, name and kingdom; without a kingdom, a name present in several
#' kingdoms is not matched (`"not_estimable"`). A missing value in the
#' classification of a taxon only skips that level.
#'
#' @section Missing values and zeros:
#' A value of 0 (a binary trait absent, a category or modality without
#' affinity) is a datum, not a missing value. Traits without data are never
#' filled with zeros: they are rows with `value = NA`, `status` and `reason`.
#'
#' @section Assumptions:
#' A taxon without data shares the traits of its relatives (the mean of the
#' children of the node), and every child weighs the same whatever the number
#' of species below it. The uncertainty of this substitution is not
#' quantified: `match_level`, `n_values` and `sd_log10` (or the spread of the
#' proportions) show how far and how variable the relatives are.
#'
#' @references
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
#'   [pivot_traits()] for a table with one row per taxon, [cite_sources()] for
#'   the sources to cite.
#' @export
#' @examples
#' tr <- get_traits(example_taxa)
#' tr
#' d <- as.data.frame(tr)
#' d[d$taxon_id == "t02" & d$trait %in% c("cell_biovolume_um3", "colonial"),
#'   c("trait", "value", "unit", "match_level", "match_name", "n_values")]
#' # Only from the taxa themselves or their genus:
#' tr_genus <- get_traits(example_taxa, traits = "max_body_size", max_level = "genus")
#' unique(as.data.frame(tr_genus)[, c("taxon_id", "match_level", "status")])
get_traits <- function(taxa, traits = NULL, max_level = "family", reference = get_reference()) {
  check_data_frame(taxa)
  check_reference(reference)
  check_choice(max_level, node_levels)
  if (!is.null(traits)) check_traits_arg(traits, reference)
  tx <- check_taxa_table(taxa)
  m <- match_taxa_traits(tx, traits, max_level, reference)
  out <- expand_values(m, reference)
  if ("scientific_name" %in% names(tx)) {
    out <- cbind(out[c("taxon_id", "broad_group")],
                 scientific_name = tx$scientific_name[match(out$taxon_id, tx$taxon_id)],
                 out[setdiff(names(out), c("taxon_id", "broad_group"))], stringsAsFactors = FALSE)
  }
  rownames(out) <- NULL
  attr(out, "settings") <- list(max_level = max_level, data_version = reference$info$data_version,
                                col_release = reference$info$col_release)
  class(out) <- c("btrets_traits", "data.frame")
  n_ne <- sum(m$status == "not_estimable")
  if (n_ne > 0L) {
    warn_not_estimable(sprintf(paste(
      "%d of %d combinations of taxon and trait could not be estimated (no data up to the %s,",
      "or a classification that cannot be matched); see `status` and `reason`."),
      n_ne, sum(m$status != "not_applicable"), max_level))
  }
  out
}

#' @export
print.btrets_traits <- function(x, ...) {
  check_dots_empty(...)
  d <- as.data.frame(x)
  s <- attr(x, "settings")
  pairs <- d[!duplicated(paste(d$taxon_id, d$trait, sep = "\u001f")), , drop = FALSE]
  cat(sprintf("<btrets_traits> %d taxa, %d traits; max_level = %s; reference %s (%s)\n",
              length(unique(d$taxon_id)), length(unique(stats::na.omit(d$trait))), s$max_level,
              s$data_version, s$col_release))
  est <- pairs$status == "estimated"
  lv <- table(factor(pairs$match_level[est], levels = node_levels))
  lv <- lv[lv > 0]
  cat(sprintf("  %d of %d combinations of taxon and trait estimated%s\n", sum(est),
              sum(pairs$status != "not_applicable"),
              if (length(lv)) paste0(" (from ", paste(sprintf("%s %d", names(lv), as.integer(lv)),
                                                      collapse = ", "), ")") else ""))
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
  # Pairs of taxon and trait.
  sel <- if (is.null(traits)) tr$trait else tr$trait[tr$trait %in% traits]
  rows <- lapply(seq_len(n), function(i) {
    ok <- trait_applies(tr$broad_groups[match(sel, tr$trait)], tx$broad_group[i])
    if (is.null(traits)) {
      if (any(ok)) data.frame(i = i, trait = sel[ok], applies = TRUE, stringsAsFactors = FALSE) else
        data.frame(i = i, trait = NA_character_, applies = FALSE, stringsAsFactors = FALSE)
    } else {
      data.frame(i = i, trait = sel, applies = ok, stringsAsFactors = FALSE)
    }
  })
  p <- do.call(rbind, rows)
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
  # Rank of each taxon: its lowest level with a name.
  own <- rep(NA_integer_, n)
  for (k in rev(seq_along(node_levels))) own[!is.na(tx[[node_levels[k]]])] <- k
  top <- match(max_level, node_levels)
  key_full <- paste(nodes$trait, nodes$level, nodes$name, nodes$kingdom, sep = "\u001f")
  key_name <- paste(nodes$trait, nodes$level, nodes$name, sep = "\u001f")
  todo <- which(p$applies)
  no_rank <- todo[is.na(own[p$i[todo]])]
  p$reason[no_rank] <- "no rank below the kingdom in the classification"
  above <- todo[!is.na(own[p$i[todo]]) & own[p$i[todo]] > top]
  p$reason[above] <- sprintf("identified to %s, above `max_level` (%s)", node_levels[own[p$i[above]]],
                             max_level)
  todo <- setdiff(todo, c(no_rank, above))
  homonym <- rep(FALSE, nrow(p))
  other_kingdom <- rep(NA_character_, nrow(p))
  for (k in seq_len(top)) {
    if (!length(todo)) break
    lv <- node_levels[k]
    cand <- todo[own[p$i[todo]] <= k & !is.na(tx[[lv]][p$i[todo]])]
    if (!length(cand)) next
    nm <- tx[[lv]][p$i[cand]]
    kg <- tx$kingdom[p$i[cand]]
    hit <- rep(NA_integer_, length(cand))
    with_k <- !is.na(kg)
    hit[with_k] <- match(paste(p$trait[cand[with_k]], lv, nm[with_k], kg[with_k], sep = "\u001f"), key_full)
    # Without a kingdom, the name must be unique across kingdoms.
    if (any(!with_k)) {
      kn <- paste(p$trait[cand[!with_k]], lv, nm[!with_k], sep = "\u001f")
      cnt <- table(key_name)[kn]
      m1 <- match(kn, key_name)
      multi <- !is.na(cnt) & cnt > 1L
      homonym[cand[!with_k][multi]] <- TRUE
      m1[multi] <- NA_integer_
      hit[!with_k] <- m1
    }
    # A name in another kingdom only: reported, not used.
    miss_k <- which(is.na(hit) & with_k)
    if (length(miss_k)) {
      alt <- match(paste(p$trait[cand[miss_k]], lv, nm[miss_k], sep = "\u001f"), key_name)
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
    todo <- setdiff(todo, done)
  }
  if (length(todo)) {
    r <- sprintf("no data for the taxon or its relatives up to the %s", max_level)
    r <- ifelse(homonym[todo], paste0(r, "; a name of its classification is in several kingdoms of the ",
                                      "reference: give the kingdom"), r)
    r <- ifelse(is.na(other_kingdom[todo]), r, paste0(r, "; ", other_kingdom[todo],
                                                      " (check the classification with standardize_taxa())"))
    p$reason[todo] <- r
  }
  p[c("taxon_id", "broad_group", "trait", "node", "match_level", "match_name", "status", "reason")]
}

empty_match <- function() {
  data.frame(taxon_id = character(), broad_group = character(), trait = character(),
             node = integer(), match_level = character(), match_name = character(),
             status = character(), reason = character(), stringsAsFactors = FALSE)
}

# From the matched pairs to the values: one row per modality of the estimated
# categorical and fuzzy traits, one row per pair otherwise.
expand_values <- function(m, reference) {
  tr <- reference$traits
  nodes <- reference$nodes
  mods <- reference$modalities
  ti <- match(m$trait, tr$trait)
  type <- tr$trait_type[ti]
  multi <- !is.na(type) & type %in% c("categorical", "fuzzy") & m$status == "estimated"
  reps <- ifelse(multi, vapply(m$trait, function(t) sum(mods$trait == t), integer(1)), 1L)
  idx <- rep(seq_len(nrow(m)), reps)
  out <- m[idx, c("taxon_id", "broad_group", "trait"), drop = FALSE]
  n_out <- length(idx)
  out$trait_type <- type[idx]
  out$modality <- rep(NA_character_, n_out)
  out$value <- rep(NA_real_, n_out)
  out$unit <- rep(NA_character_, n_out)
  est <- m$status[idx] == "estimated"
  out$unit[est] <- tr$unit[ti[idx][est]]
  out$sd_log10 <- rep(NA_real_, n_out)
  out$match_level <- m$match_level[idx]
  out$match_name <- m$match_name[idx]
  nd <- m$node[idx]
  out$n_values <- nodes$n_values[nd]
  out$resolution <- nodes$resolution[nd]
  out$sources <- nodes$sources[nd]
  out$status <- m$status[idx]
  out$reason <- m$reason[idx]
  single <- !multi[idx] & out$status == "estimated"
  out$value[single] <- nodes$value[nd[single]]
  out$sd_log10[single] <- nodes$sd_log10[nd[single]]
  if (any(multi)) {
    rows <- which(multi[idx])
    # Modalities of each row, in the order of the reference.
    pos <- stats::ave(rows, idx[rows], FUN = seq_along)
    mm <- mods[order(match(mods$trait, tr$trait), mods$position), ]
    by_trait <- split(mm$modality, factor(mm$trait, levels = unique(mm$trait)))
    out$modality[rows] <- vapply(seq_along(rows), function(k) by_trait[[out$trait[rows[k]]]][pos[k]],
                                 character(1))
    nv <- reference$node_values
    key <- paste(nodes$node_id[nd[rows]], out$modality[rows], sep = "\u001f")
    v <- nv$value[match(key, paste(nv$node_id, nv$modality, sep = "\u001f"))]
    # node_values holds only the non-zero modalities of each node with data for
    # the trait: a modality without a row is an observed 0 of the profile.
    v[is.na(v)] <- 0
    out$value[rows] <- v
  }
  out$n_values <- as.integer(out$n_values)
  rownames(out) <- NULL
  out
}

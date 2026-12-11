# Wide table of traits -----------------------------------------------------------

#' One row per taxon and one column per trait or modality
#'
#' `pivot_traits()` turns the result of [get_traits()] into a wide table, the
#' usual input of analyses of functional diversity: one row per taxon, one
#' column per continuous or binary trait, and one per modality of the
#' categorical and fuzzy-coded traits (named `trait.modality`). With the
#' draws of [simulate()][simulate.btrets_traits()], one such table per draw,
#' stacked.
#'
#' @param x The result of [get_traits()], or the draws of
#'   [simulate()][simulate.btrets_traits()] on it.
#' @param what The column of `x` to spread: `"value"` (default, the means),
#'   `"sd"` (their standard deviations, on the scale in `sd_scale` of `x`),
#'   `"lower"` or `"upper"` (the bounds of the prediction intervals). Only
#'   `"value"` for draws.
#' @param draws For draws: `NULL` (default: all) or the numbers of the draws
#'   to return. Not used otherwise.
#'
#' @return A data frame with one row per taxon, in the order of `x`:
#'   `taxon_id`, `scientific_name` (if in `x`) and the traits, in the order of
#'   the reference (only the traits present in `x`). Values not estimated are
#'   `NA`; the levels they come from are in `x` (`match_level`). For draws,
#'   one row per draw and taxon (the taxa of the first draw, then those of
#'   the next one), with the number of the draw in a first column, `draw`.
#'
#' @export
#' @examples
#' tr <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode"))
#' pivot_traits(tr)
#' pivot_traits(tr, what = "sd")
#' # Two draws, one table each:
#' sim <- simulate(tr, nsim = 2, seed = 1)
#' pivot_traits(sim)
pivot_traits <- function(x, what = "value", draws = NULL) {
  if (inherits(x, "btrets_simulation")) {
    if (!identical(what, "value")) {
      abort_input(sprintf(paste("For the draws of simulate(), `what` can only be \"value\" (the draws),",
                                "not %s."), describe_value(what)))
    }
    return(pivot_draws(x, check_draws(draws, ncol(x$values))))
  }
  if (!inherits(x, "btrets_traits")) {
    abort_input(sprintf("`x` must be the result of get_traits() or simulate(), not %s.", describe_value(x)))
  }
  check_choice(what, c("value", "sd", "lower", "upper"))
  if (!is.null(draws)) {
    abort_input("`draws` is for the draws of simulate(); `x` is the result of get_traits().")
  }
  d <- as.data.frame(x)
  wide <- pivot_layout(d)
  out <- wide$out
  if (!length(wide$cols)) {
    return(out)
  }
  values <- matrix(NA_real_, nrow(out), length(wide$cols))
  values[cbind(wide$row, wide$col)] <- d[[what]][wide$est]
  values <- as.data.frame(values, stringsAsFactors = FALSE)
  names(values) <- wide$cols
  out <- cbind(out, values)
  rownames(out) <- NULL
  out
}

# One wide table per draw, stacked.
pivot_draws <- function(x, draws) {
  wide <- pivot_layout(x$rows)
  n_taxa <- nrow(wide$out)
  nd <- length(draws)
  out <- data.frame(draw = rep(draws, each = n_taxa), wide$out[rep(seq_len(n_taxa), times = nd), , drop = FALSE],
                    stringsAsFactors = FALSE)
  if (length(wide$cols)) {
    values <- matrix(NA_real_, n_taxa * nd, length(wide$cols))
    shift <- rep((seq_len(nd) - 1L) * n_taxa, each = length(wide$est))
    values[cbind(rep(wide$row, times = nd) + shift, rep(wide$col, times = nd))] <-
      as.vector(x$values[wide$est, draws, drop = FALSE])
    values <- as.data.frame(values, stringsAsFactors = FALSE)
    names(values) <- wide$cols
    out <- cbind(out, values)
  }
  rownames(out) <- NULL
  out
}

# Layout of the wide table of the long table `d`: the identifiers of the taxa
# (`out`), the columns of the traits (`cols`), and the rows of `d` with a value
# (`est`) with their row and column in the wide table.
pivot_layout <- function(d) {
  ids <- unique(d$taxon_id)
  out <- data.frame(taxon_id = ids, stringsAsFactors = FALSE)
  if ("scientific_name" %in% names(d)) out$scientific_name <- d$scientific_name[match(ids, d$taxon_id)]
  has <- !is.na(d$trait)
  if (!any(has)) {
    return(list(out = out, cols = character(), est = integer(), row = integer(), col = integer()))
  }
  ref <- get_reference()
  tr <- ref$traits[ref$traits$trait %in% d$trait[has], ]
  mods <- ref$modalities
  cols <- unlist(lapply(seq_len(nrow(tr)), function(k) {
    if (tr$trait_type[k] %in% c("categorical", "fuzzy")) {
      m <- mods[mods$trait == tr$trait[k], ]
      paste(tr$trait[k], m$modality[order(m$position)], sep = ".")
    } else {
      tr$trait[k]
    }
  }))
  col_of <- ifelse(is.na(d$modality), d$trait, paste(d$trait, d$modality, sep = "."))
  est <- which(has & d$status == "estimated")
  list(out = out, cols = cols, est = est, row = match(d$taxon_id[est], ids), col = match(col_of[est], cols))
}

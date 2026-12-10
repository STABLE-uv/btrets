# Wide table of traits -----------------------------------------------------------

#' One row per taxon and one column per trait or modality
#'
#' `pivot_traits()` turns the result of [get_traits()] into a wide table, the
#' usual input of analyses of functional diversity: one row per taxon, one
#' column per continuous or binary trait, and one per modality of the
#' categorical and fuzzy-coded traits (named `trait.modality`).
#'
#' @param x The result of [get_traits()].
#' @param what The column of `x` to spread: `"value"` (default, the means),
#'   `"sd"` (their standard deviations, on the scale in `sd_scale` of `x`),
#'   `"lower"` or `"upper"` (the bounds of the prediction intervals).
#'
#' @return A data frame with one row per taxon, in the order of `x`:
#'   `taxon_id`, `scientific_name` (if in `x`) and the traits, in the order of
#'   the reference (only the traits present in `x`). Values not estimated are
#'   `NA`; the levels they come from are in `x` (`match_level`).
#'
#' @export
#' @examples
#' tr <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode"))
#' pivot_traits(tr)
#' pivot_traits(tr, what = "sd")
pivot_traits <- function(x, what = "value") {
  if (!inherits(x, "btrets_traits")) {
    abort_input(sprintf("`x` must be the result of get_traits(), not %s.", describe_value(x)))
  }
  check_choice(what, c("value", "sd", "lower", "upper"))
  d <- as.data.frame(x)
  ids <- unique(d$taxon_id)
  out <- data.frame(taxon_id = ids, stringsAsFactors = FALSE)
  if ("scientific_name" %in% names(d)) out$scientific_name <- d$scientific_name[match(ids, d$taxon_id)]
  ref <- get_reference()
  d <- d[!is.na(d$trait), , drop = FALSE]
  if (!nrow(d)) {
    return(out)
  }
  tr <- ref$traits[ref$traits$trait %in% d$trait, ]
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
  est <- d$status == "estimated"
  values <- matrix(NA_real_, length(ids), length(cols))
  values[cbind(match(d$taxon_id[est], ids), match(col_of[est], cols))] <- d[[what]][est]
  values <- as.data.frame(values, stringsAsFactors = FALSE)
  names(values) <- cols
  out <- cbind(out, values)
  rownames(out) <- NULL
  out
}

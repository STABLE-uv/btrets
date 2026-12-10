# Sources of the reference data -----------------------------------------------

#' Sources to cite for the traits
#'
#' `cite_sources()` lists the data sets behind the reference: those under the
#' nodes used by the values of a result of [get_traits()], or all of them.
#' Cite them together with the package.
#'
#' @param x `NULL` (default: all the sources of the reference) or the result
#'   of [get_traits()].
#' @param reference Reference tables, from [get_reference()] (default); used
#'   when `x` is `NULL`.
#'
#' @return A data frame with one row per source, sorted by `source_id`:
#'   `source_id`, `citation`, `doi`, `licence` (of the data of the source) and
#'   `n_values` (combinations of taxon and trait of `x` whose values rest on
#'   data of the source; `NA` when `x` is `NULL`).
#'
#' @details
#' Some sources are compilations: the invertebrate traits compile the
#' database of Tachet et al. (2010), the PondFX database and Poff et al.
#' (2006), with expert revision; cite them as well when these traits matter
#' to a study. The phytoplankton traits of Rimet and Druart (2018) assign the
#' functional groups of Reynolds et al. (2002), Padisák et al. (2009) and
#' Kruk et al. (2010) and the Brettum index weights modified after Dokulil et
#' al. (2005); see [get_traits()] for the references. DISPERSE (Sarremejane et
#' al. 2020), AmphiBIO (Oliveira et al. 2017), the European amphibians of
#' Trochet et al. (2014) and the zooplankton of LakePulse (Beisner et al.
#' 2021) compile the literature; the rotifer genera of Obertegger and
#' Wallace (2023) give the feeding classifications of several authors, named
#' in the definitions of the traits (see [list_traits()]). FishBase (Froese
#' and Pauly 2026) compiles the literature as well, and asks that its values
#' be credited to the original references of each record, given on
#' www.fishbase.org; its data are under the licence CC BY-NC 4.0, so the
#' values that rest on it may be used for non-commercial purposes only.
#'
#' @export
#' @examples
#' cite_sources()[, c("source_id", "licence")]
#' tr <- get_traits(example_taxa[example_taxa$broad_group == "phytoplankton", ])
#' cite_sources(tr)[, c("source_id", "n_values")]
cite_sources <- function(x = NULL, reference = get_reference()) {
  if (is.null(x)) {
    check_reference(reference)
    out <- reference$sources
    out$n_values <- rep(NA_integer_, nrow(out))
  } else {
    if (!inherits(x, "btrets_traits")) {
      abort_input(sprintf("`x` must be NULL or the result of get_traits(), not %s.",
                          describe_value(x)))
    }
    reference <- get_reference()
    d <- as.data.frame(x)
    d <- d[d$status == "estimated", , drop = FALSE]
    d <- d[!duplicated(paste(d$taxon_id, d$trait, sep = "\u001f")), , drop = FALSE]
    s <- unlist(strsplit(d$sources, ";", fixed = TRUE))
    n <- table(s)
    out <- reference$sources[reference$sources$source_id %in% names(n), , drop = FALSE]
    out$n_values <- as.integer(n[out$source_id])
  }
  out <- out[order(out$source_id, method = "radix"), , drop = FALSE]
  rownames(out) <- NULL
  out
}

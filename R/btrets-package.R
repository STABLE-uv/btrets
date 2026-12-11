#' *btrets*: Functional Traits of Aquatic Taxa from Harmonized Databases
#'
#' Gives the functional traits of aquatic taxa from harmonized reference
#' databases: the values of each taxon or, when it has none, the mean of its
#' closest relatives with data in the taxonomy of the Catalogue of Life, up to
#' a chosen level. Its architecture (taxonomy, sources, coverage) is that of
#' the package *bmassa*, and a table of taxa standardized by either package
#' can be used by both.
#'
#' Workflow:
#' * [standardize_taxa()]: classification and identifier of each taxon in the
#'   Catalogue of Life (needs internet).
#' * [list_traits()]: the traits of the reference, by broad group.
#' * [check_coverage()]: from which taxonomic level each trait of each taxon
#'   would come.
#' * [get_traits()]: the traits of each taxon, with the level, the name and
#'   the sources of the node they come from.
#' * [simulate()][simulate.btrets_traits()]: joint draws of the values, with the
#'   errors that the models share between taxa, to carry their uncertainty to
#'   an analysis.
#' * [pivot_traits()]: one row per taxon (and draw) and one column per trait
#'   or modality.
#' * [cite_sources()] and [get_reference()]: the sources to cite and the
#'   reference tables.
#'
#' @keywords internal
"_PACKAGE"

## usethis namespace: start
## usethis namespace: end
NULL

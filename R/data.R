#' Example list of taxa
#'
#' A constructed list of 16 aquatic taxa (not field data) with their
#' classification in the Catalogue of Life eXtended Release, as returned by
#' [standardize_taxa()]. It shows the cases of [get_traits()]: species with
#' data of their own, species that take the values of their genus or family, a
#' genus (*Cyclotella* sp.) and a family (Chironomidae) as identified, a
#' ciliate, a snail without data up to its family (*Potamopyrgus
#' antipodarum*) and a fish, whose broad group has no traits in this version.
#'
#' @format A data frame with 16 rows and 18 columns:
#' \describe{
#'   \item{taxon_id}{Identifier of the taxon (text).}
#'   \item{broad_group}{`"phytoplankton"`, `"zooplankton"`, `"macroinvertebrate"` or `"fish"`.}
#'   \item{scientific_name}{Name as identified.}
#'   \item{kingdom, phylum, class, order, family, genus, species}{Classification
#'     in the COL XR; `NA` below the rank of the taxon or where the COL XR has no
#'     name at that rank.}
#'   \item{col_id, col_name, col_rank, col_status}{Identifier, accepted name,
#'     rank and status of the name given in the COL XR.}
#'   \item{match_type, match_confidence}{How the name was matched, and the
#'     confidence of the matching service (0-100).}
#'   \item{col_release}{Release of the COL XR.}
#'   \item{note}{Notes of [standardize_taxa()].}
#' }
#' @source Built by `data-raw/examples.R` with [standardize_taxa()] (COL26.10
#'   XR).
#' @examples
#' example_taxa[, c("taxon_id", "broad_group", "scientific_name", "family")]
"example_taxa"

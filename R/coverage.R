# Coverage of a list of taxa by the reference ----------------------------------------

#' From which taxonomic level the traits of each taxon will come
#'
#' `check_coverage()` goes through the taxa and says, for each trait, from
#' which node of the reference its values would be taken by [get_traits()]:
#' the taxon itself, or its genus, family... Use it to see which taxa rest on
#' their own data and which on relatives, and how far `max_level` matters.
#'
#' @inheritParams get_traits
#'
#' @return A data frame of class `btrets_coverage` with one row per taxon and
#'   trait (as the pairs of [get_traits()]): `taxon_id`, `broad_group`,
#'   `scientific_name` (if in `taxa`), `trait`, `trait_type`, `match_level`,
#'   `match_name`, `n_records`, `status` and `reason` (as in [get_traits()]).
#'   Its `print()` method summarizes the levels by broad group.
#'
#' @export
#' @examples
#' cov <- check_coverage(example_taxa)
#' cov
#' as.data.frame(cov)[cov$trait == "cell_biovolume_um3",
#'                    c("taxon_id", "scientific_name", "match_level", "n_records")]
check_coverage <- function(taxa, traits = NULL, max_level = "root", reference = get_reference()) {
  check_data_frame(taxa)
  check_reference(reference)
  check_choice(max_level, node_levels)
  if (!is.null(traits)) check_traits_arg(traits, reference)
  tx <- check_taxa_table(taxa)
  m <- match_taxa_traits(tx, traits, max_level, reference)
  tr <- reference$traits
  out <- data.frame(taxon_id = m$taxon_id, broad_group = m$broad_group, stringsAsFactors = FALSE)
  if ("scientific_name" %in% names(tx)) {
    out$scientific_name <- tx$scientific_name[match(m$taxon_id, tx$taxon_id)]
  }
  out$trait <- m$trait
  out$trait_type <- tr$trait_type[match(m$trait, tr$trait)]
  out$match_level <- m$match_level
  out$match_name <- m$match_name
  out$n_records <- as.integer(reference$nodes$n_records[m$node])
  out$status <- m$status
  out$reason <- m$reason
  rownames(out) <- NULL
  attr(out, "max_level") <- max_level
  class(out) <- c("btrets_coverage", "data.frame")
  out
}

#' @export
print.btrets_coverage <- function(x, ...) {
  check_dots_empty(...)
  d <- as.data.frame(x)
  cat(sprintf("<btrets_coverage> %d taxa, %d combinations of taxon and trait; max_level = %s\n",
              length(unique(d$taxon_id)), sum(d$status != "not_applicable"), attr(x, "max_level")))
  for (g in broad_group_levels[broad_group_levels %in% d$broad_group]) {
    s <- d[d$broad_group == g, ]
    na <- s$status == "not_applicable"
    if (all(na)) {
      cat(sprintf("  %-18s no traits in the reference\n", g))
      next
    }
    s <- s[!na, ]
    tab <- table(factor(s$match_level, levels = node_levels))
    tab <- tab[tab > 0]
    ne <- sum(s$status == "not_estimable")
    cat(sprintf("  %-18s %d taxa x traits: %s%s\n", g, nrow(s),
                if (length(tab)) paste(sprintf("%s %d", names(tab), as.integer(tab)), collapse = ", ") else "none",
                if (ne) sprintf(", not estimable %d", ne) else ""))
  }
  invisible(x)
}

#' @export
as.data.frame.btrets_coverage <- function(x, ...) {
  attr(x, "max_level") <- NULL
  class(x) <- "data.frame"
  x
}

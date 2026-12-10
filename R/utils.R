# Shared vocabularies and helpers (internal) -----------------------------------

# Broad groups of taxa, as in bmassa, so that a table of taxa can be shared
# between the two packages.
broad_group_levels <- c("phytoplankton", "bacterioplankton", "zooplankton", "macroinvertebrate",
                        "fish", "amphibian")

# Main ranks of the taxonomy, from the highest to the lowest (the columns of a
# table of taxa and the levels of the models), and the levels of the nodes of
# the reference, from the lowest (the root holds all the taxa with data).
main_ranks <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
node_levels <- c("species", "genus", "family", "order", "class", "phylum", "kingdom", "root")
level_plurals <- c(species = "species", genus = "genera", family = "families", order = "orders",
                   class = "classes", phylum = "phyla", kingdom = "kingdoms")

# Kingdoms of the prokaryotes in the COL XR and in other classifications.
bacteria_kingdoms <- c("Bacteria", "Bacillati", "Fusobacteriati", "Pseudomonadati", "Thermotogati")
archaea_kingdoms <- c("Archaea", "Methanobacteriati", "Nanobdellati", "Promethearchaeati",
                      "Thermoproteati")
prokaryote_kingdoms <- c("Monera", "Prokaryota", "Prokaryotae")
# Kingdoms of the protists in the COL XR (ciliates and other protozooplankton).
protist_kingdoms <- c("Chromista", "Protozoa")

trait_type_levels <- c("continuous", "binary", "categorical", "fuzzy")
status_levels <- c("estimated", "not_estimable", "not_applicable")

# Append a note to existing notes (vectorised over `old`).
append_note <- function(old, new) {
  if (length(old) == 0L) {
    return(character())
  }
  ifelse(is.na(new) | !nzchar(new), old,
         ifelse(is.na(old) | !nzchar(old), new, paste(old, new, sep = "; ")))
}

# Character vector of text values from a column (factors as text).
as_text <- function(x) {
  as.character(x)
}

# A column of text (or factor, or all NA); NA allowed or not.
check_text_column <- function(data, column, arg, allow_na = FALSE, call = sys.call(-1)) {
  x <- data[[column]]
  if (!is.character(x) && !is.factor(x) && !all(is.na(x))) {
    abort_input(sprintf("Column '%s' of `%s` must be text, not %s.", column, arg, class(x)[1L]),
                column = column, call = call)
  }
  if (!allow_na && anyNA(x)) {
    abort_input(sprintf("Column '%s' of `%s` has missing values in %s.", column, arg,
                        format_rows(which(is.na(x)))),
                column = column, rows = which(is.na(x)), call = call)
  }
  invisible(data)
}

# A column of allowed text values; NA allowed or not.
check_values_in <- function(data, column, allowed, allow_na = TRUE, arg = "data",
                            call = sys.call(-1)) {
  x <- as_text(data[[column]])
  bad <- which(!is.na(x) & !x %in% allowed)
  if (length(bad) > 0L) {
    abort_input(
      sprintf(
        "Column '%s' of `%s` has values that are not allowed (%s in %s). Allowed values: %s.",
        column, arg, format_items(quote_items(unique(x[bad])), max = 5L),
        format_rows(bad), format_items(quote_items(allowed), max = Inf)
      ),
      column = column, rows = bad, call = call
    )
  }
  if (!allow_na && anyNA(x)) {
    rows <- which(is.na(x))
    abort_input(
      sprintf("Column '%s' of `%s` has missing values in %s.", column, arg, format_rows(rows)),
      column = column, rows = rows, call = call
    )
  }
  invisible(data)
}

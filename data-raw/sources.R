# Helpers for the source registry (data-raw/sources.csv), used by the build
# scripts of data-raw/. Run them from the package root.
#
# Original files are read from the folder given by the environment variable
# BTRETS_DATABASES (default "data-raw/databases"), with one subfolder per
# source as in the `files` column of the registry, e.g.
#   Sys.setenv(BTRETS_DATABASES = "path/to/databases")
#
# Status (column `status`): included, planned, excluded.
# Permission states (column `permission`), as in bmassa:
#   not_needed     the licence allows redistribution (CC BY 4.0, CC0, Etalab 2.0
#                  (Licence Ouverte), MIT, or CC BY-NC 4.0, whose non-commercial
#                  condition then applies to the values derived from the
#                  source; see inst/COPYRIGHTS)
#   pending        permission requested or to be requested from the authors
#   unverified     licence not yet checked
#   granted        permission received (note who and when in `note`)
#   refused        permission refused: the source must be removed
#   not_requested  source not used as data (status "excluded")
#
# Unlike the parameters of the models of bmassa, the trait values of a node
# with data of a single taxon are the values of the source: the package holds
# the records of the sources it includes, so a source enters the tables only
# when its records can be redistributed (or, for a build that is not
# distributed, with BTRETS_INCLUDE_PENDING = "true").

databases_dir <- function() Sys.getenv("BTRETS_DATABASES", "data-raw/databases")

read_sources <- function(path = "data-raw/sources.csv") {
  s <- utils::read.csv(path, stringsAsFactors = FALSE, encoding = "UTF-8", na.strings = "")
  stopifnot(!anyDuplicated(s$source_id),
            all(s$status %in% c("included", "planned", "excluded")),
            all(s$permission %in% c("not_needed", "pending", "unverified", "granted",
                                    "refused", "not_requested")))
  s
}

# TRUE when the records of a source can be distributed openly as things stand.
redistributable <- function(permission) permission %in% c("not_needed", "granted")

# Whether a source enters the tables built now.
use_source <- function(source_id, sources = read_sources()) {
  include_pending <- tolower(Sys.getenv("BTRETS_INCLUDE_PENDING", "false")) == "true"
  i <- match(source_id, sources$source_id)
  if (anyNA(i)) stop("Unknown source: ", paste(source_id[is.na(i)], collapse = ", "))
  p <- sources$permission[i]
  sources$status[i] == "included" &
    (redistributable(p) | (include_pending & p %in% c("pending", "unverified")))
}

# Paths of the original files of a source, after checking their MD5 checksums.
source_files <- function(source_id, sources = read_sources()) {
  s <- sources[sources$source_id == source_id, ]
  if (nrow(s) != 1L) stop("Unknown source: ", source_id)
  files <- strsplit(s$files, ";", fixed = TRUE)[[1]]
  md5 <- strsplit(s$md5, ";", fixed = TRUE)[[1]]
  path <- file.path(databases_dir(), files)
  found <- file.exists(path)
  if (!all(found)) {
    stop("Original files not found under BTRETS_DATABASES (", databases_dir(), "):\n",
         paste(files[!found], collapse = "\n"))
  }
  got <- unname(tools::md5sum(path))
  if (!identical(got, md5)) {
    stop("MD5 checksums differ from data-raw/sources.csv for:\n",
         paste(files[got != md5], collapse = "\n"))
  }
  stats::setNames(path, files)
}

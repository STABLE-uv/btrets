# Download of the FishBase tables used by btrets
#
# Reads with rfishbase the tables of the FishBase release v26.06 (June 2026)
# that data-raw/fishbase.R uses, and writes each one as a CSV file (UTF-8, LF
# line ends, "" for missing values, dates in UTC) in the folder
# froese_pauly_2026 of BTRETS_DATABASES (default data-raw/databases), with
# download_info.csv: rows, columns and MD5 of each file, which go to the
# columns files and md5 of data-raw/sources.csv.
#
# FishBase: Froese R, Pauly D (eds) (2026). FishBase, version 06/2026,
# www.fishbase.org, licence CC BY-NC 4.0. rfishbase (>= 5.0.4) reads the
# parquet snapshots of the release published on Source Cooperative
# (https://data.source.coop/cboettig/fishbase/fb/v26.06/parquet/).
#
# Needs internet, R >= 4.2 (UTF-8 strings on Windows), rfishbase >= 5.0.4 and
# duckdb (used by duckdbfs to read the parquet files; it is not always
# installed with them):
#   install.packages("rfishbase", repos = c("https://ropensci.r-universe.dev",
#                                           "https://cloud.r-project.org"))
#   install.packages("duckdb")
# Run from the root of the development repository:
#   source("data-raw/download_fishbase.R")

local({
  if (!requireNamespace("rfishbase", quietly = TRUE) ||
      utils::packageVersion("rfishbase") < "5.0.4") {
    stop("Install rfishbase >= 5.0.4 first (see the header of data-raw/download_fishbase.R).")
  }
  if (!requireNamespace("duckdb", quietly = TRUE)) stop("Install duckdb first: install.packages(\"duckdb\").")
  if (!isTRUE(l10n_info()[["UTF-8"]])) stop("Run it in R >= 4.2 with a UTF-8 locale.")

  release <- "26.06"
  tables <- c("species", "families", "ecology", "reproduc", "maturity", "popgrowth", "fecundity")
  out <- file.path(Sys.getenv("BTRETS_DATABASES", "data-raw/databases"), "froese_pauly_2026")
  dir.create(out, recursive = TRUE, showWarnings = FALSE)

  releases <- rfishbase::available_releases("fishbase")
  if (!release %in% releases) {
    stop("Release ", release, " not found; available: ", paste(releases, collapse = ", "))
  }

  write_table <- function(d, path) {
    for (j in seq_along(d)) {
      x <- d[[j]]
      if (inherits(x, "POSIXt")) {
        d[[j]] <- format(x, "%Y-%m-%d %H:%M:%S", tz = "UTC")
      } else if (inherits(x, "Date")) {
        d[[j]] <- format(x, "%Y-%m-%d")
      } else if (is.list(x)) {
        # Binary or nested fields, if any: one text value per row.
        d[[j]] <- vapply(x, function(v) if (length(v) == 0L) NA_character_ else
          paste(format(v), collapse = ";"), character(1))
      } else if (is.character(x)) {
        d[[j]] <- enc2utf8(x)
      } else if (!is.numeric(x) && !is.logical(x) || inherits(x, "integer64")) {
        d[[j]] <- as.character(x)
      }
    }
    # Binary connection: LF line ends on every system, so that the MD5 is the
    # same wherever the file is written.
    con <- file(path, open = "wb")
    on.exit(close(con))
    utils::write.csv(d, con, row.names = FALSE, na = "")
  }

  info <- do.call(rbind, lapply(tables, function(tb) {
    message("Reading ", tb, " ...")
    d <- as.data.frame(rfishbase::fb_tbl(tb, server = "fishbase", version = release))
    file <- paste0(tb, ".csv")
    path <- file.path(out, file)
    write_table(d, path)
    data.frame(table = tb, file = file, rows = nrow(d), columns = ncol(d),
               md5 = unname(tools::md5sum(path)), stringsAsFactors = FALSE)
  }))
  info$release <- release
  info$rfishbase <- as.character(utils::packageVersion("rfishbase"))
  info$downloaded <- format(Sys.time(), "%Y-%m-%d %H:%M:%S", tz = "UTC")
  utils::write.csv(info, file.path(out, "download_info.csv"), row.names = FALSE)
  print(info[c("file", "rows", "columns", "md5")], row.names = FALSE)
  message("Files written in ", normalizePath(out))
})

# Download of the original files of the sources
#
# Downloads the original files of the sources (and the metadata record of
# each deposit, with its licence) into BTRETS_DATABASES (default
# data-raw/databases), one folder per source, and checks their SHA-256
# against the checksums recorded when the sources were inventoried
# (2026-12-09). Files already present with the right checksum are not
# downloaded again. The table printed at the end gives the MD5 of each file,
# which goes to the column md5 of data-raw/sources.csv. The tables of FishBase
# are written by data-raw/download_fishbase.R.
#
# Run from the root of the development repository (needs internet):
#   source("data-raw/download_sources.R")
# SHA-256 with tools::sha256sum() (R >= 4.5.0) or, if missing, the package
# digest or openssl; without any of them only the MD5 is reported.

local({
  databases <- Sys.getenv("BTRETS_DATABASES", "data-raw/databases")
  old <- options(timeout = max(600, getOption("timeout")))
  on.exit(options(old), add = TRUE)

  # One row per file. sha256 = NA: no checksum recorded (metadata records,
  # which change with every view count); only reported.
  files <- data.frame(
    source_id = c(
      "laplace_treyture_2021", "laplace_treyture_2021",
      "beisner_2021", "beisner_2021",
      "obertegger_wallace_2023",
      "sarremejane_2020", "sarremejane_2020",
      "brosse_2021", "brosse_2021", "brosse_2021",
      "oliveira_2017", "oliveira_2017",
      "trochet_2014", "trochet_2014"
    ),
    file = c(
      "phytoplankton_traits_france_v2.csv", "metadata_dataverse.json",
      "Functionaltraitsmatrix.csv", "metadata_zenodo.json",
      "water-15-01459-s001.zip",
      "DISPERSE.xlsx", "metadata_figshare.json",
      "FISHMORPH_Database.csv", "FISHMORPH_Readme.csv", "metadata_rodare.json",
      "AmphiBIO_v1.zip", "metadata_figshare.json",
      "oo_32985.xlsx", "metadata_zenodo.json"
    ),
    url = c(
      "https://entrepot.recherche.data.gouv.fr/api/access/datafile/102951",
      "https://entrepot.recherche.data.gouv.fr/api/datasets/:persistentId/?persistentId=doi:10.15454/GJGIAH",
      "https://zenodo.org/api/records/6209170/files/Functionaltraitsmatrix.csv/content",
      "https://zenodo.org/api/records/6209170",
      "https://www.mdpi.com/article/10.3390/w15081459/s1",
      "https://ndownloader.figshare.com/files/24964343",
      "https://api.figshare.com/v2/articles/12417251",
      "https://rodare.hzdr.de/api/files/e751e174-235b-4ab3-89a6-682be3d30bc8/FISHMORPH_Database.csv",
      "https://rodare.hzdr.de/api/files/e751e174-235b-4ab3-89a6-682be3d30bc8/FISHMORPH_Readme.csv",
      "https://rodare.hzdr.de/api/records/1316",
      "https://ndownloader.figshare.com/files/8828578",
      "https://api.figshare.com/v2/articles/4644424/versions/5",
      "https://zenodo.org/api/records/901986/files/oo_32985.xlsx/content",
      "https://zenodo.org/api/records/901986"
    ),
    sha256 = c(
      "8c620d351b4a840961060e924dcaf9fd5d3c2679f9173365571616acbafed6b9", NA,
      "95f340721843eb7d18d0dfca03d9124a48052b801022095476ed587d994d0a43", NA,
      "2ffd4c775c6f5f616d3bd41ec8ea6b59fd5ef5671a08f25cead941c1ebb7a23b",
      "846eb60466e524f08538f04e5da92bdb283a0da65241ef417a35b94ac5e23f53", NA,
      "681811eca22f7774461831df4e257641491e25cb37a9d72a6af1d6c8888ee74e", NA, NA,
      "15185ffec078423ff7b99d1f16d4daa351a5a8861dd27e5574d05f9a58bc4626", NA,
      "7fe75f892d99422bb2d0e5924c89be9720ef3c6472eca499596cae1f76b413c1", NA
    ),
    stringsAsFactors = FALSE
  )

  sha256 <- function(path) {
    if (exists("sha256sum", envir = asNamespace("tools"), inherits = FALSE)) {
      return(unname(get("sha256sum", envir = asNamespace("tools"))(path)))
    }
    if (requireNamespace("digest", quietly = TRUE)) {
      return(digest::digest(file = path, algo = "sha256"))
    }
    if (requireNamespace("openssl", quietly = TRUE)) {
      con <- file(path, open = "rb")
      on.exit(close(con))
      return(as.character(openssl::sha256(con)))
    }
    NA_character_
  }

  status <- character(nrow(files))
  for (i in seq_len(nrow(files))) {
    dir <- file.path(databases, files$source_id[i])
    dir.create(dir, showWarnings = FALSE, recursive = TRUE)
    dest <- file.path(dir, files$file[i])
    expected <- files$sha256[i]
    if (file.exists(dest) && !is.na(expected) && identical(sha256(dest), expected)) {
      status[i] <- "already present"
      next
    }
    # Downloaded to a temporary file first, so that a failed download does not
    # overwrite a file already in the folder (such as one saved by hand).
    ok <- tryCatch({
      tmp <- tempfile()
      utils::download.file(files$url[i], tmp, mode = "wb", quiet = TRUE)
      file.copy(tmp, dest, overwrite = TRUE)
      unlink(tmp)
      TRUE
    }, error = function(e) {
      status[i] <<- if (grepl("mdpi.com", files$url[i], fixed = TRUE)) {
        # The server of MDPI refuses scripted downloads.
        paste("download refused: save it by hand from", files$url[i], "(opened in a browser)")
      } else {
        paste("download failed:", conditionMessage(e))
      }
      FALSE
    })
    if (!ok) next
    got <- sha256(dest)
    status[i] <- if (is.na(expected)) {
      "downloaded (no checksum recorded)"
    } else if (is.na(got)) {
      "downloaded (SHA-256 not computed)"
    } else if (identical(got, expected)) {
      "downloaded, SHA-256 ok"
    } else {
      "DIFFERENT SHA-256: the file changed since the inventory"
    }
  }

  path <- file.path(databases, files$source_id, files$file)
  files$md5 <- ifelse(file.exists(path), unname(tools::md5sum(path)), NA_character_)
  files$status <- status
  print(files[, c("source_id", "file", "status", "md5")], right = FALSE, row.names = FALSE)
  bad <- grepl("failed|refused|DIFFERENT", status)
  if (any(bad)) {
    message(sum(bad), " file(s) to check: download them from the url in this script ",
            "or tell the maintainer which checksum changed.")
  }
  invisible(files)
})

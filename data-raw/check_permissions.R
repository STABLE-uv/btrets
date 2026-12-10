# Report of the permissions of the sources and of the MD5 checksums of the
# original files.
#
# Run from the package root:
#   Rscript data-raw/check_permissions.R            # report
#   Rscript data-raw/check_permissions.R --release  # error if the tables of the
#                                                   # package hold records of a
#                                                   # source that cannot be
#                                                   # redistributed
#
# Criterion: the package holds the harmonised records of its sources (the
# value of a taxon with a single record is the value of the source), so only
# sources whose records can be redistributed may be in a released version.

source("data-raw/sources.R")

args <- commandArgs(trailingOnly = TRUE)
release <- "--release" %in% args

s <- read_sources()
used <- s[s$status %in% c("included", "planned"), ]
closed <- used[!redistributable(used$permission), ]

cat("Sources in use or planned:", nrow(used), "\n")
if (nrow(closed)) {
  cat("Without permission for open redistribution of their records:\n")
  for (i in seq_len(nrow(closed))) {
    cat(sprintf("  - %s [%s, %s]: %s\n", closed$source_id[i], closed$status[i],
                closed$permission[i], closed$licence[i]))
  }
} else {
  cat("All can be redistributed.\n")
}

nc <- used[grepl("NC", used$licence, fixed = TRUE), ]
if (nrow(nc)) {
  cat("Non-commercial licences (the condition applies to the values that rest on them):\n")
  for (i in seq_len(nrow(nc))) cat(sprintf("  - %s [%s]: %s\n", nc$source_id[i], nc$status[i], nc$licence[i]))
}

with_files <- used[!is.na(used$files), ]
for (id in with_files$source_id) {
  ok <- tryCatch({ source_files(id, s); TRUE }, error = function(e) {
    cat("  ! ", conditionMessage(e), "\n", sep = "")
    FALSE
  })
  if (ok) cat("  MD5 ok:", id, "\n")
}

# Sources whose records are in the tables of the package (R/sysdata.rda).
in_tables <- character()
if (file.exists("R/sysdata.rda")) {
  env <- new.env()
  load("R/sysdata.rda", envir = env)
  in_tables <- env$ref_tables$sources$source_id
}
blocked <- intersect(in_tables, s$source_id[!redistributable(s$permission)])
if (length(blocked)) {
  msg <- paste("the tables of the package hold records of sources that cannot be",
               "redistributed:", paste(blocked, collapse = ", "))
  if (release) stop("Release blocked: ", msg)
  cat("Problem:", msg, "\n")
}

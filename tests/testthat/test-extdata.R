# The data of the vignettes (inst/extdata) ------------------------------------------------

extdata <- function(...) system.file("extdata", ..., package = "btrets")

test_that("the files of the mesocosm experiment are complete and match their taxa", {
  files <- c("design.csv", "phytoplankton.csv", "zooplankton.csv", "macroinvertebrates.csv",
             "taxa.csv")
  expect_true(all(nzchar(vapply(files, function(f) extdata("azoxystrobin", f), ""))))
  design <- utils::read.csv(extdata("azoxystrobin", "design.csv"))
  expect_identical(nrow(design), 24L)
  expect_setequal(design$concentration_ug_L, c(0, 2, 20, 200))
  counts <- lapply(c(phytoplankton = "phytoplankton.csv", zooplankton = "zooplankton.csv",
                     macroinvertebrate = "macroinvertebrates.csv"), function(f) {
    utils::read.csv(extdata("azoxystrobin", f), check.names = FALSE)
  })
  for (x in counts) {
    expect_identical(names(x)[1:3], c("Day", "Treatment", "Concentration"))
    expect_identical(nrow(x), 120L)
  }
  taxa <- utils::read.csv(extdata("azoxystrobin", "taxa.csv"), colClasses = "character")
  expect_identical(anyDuplicated(taxa$taxon_id), 0L)
  ids <- unlist(lapply(names(counts), function(g) {
    gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(names(counts[[g]])[-(1:3)])))
  }))
  expect_true(all(taxa$taxon_id %in% ids))
  expect_identical(as.vector(table(taxa$broad_group)[c("phytoplankton", "zooplankton",
                                                       "macroinvertebrate")]), c(42L, 33L, 29L))
})

test_that("the phytoplankton of Tuesday Lake are nodes of its webs", {
  nodes <- utils::read.csv(extdata("tuesday_lake", "nodes.csv"))
  taxa <- utils::read.csv(extdata("tuesday_lake", "taxa.csv"), colClasses = "character")
  expect_true(all(taxa$taxon_id %in% nodes$node[nodes$category == "producer"]))
  expect_true(all(taxa$broad_group == "phytoplankton"))
  expect_false(anyNA(taxa$genus))
})

test_that("the results of the taxa left out one at a time are complete", {
  loo <- utils::read.csv(extdata("validation", "leave_one_out.csv.gz"))
  expect_named(loo, c("trait", "type", "scale", "broad_group", "phylum", "class", "taxon",
                      "modality", "level", "bad", "eta", "tau", "tau_constant", "y", "root"))
  expect_true(all(loo$trait %in% list_traits()$trait))
  expect_setequal(unique(loo$type), c("continuous", "binary", "categorical", "fuzzy"))
  expect_true(all(loo$tau >= 0, na.rm = TRUE))
  # The SD with the same variances at every probability, for the binary,
  # categorical and fuzzy-coded traits only (version 0.6.0).
  cont <- loo$type == "continuous"
  expect_true(all(is.na(loo$tau_constant[cont])))
  expect_true(all(loo$tau_constant[!cont & !loo$bad] >= 0))
})

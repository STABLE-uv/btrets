# check_coverage() ---------------------------------------------------------------------

test_that("check_coverage() gives the levels of get_traits(), one row per taxon and trait", {
  cov <- check_coverage(example_taxa)
  tr <- as.data.frame(suppressWarnings(get_traits(example_taxa)))
  pairs <- tr[!duplicated(paste(tr$taxon_id, tr$trait)), ]
  expect_identical(nrow(cov), nrow(pairs))
  expect_identical(cov$match_level, pairs$match_level)
  expect_identical(cov$status, pairs$status)
  expect_identical(cov$n_records, pairs$n_records)
  expect_identical(cov$reason, pairs$reason)
  expect_identical(as.data.frame(cov)$trait[cov$taxon_id == "t12"][1], "max_body_size")
})

test_that("check_coverage() keeps zero rows and checks its input", {
  z <- check_coverage(example_taxa[0, ])
  expect_identical(nrow(z), 0L)
  expect_error(check_coverage(example_taxa, max_level = "domain"), class = "btrets_error_input")
})

test_that("the print method summarises the levels by broad group", {
  expect_snapshot(print(check_coverage(example_taxa)))
  expect_snapshot(print(check_coverage(example_taxa, max_level = "genus")))
})

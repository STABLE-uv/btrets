# The workflow of dev/usage_examples.R ------------------------------------------------

test_that("the whole workflow runs on the example taxa", {
  taxa <- example_taxa
  expect_true(nrow(list_traits("zooplankton")) == 10L)
  cov <- check_coverage(taxa)
  expect_s3_class(cov, "btrets_coverage")
  expect_warning(tr <- get_traits(taxa), class = "btrets_warning_not_estimable")
  d <- as.data.frame(tr)
  expect_identical(unique(d$taxon_id), taxa$taxon_id)
  wide <- pivot_traits(tr)
  expect_identical(nrow(wide), nrow(taxa))
  s <- cite_sources(tr)
  expect_identical(sort(s$source_id), c("amador_invertebrates", "rimet_druart_2018"))
})

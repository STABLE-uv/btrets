# standardize_taxa() against the live GBIF API ----------------------------------------

test_that("the live service classifies a species (internet)", {
  skip_on_cran()
  skip_if_not_installed("curl")
  skip_if_not_installed("jsonlite")
  skip_if_offline("api.gbif.org")
  s <- standardize_taxa(data.frame(taxon_id = "a", broad_group = "zooplankton",
                                   scientific_name = "Daphnia magna"), quiet = TRUE)
  expect_identical(c(s$genus, s$family), c("Daphnia", "Daphniidae"))
  expect_identical(s$match_type, "exact")
})

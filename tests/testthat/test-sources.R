# cite_sources() ----------------------------------------------------------------------

test_that("cite_sources() lists all the sources or those of a result", {
  all <- cite_sources()
  expect_identical(all$source_id, c("amador_invertebrates", "rimet_druart_2018"))
  expect_identical(all$licence, c("CC BY 4.0", "CC BY 4.0"))
  expect_true(all(is.na(all$n_values)))
  tr <- suppressWarnings(get_traits(example_taxa[1:5, ]))
  s <- cite_sources(tr)
  expect_identical(s$source_id, "rimet_druart_2018")
  # Five phytoplankton taxa: 19 traits each, minus those without data.
  d <- as.data.frame(tr)
  n <- sum(!duplicated(paste(d$taxon_id, d$trait)) & d$status == "estimated")
  expect_identical(s$n_values, n)
  expect_error(cite_sources(example_taxa), class = "btrets_error_input")
})

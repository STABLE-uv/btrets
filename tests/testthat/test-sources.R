# cite_sources() ----------------------------------------------------------------------

test_that("cite_sources() lists all the sources or those of a result", {
  all <- cite_sources()
  expect_identical(all$source_id, c("amador_invertebrates", "beisner_2021", "brosse_2021", "froese_pauly_2026",
                                    "laplace_treyture_2021", "obertegger_wallace_2023", "oliveira_2017",
                                    "rimet_druart_2018", "sarremejane_2020", "trochet_2014"))
  expect_identical(all$licence[all$source_id %in% c("froese_pauly_2026", "laplace_treyture_2021", "sarremejane_2020")],
                   c("CC BY-NC 4.0", "etalab 2.0", "CC0 1.0"))
  expect_true(all(is.na(all$n_values)))
  tr <- suppressWarnings(get_traits(example_taxa[1:5, ]))
  s <- cite_sources(tr)
  expect_identical(s$source_id, c("laplace_treyture_2021", "rimet_druart_2018"))
  # Pairs of taxon and trait whose values rest on data of each source (a trait
  # fed by both sources counts for both).
  d <- as.data.frame(tr)
  d <- d[d$status == "estimated" & !duplicated(paste(d$taxon_id, d$trait)), ]
  n <- vapply(s$source_id, function(id) sum(grepl(id, d$sources, fixed = TRUE)), integer(1))
  expect_identical(s$n_values, unname(n))
  expect_error(cite_sources(example_taxa), class = "btrets_error_input")
})

# get_traits() ------------------------------------------------------------------------

tr_all <- function(...) suppressWarnings(get_traits(...))
rows_of <- function(tr, id, trait) {
  d <- as.data.frame(tr)
  d[d$taxon_id %in% id & d$trait %in% trait, , drop = FALSE]
}

test_that("a species with its own record gets the values of the source", {
  tr <- tr_all(example_taxa)
  d <- rows_of(tr, "t02", c("cell_biovolume_um3", "cells_per_colony", "colonial", "flagellate"))
  # Rows follow the order of the reference: biovolume, cells, flagella, colonial.
  expect_identical(d$trait, c("cell_biovolume_um3", "cells_per_colony", "flagellate", "colonial"))
  # Microcystis aeruginosa, Rimet & Druart (2018), Appendix 1, Excel row 117:
  # cell biovolume 65.4167 um3, 80 cells per colony, no flagella, colonial.
  expect_equal(d$value, c(65.41666667, 80, 0, 1), tolerance = 1e-8)
  expect_identical(unique(d$match_level), "species")
  expect_identical(unique(d$match_name), "Microcystis aeruginosa")
  expect_identical(unique(d$n_values), 1L)
  expect_identical(unique(d$sources), "rimet_druart_2018")
  expect_identical(d$unit, c("um3", "cells", "proportion", "proportion"))
})

test_that("a species without data takes the mean of the genera of its family", {
  tr <- tr_all(example_taxa, traits = "max_body_size")
  d <- rows_of(tr, "t12", "max_body_size")
  # Centroptilum luteolum: no genus in traits.xlsx; Baetidae has Baetis
  # (0, 0.75, 0.25, 0), Callibaetis, Cloeon and Procloeon (0, 1, 0, 0 each),
  # Excel rows 31, 50, 67 and 214: small = (0.75 + 1 + 1 + 1) / 4 = 0.9375,
  # medium = 0.25 / 4 = 0.0625.
  expect_identical(d$modality, c("tiny", "small", "medium", "large"))
  expect_equal(d$value, c(0, 0.9375, 0.0625, 0))
  expect_identical(unique(d$match_level), "family")
  expect_identical(unique(d$match_name), "Baetidae")
  expect_identical(unique(d$n_values), 4L)
  expect_identical(unique(d$unit), "affinity")
})

test_that("max_level limits the substitution", {
  expect_warning(tr <- get_traits(example_taxa, traits = "max_body_size", max_level = "genus"),
                 class = "btrets_warning_not_estimable")
  d <- rows_of(tr, c("t12", "t13"), "max_body_size")
  expect_identical(d$status, c("not_estimable", "not_estimable"))
  expect_true(all(is.na(d$value)))
  expect_match(d$reason[1], "no data for the taxon or its relatives up to the genus")
  expect_match(d$reason[2], "identified to family, above `max_level` \\(genus\\)")
  # Daphnia magna has its genus: still estimated.
  expect_identical(unique(rows_of(tr, "t06", "max_body_size")$match_level), "genus")
})

test_that("a taxon without data up to max_level is not estimable, not zero", {
  tr <- tr_all(example_taxa)
  d <- rows_of(tr, "t15", get_reference()$traits$trait)
  expect_identical(nrow(d), 10L)
  expect_identical(unique(d$status), "not_estimable")
  expect_true(all(is.na(d$value)) && all(is.na(d$modality)))
})

test_that("traits not defined for a broad group are not applicable", {
  tr <- tr_all(example_taxa)
  f <- as.data.frame(tr)[as.data.frame(tr)$taxon_id == "t16", ]
  expect_identical(nrow(f), 1L)
  expect_true(is.na(f$trait))
  expect_identical(f$status, "not_applicable")
  expect_match(f$reason, "no traits for the broad group 'fish'")
  tr2 <- tr_all(example_taxa[c(1, 6), ], traits = c("colonial", "voltinism"))
  d <- as.data.frame(tr2)
  expect_identical(d$status[d$taxon_id == "t01" & d$trait == "voltinism"], "not_applicable")
  expect_identical(d$status[d$taxon_id == "t06" & d$trait == "colonial"], "not_applicable")
})

test_that("profiles of categorical and fuzzy traits sum to 1", {
  d <- as.data.frame(tr_all(example_taxa))
  d <- d[d$status == "estimated" & d$trait_type %in% c("categorical", "fuzzy"), ]
  s <- tapply(d$value, paste(d$taxon_id, d$trait), sum)
  expect_true(all(abs(s - 1) < 1e-12))
  expect_true(all(d$value >= 0 & d$value <= 1))
})

test_that("rows follow the order of taxa, whatever it is", {
  tr <- as.data.frame(tr_all(example_taxa))
  perm <- example_taxa[c(9, 3, 16, 1, 12), ]
  tp <- as.data.frame(tr_all(perm))
  expect_identical(unique(tp$taxon_id), perm$taxon_id)
  for (id in perm$taxon_id) {
    a <- tr[tr$taxon_id == id, ]
    b <- tp[tp$taxon_id == id, ]
    rownames(a) <- rownames(b) <- NULL
    expect_identical(a, b)
  }
})

test_that("zero rows give zero rows with the same columns", {
  tr <- get_traits(example_taxa[0, ])
  full <- tr_all(example_taxa)
  expect_identical(nrow(tr), 0L)
  expect_identical(names(tr), names(full))
  expect_identical(vapply(as.data.frame(tr), class, ""), vapply(as.data.frame(full), class, ""))
})

test_that("a taxon is matched by its lowest named rank, skipping missing ranks", {
  tx <- data.frame(taxon_id = c(1, 2), broad_group = "zooplankton", kingdom = "Animalia",
                   family = c("Daphniidae", "Daphniidae"), genus = c("Daphnia", NA),
                   species = c("Daphnia nonexistens", NA))
  d <- as.data.frame(tr_all(tx, traits = "voltinism"))
  expect_identical(d$taxon_id[1], "1")
  expect_identical(unique(d$match_level[d$taxon_id == "1"]), "genus")
  expect_identical(unique(d$match_level[d$taxon_id == "2"]), "family")
})

test_that("kingdoms: homonyms need a kingdom, and another kingdom is reported", {
  ref <- get_reference()
  # A copy of the reference with the genus Daphnia also in the plants.
  extra <- ref$nodes[ref$nodes$trait == "voltinism" & ref$nodes$level == "genus" &
                       ref$nodes$name == "Daphnia", ]
  extra$kingdom <- "Plantae"
  extra$node_id <- paste0(extra$node_id, "_plant")
  ref$nodes <- rbind(ref$nodes, extra)
  tx <- data.frame(taxon_id = c("a", "b", "c"), broad_group = "zooplankton",
                   kingdom = c(NA, "Animalia", "Fungi"), genus = "Daphnia")
  d <- as.data.frame(tr_all(tx, traits = "voltinism", max_level = "genus", reference = ref))
  expect_identical(d$status[d$taxon_id == "a"], "not_estimable")
  expect_match(d$reason[d$taxon_id == "a"], "several kingdoms")
  expect_identical(unique(d$status[d$taxon_id == "b"]), "estimated")
  expect_match(d$reason[d$taxon_id == "c"], "is in the kingdom Animalia in the reference, not Fungi")
})

test_that("tibbles are accepted and grouped tables refused", {
  skip_if_not_installed("tibble")
  tb <- tibble::as_tibble(example_taxa[1:2, ])
  expect_identical(as.data.frame(tr_all(tb)), as.data.frame(tr_all(example_taxa[1:2, ])))
  # A grouped table (as from dplyr::group_by()) would have its groups ignored.
  grouped <- structure(tb, class = c("grouped_df", class(tb)))
  expect_error(get_traits(grouped), "grouped", class = "btrets_error_input")
})

test_that("invalid input is refused with a classed error", {
  e <- example_taxa
  expect_error(get_traits(e[, c("taxon_id", "scientific_name")]), class = "btrets_error_input")
  expect_error(get_traits(rbind(e[1, ], e[1, ])), "one row per combination", class = "btrets_error_input")
  bad <- e
  bad$broad_group[1] <- "algae"
  expect_error(get_traits(bad), "not allowed", class = "btrets_error_input")
  bad <- e
  bad$species[1] <- "formosa"
  expect_error(get_traits(bad), "binomial", class = "btrets_error_input")
  expect_error(get_traits(e[, c("taxon_id", "broad_group")]), "no classification",
               class = "btrets_error_input")
  expect_error(get_traits(e, traits = "colour"), "Unknown trait", class = "btrets_error_input")
  expect_error(get_traits(e, traits = c("colonial", "colonial")), class = "btrets_error_input")
  expect_error(get_traits(e, max_level = "Family"), class = "btrets_error_input")
  expect_error(get_traits(e, reference = list()), class = "btrets_error_input")
  expect_error(get_traits("Daphnia"), class = "btrets_error_input")
})

test_that("the print method summarises the result", {
  expect_snapshot(print(tr_all(example_taxa)))
})

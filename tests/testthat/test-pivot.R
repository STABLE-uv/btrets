# pivot_traits() ----------------------------------------------------------------------

test_that("pivot_traits() gives one row per taxon and one column per trait or modality", {
  tr <- suppressWarnings(get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial",
                                                              "trophic_mode", "voltinism")))
  w <- pivot_traits(tr)
  expect_identical(w$taxon_id, example_taxa$taxon_id)
  # Columns in the order of the reference (trophic_mode comes before colonial).
  expect_identical(names(w), c("taxon_id", "scientific_name", "cell_biovolume_um3",
                               "trophic_mode.autotrophic", "trophic_mode.mixotrophic",
                               "trophic_mode.heterotrophic", "colonial", "voltinism.semivoltine",
                               "voltinism.univoltine", "voltinism.multivoltine"))
  d <- as.data.frame(tr)
  v <- d$value[d$taxon_id == "t02" & d$trait == "cell_biovolume_um3"]
  expect_identical(w$cell_biovolume_um3[w$taxon_id == "t02"], v)
  # Not applicable or not estimable: NA, never 0.
  expect_true(is.na(w$voltinism.univoltine[w$taxon_id == "t01"]))
  expect_true(is.na(w$colonial[w$taxon_id == "t16"]))
  expect_equal(unname(rowSums(w[w$taxon_id == "t06", grep("^voltinism", names(w))])), 1)
  # Potamopyrgus antipodarum: no genus of its family in traits.xlsx; from its order.
  expect_false(is.na(w$voltinism.univoltine[w$taxon_id == "t15"]))
  expect_identical(unique(d$match_level[d$taxon_id == "t15" & d$trait == "voltinism"]), "order")
})

test_that("pivot_traits() spreads the SDs and the bounds of the intervals", {
  tr <- suppressWarnings(get_traits(example_taxa, traits = c("cell_biovolume_um3", "trophic_mode")))
  d <- as.data.frame(tr)
  for (what in c("sd", "lower", "upper")) {
    w <- pivot_traits(tr, what = what)
    expect_identical(names(w), names(pivot_traits(tr)))
    v <- d[[what]][d$taxon_id == "t02" & d$trait == "cell_biovolume_um3"]
    expect_identical(w$cell_biovolume_um3[w$taxon_id == "t02"], v)
  }
  expect_error(pivot_traits(tr, what = "median"), class = "btrets_error_input")
})

test_that("pivot_traits() refuses other objects", {
  expect_error(pivot_traits(example_taxa), class = "btrets_error_input")
})

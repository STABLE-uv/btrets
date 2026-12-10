# get_reference() and list_traits() --------------------------------------------------

ref <- get_reference()

test_that("the reference has its tables and unique nodes", {
  expect_s3_class(ref, "btrets_reference")
  expect_true(all(c("traits", "modalities", "nodes", "node_values", "components", "records", "record_taxa",
                    "sources", "info") %in% names(ref)))
  expect_false(anyDuplicated(ref$nodes$node_id) > 0)
  expect_false(anyDuplicated(paste(ref$nodes$trait, ref$nodes$level, ref$nodes$name, ref$nodes$kingdom)) > 0)
  expect_true(all(ref$nodes$trait %in% ref$traits$trait))
  expect_true(all(ref$nodes$level %in% c("species", "genus", "family", "order", "class", "phylum", "kingdom", "root")))
  expect_identical(sort(ref$nodes$trait[ref$nodes$level == "root"]), sort(ref$traits$trait))
  expect_true(all(ref$node_values$node_id %in% ref$nodes$node_id))
  ok <- paste(ref$modalities$trait, ref$modalities$modality)
  expect_true(all(paste(sub("\\|.*$", "", ref$node_values$node_id), ref$node_values$modality) %in% ok))
  expect_true(all(ref$record_taxa$source_id %in% ref$sources$source_id))
})

test_that("node estimates are in range, with their variances, and profiles sum to 1", {
  n <- ref$nodes
  ty <- ref$traits$trait_type[match(n$trait, ref$traits$trait)]
  mn <- ref$traits$mean[match(n$trait, ref$traits$trait)]
  e <- n$estimable
  expect_true(all(n$value[e & ty == "continuous" & mn %in% "geometric"] > 0))
  expect_true(all(n$value[e & ty == "continuous" & mn %in% "arithmetic"] >= 0))
  b <- n$value[e & ty == "binary"]
  expect_true(all(b >= 0 & b <= 1))
  expect_true(all(is.na(n$value[!e])) && all(is.na(n$pev[!e])))
  expect_true(all(n$pev[e & ty %in% c("continuous", "binary")] >= 0))
  expect_true(all(is.na(n$value[ty %in% c("categorical", "fuzzy")])))
  # Nodes without estimate: above the level with fixed intercepts only.
  expect_true(all(n$level[!e] %in% c("root", "kingdom", "phylum", "class", "order")))
  nv <- ref$node_values
  expect_true(all(nv$value >= 0 & nv$value <= 1) && all(nv$pev >= 0))
  s <- tapply(nv$value, nv$node_id, sum)
  expect_true(all(abs(s - 1) < 1e-9))
  expect_true(all(n$n_records >= 1L))
})

records_of <- function(trait, rank, name) {
  rt <- ref$record_taxa
  ids <- rt$record_id[!is.na(rt[[rank]]) & rt[[rank]] == name]
  r <- ref$records
  r[r$trait == trait & r$record_id %in% ids, ]
}

test_that("a taxon with records of its own keeps their mean, and the variance of that mean", {
  cp <- ref$components
  # cell_length_um: the variation between records of a taxon is estimated.
  w <- cp$variance[cp$trait == "cell_length_um" & cp$level == "within"]
  sp <- ref$nodes[ref$nodes$trait == "cell_length_um" & ref$nodes$level == "species", ]
  sp <- sp[sp$n_records == 2L, ][1:10, ]
  for (k in seq_len(nrow(sp))) {
    r <- records_of("cell_length_um", "species", sp$name[k])
    expect_identical(nrow(r), 2L)
    expect_equal(sp$value[k], 10^mean(log10(r$value)), tolerance = 1e-10)
    expect_equal(sp$pev[k], w / 2, tolerance = 1e-8)
  }
  # max_body_length_cm: one record per species, taken as known.
  expect_false(ref$traits$within_taxon[ref$traits$trait == "max_body_length_cm"])
  f <- ref$nodes[ref$nodes$trait == "max_body_length_cm" & ref$nodes$level == "species", ][1:20, ]
  expect_true(all(f$pev == 0))
  for (k in seq_len(nrow(f))) {
    r <- records_of("max_body_length_cm", "species", f$name[k])
    expect_equal(f$value[k], 10^mean(log10(r$value)), tolerance = 1e-10)
  }
})

test_that("FishBase gives fish traits from its species, stocks and studies", {
  tr <- ref$traits
  # The table of species has one record per species: taken as known (the few
  # species that the COL XR merges as synonyms are too few to estimate the
  # variation between records). The studies of maturity and growth repeat
  # species: the variation between them is estimated.
  one <- c("max_body_length_cm", "salinity_habitat", "vertical_habitat", "body_shape", "migration")
  expect_false(any(tr$within_taxon[tr$trait %in% one]))
  expect_true(all(tr$within_taxon[tr$trait %in% c("length_at_maturity_cm", "growth_coefficient_k")]))
  # A species with several studies keeps the geometric mean of its lengths at
  # first maturity, with the variance of that mean.
  cp <- ref$components
  w <- cp$variance[cp$trait == "length_at_maturity_cm" & cp$level == "within"]
  sp <- ref$nodes[ref$nodes$trait == "length_at_maturity_cm" & ref$nodes$level == "species", ]
  sp <- sp[sp$n_records >= 3L & !startsWith(sp$name, "~"), ][1:10, ]
  for (k in seq_len(nrow(sp))) {
    r <- records_of("length_at_maturity_cm", "species", sp$name[k])
    expect_identical(nrow(r), sp$n_records[k])
    expect_equal(sp$value[k], 10^mean(log10(r$value)), tolerance = 1e-10)
    # (the variances of the nodes are stored with 7 significant digits)
    expect_equal(sp$pev[k], w / nrow(r), tolerance = 1e-6)
  }
  # Traits shared with the amphibians.
  shared <- c("body_mass_max_g", "longevity_max_y", "age_at_maturity_y", "parental_care")
  expect_true(all(shared %in% list_traits("fish")$trait))
  expect_true(all(shared %in% list_traits("amphibian")$trait))
  expect_identical(tr$source_id[match(shared, tr$trait)],
                   c("oliveira_2017;froese_pauly_2026", "oliveira_2017;froese_pauly_2026",
                     "trochet_2014;froese_pauly_2026", "trochet_2014;froese_pauly_2026"))
})

test_that("a node above the lowest level lies between its records and the estimate of its parent", {
  # The estimate of a node weighs the mean of the data below it against the
  # estimate of its parent: it lies between the extremes of both.
  n <- ref$nodes
  fam <- n[n$trait == "cell_biovolume_um3" & n$level == "family" & lengths(strsplit(n$path, "|", fixed = TRUE)) == 5L, ]
  ord <- n[n$trait == "cell_biovolume_um3" & n$level == "order", ]
  fam <- fam[1:25, ]
  for (k in seq_len(nrow(fam))) {
    r <- records_of("cell_biovolume_um3", "family", fam$name[k])
    expect_identical(nrow(r), fam$n_records[k])
    pv <- ord$value[ord$path == sub("\\|[^|]*$", "", fam$path[k])]
    expect_length(pv, 1L)
    lo <- min(r$value, pv) * (1 - 1e-10)
    hi <- max(r$value, pv) * (1 + 1e-10)
    expect_true(fam$value[k] >= lo && fam$value[k] <= hi)
    expect_true(fam$pev[k] > 0)
  }
  # A family profile of a fuzzy trait coded by genus.
  f <- n[n$trait == "voltinism" & n$level == "family" & n$name == "Baetidae", ]
  o <- n[n$trait == "voltinism" & n$level == "order" & n$path == sub("\\|[^|]*$", "", f$path), ]
  nv <- ref$node_values
  r <- records_of("voltinism", "family", "Baetidae")
  for (m in c("semivoltine", "univoltine", "multivoltine")) {
    v <- r$value[r$modality == m]
    v <- c(v, rep(0, length(unique(r$record_id)) - length(v)))
    fv <- nv$value[nv$node_id == f$node_id & nv$modality == m]
    ov <- nv$value[nv$node_id == o$node_id & nv$modality == m]
    if (!length(fv)) fv <- 0
    if (!length(ov)) ov <- 0
    expect_true(fv >= min(v, ov) - 1e-12 && fv <= max(v, ov) + 1e-12)
  }
})

test_that("traits with arithmetic means are modelled on the linear scale", {
  expect_identical(ref$traits$mean[ref$traits$trait == "oral_gape_position"], "arithmetic")
  expect_identical(ref$traits$scale[ref$traits$trait == "oral_gape_position"], "linear")
  sp <- ref$nodes[ref$nodes$trait == "oral_gape_position" & ref$nodes$level == "species", ]
  # Some species have 0, which a log scale could not take.
  expect_true(any(sp$value == 0))
  expect_identical(ref$traits$scale[ref$traits$trait == "body_elongation"], "log10")
})

test_that("a trait fed by two sources pools their records", {
  tr <- ref$traits
  expect_identical(tr$source_id[tr$trait == "cell_biovolume_um3"], "rimet_druart_2018;laplace_treyture_2021")
  nd <- ref$nodes[ref$nodes$trait == "cell_biovolume_um3" & ref$nodes$name == "Microcystis aeruginosa", ]
  # Rimet & Druart (2018), Excel row 117: 65.4167 um3; Laplace-Treyture et al.
  # (2021), line 383 of the file: 97 um3.
  expect_equal(nd$value, exp(mean(log(c(65.41666667, 97)))), tolerance = 1e-8)
  expect_identical(nd$n_records, 2L)
  expect_identical(nd$sources, "laplace_treyture_2021;rimet_druart_2018")
})

test_that("the components describe one model per trait and modality", {
  cp <- ref$components
  expect_true(all(cp$role %in% c("random", "fixed", "none", "finer")))
  key <- paste(cp$trait, cp$modality)
  expect_true(all(table(key) == 8L))
  expect_true(all(tapply(cp$role == "fixed", key, sum) <= 1L))
  expect_true(all(is.infinite(cp$variance[cp$role == "fixed"])))
  expect_true(all(is.finite(cp$variance[cp$role == "random" & cp$level != "within"])))
  expect_true(all(cp$variance[cp$role == "random"] >= 0))
  expect_true(all(cp$variance[cp$role %in% c("none", "finer") & cp$level != "within"] == 0))
  expect_true(all(is.na(cp$variance[cp$level == "within" & cp$role == "none"])))
  # The same roles for all the modalities of a trait.
  r <- tapply(paste(cp$level, cp$role), cp$trait, function(x) length(unique(x)))
  expect_true(all(r == 8L))
  # lowest_level and within_taxon of the traits.
  tr <- ref$traits
  low <- vapply(tr$trait, function(t) {
    x <- cp[cp$trait == t, ]
    x <- x[!duplicated(x$level) & x$level != "within", ]
    l <- x$level[x$role %in% c("random", "fixed")]
    l[length(l)]
  }, "")
  expect_identical(unname(low), tr$lowest_level)
  w <- vapply(tr$trait, function(t) any(cp$role[cp$trait == t & cp$level == "within"] == "random"), TRUE)
  expect_identical(unname(w), tr$within_taxon)
  expect_identical(tr$lowest_level[tr$trait %in% c("max_body_size", "cell_biovolume_um3")], c("species", "genus"))
})

test_that("the print method of the reference", {
  expect_snapshot(print(ref))
})

test_that("list_traits() describes the traits, by broad group", {
  all <- list_traits()
  expect_identical(all$trait, ref$traits$trait)
  ph <- list_traits("phytoplankton")
  expect_identical(nrow(ph), 64L)
  expect_true(all(grepl("rimet_druart_2018|laplace_treyture_2021", ph$source_id)))
  expect_identical(ph$mean[match(c("cell_biovolume_um3", "flagella_number", "colonial"), ph$trait)],
                   c("geometric", "arithmetic", NA))
  expect_identical(ph$within_taxon[ph$trait == "cell_biovolume_um3"], TRUE)
  mi <- list_traits("macroinvertebrate")
  expect_identical(mi$modalities[mi$trait == "voltinism"], "semivoltine;univoltine;multivoltine")
  expect_identical(mi$lowest_level[mi$trait == "voltinism"], "genus")
  expect_identical(nrow(list_traits("fish")), 27L)
  expect_identical(nrow(list_traits("amphibian")), 32L)
  expect_identical(nrow(list_traits("bacterioplankton")), 0L)
  expect_identical(names(list_traits("bacterioplankton")), names(all))
  expect_error(list_traits("algae"), class = "btrets_error_input")
})

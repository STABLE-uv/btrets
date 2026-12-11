# get_traits() ------------------------------------------------------------------------

tr_all <- function(...) suppressWarnings(get_traits(...))
rows_of <- function(tr, id, trait) {
  d <- as.data.frame(tr)
  d[d$taxon_id %in% id & d$trait %in% trait, , drop = FALSE]
}

comp_row <- function(ref, trait, level, modality = NA_character_) {
  cp <- ref$components
  cp <- cp[cp$trait == trait & cp$level == level & (if (is.na(modality)) is.na(cp$modality) else cp$modality %in% modality), ]
  stopifnot(nrow(cp) == 1L)
  cp
}
comp_var <- function(...) comp_row(...)$variance
comp_vmean <- function(...) comp_row(...)$vmean
node_of <- function(ref, trait, level, name) {
  n <- ref$nodes
  n <- n[n$trait == trait & n$level == level & n$name == name, ]
  stopifnot(nrow(n) == 1L)
  n
}

test_that("a species with records of its own keeps their mean, with the SD of a new record", {
  ref <- get_reference()
  tr <- tr_all(example_taxa)
  d <- rows_of(tr, "t02", c("cell_biovolume_um3", "cells_per_colony", "colonial", "flagellate"))
  # Rows follow the order of the reference: biovolume, cells, flagella, colonial.
  expect_identical(d$trait, c("cell_biovolume_um3", "cells_per_colony", "flagellate", "colonial"))
  # Microcystis aeruginosa, Rimet & Druart (2018), Appendix 1, Excel row 117:
  # cell biovolume 65.4167 um3, 80 cells per colony, no flagella, colonial;
  # Laplace-Treyture et al. (2021), line 383 of the file: cell biovolume 97
  # um3, no flagella. Biovolume and flagella pool the records of both sources.
  expect_equal(d$value, c(exp(mean(log(c(65.41666667, 97)))), 80, 0, 1), tolerance = 1e-8)
  expect_identical(unique(d$match_level), "species")
  expect_identical(unique(d$match_name), "Microcystis aeruginosa")
  expect_identical(d$n_records, c(2L, 1L, 2L, 1L))
  both <- "laplace_treyture_2021;rimet_druart_2018"
  expect_identical(d$sources, c(both, "rimet_druart_2018", both, "rimet_druart_2018"))
  expect_identical(d$unit, c("um3", "cells", "proportion", "proportion"))
  expect_identical(d$sd_scale, c("log10", "log10", "linear", "linear"))
  # These traits estimate the variation between records of a taxon: the SD is
  # that of a new record, s2_within (1 + 1/n), and the interval follows. For
  # the binary traits (version 0.6.0), s2_within is scaled by the variance
  # function of the taxon, p (1 - p) at the estimate of the model, over its
  # mean over the records.
  w <- vapply(d$trait, function(t) comp_var(ref, t, "within"), numeric(1), USE.NAMES = FALSE)
  sp <- lapply(d$trait, function(t) node_of(ref, t, "species", "Microcystis aeruginosa"))
  vf <- vapply(sp, function(n) n$vfun, numeric(1))
  expect_true(all(is.na(vf[1:2])))
  expect_true(all(vf[3:4] > 0 & vf[3:4] <= 0.25))
  scale <- c(1, 1, vf[3:4] / vapply(d$trait[3:4], function(t) comp_vmean(ref, t, "within"), numeric(1),
                                     USE.NAMES = FALSE))
  expect_equal(d$sd, sqrt(w * scale * (1 + 1 / d$n_records)), tolerance = 1e-6)
  expect_equal(d$sd^2, vapply(sp, function(n) n$pev, numeric(1)) + w * scale, tolerance = 1e-6)
  z <- stats::qnorm(0.975)
  expect_equal(d$lower[1:2], d$value[1:2] * 10^(-z * d$sd[1:2]))
  expect_equal(d$upper[1:2], d$value[1:2] * 10^(z * d$sd[1:2]))
  expect_equal(d$lower[3:4], pmax(d$value[3:4] - z * d$sd[3:4], 0))
  expect_equal(d$upper[3:4], pmin(d$value[3:4] + z * d$sd[3:4], 1))
  expect_identical(unique(d$uncertainty), "parameter;within_taxon")
  expect_identical(unique(d$interval), "prediction")
  expect_identical(unique(d$level), 0.95)
})

test_that("records of sources with one record per taxon are taken as known", {
  tr <- tr_all(example_taxa)
  # Squalius pyrenaicus: maximum length 26 cm (standard length) in the table
  # of species of FishBase (SpecCode 23607), and oral gape position
  # 0.495101048 in FISHMORPH, line 8724 of the file (a ratio, arithmetic mean).
  f <- rows_of(tr, "t16", c("max_body_length_cm", "oral_gape_position"))
  expect_equal(f$value, c(26, 0.495101048), tolerance = 1e-8)
  expect_identical(f$unit, c("cm", "ratio"))
  expect_identical(f$sources, c("froese_pauly_2026", "brosse_2021"))
  expect_identical(f$sd, c(0, 0))
  expect_identical(f$lower, f$value)
  expect_identical(unique(f$uncertainty), "none")
  # Pelophylax perezi: Trochet et al. (2014), Excel row 56 (adult
  # snout-to-vent length 55.961 mm) and row 52, Pelophylax grafi (92.5 mm), a
  # synonym of P. perezi in the COL XR: two records of the species, averaged.
  a <- rows_of(tr, "t17", "snout_vent_length_mm")
  expect_equal(a$value, exp(mean(log(c(55.961, 92.5)))), tolerance = 1e-8)
  expect_identical(a$n_records, 2L)
  expect_identical(a$sd, 0)
  # AmphiBIO, line 4987: maximum body size 86 mm; terrestrial and aquatic.
  b <- rows_of(tr, "t17", "body_size_max_mm")
  expect_equal(b$value, 86)
  expect_identical(b$sources, "oliveira_2017")
  st <- rows_of(tr, "t17", "foraging_stratum")
  expect_identical(st$modality, c("fossorial", "terrestrial", "aquatic", "arboreal"))
  expect_equal(st$value, c(0, 0.5, 0.5, 0))
})

test_that("the SD grows with the levels taken from relatives", {
  ref <- get_reference()
  own <- node_of(ref, "max_body_length_cm", "species", "Squalius pyrenaicus")
  lin <- strsplit(own$path, "|", fixed = TRUE)[[1]]
  tx <- data.frame(taxon_id = c("own", "species", "genus", "family"), broad_group = "fish",
                   kingdom = lin[1], phylum = lin[2], class = lin[3], order = lin[4],
                   family = c(lin[5], lin[5], lin[5], "Nonexistidae"),
                   genus = c("Squalius", "Squalius", "Nonexistus", NA),
                   species = c("Squalius pyrenaicus", "Squalius nonexistens", "Nonexistus nonexistens", NA))
  d <- as.data.frame(tr_all(tx, traits = "max_body_length_cm"))
  expect_identical(d$match_level, c("species", "genus", "family", "order"))
  v <- function(l) comp_var(ref, "max_body_length_cm", l)
  ge <- node_of(ref, "max_body_length_cm", "genus", "Squalius")
  fa <- node_of(ref, "max_body_length_cm", "family", lin[5])
  ord <- node_of(ref, "max_body_length_cm", "order", lin[4])
  # tau^2 = V_j + the variances of the random levels below the node (the
  # maximum lengths of FishBase, one per species, are taken as known: no
  # variation between records).
  expect_equal(d$sd^2, c(0, ge$pev + v("species"), fa$pev + v("genus") + v("species"),
                         ord$pev + v("family") + v("genus") + v("species")), tolerance = 1e-8)
  expect_equal(d$value, c(26, ge$value, fa$value, ord$value))
  expect_true(all(diff(d$sd) > 0))
  expect_identical(d$uncertainty, c("none", rep("parameter;between_taxa", 3)))
  expect_true(all(d$lower <= d$value & d$value <= d$upper))
})

test_that("a species without data takes the estimate of its family, with its SD", {
  ref <- get_reference()
  tr <- tr_all(example_taxa, traits = "max_body_size")
  d <- rows_of(tr, "t12", "max_body_size")
  # Centroptilum luteolum: no genus in traits.xlsx, whose traits are coded by
  # genus; Baetidae has Baetis (0, 0.75, 0.25, 0), Callibaetis, Cloeon and
  # Procloeon (0, 1, 0, 0 each), Excel rows 31, 50, 67 and 214.
  expect_identical(d$modality, c("tiny", "small", "medium", "large"))
  expect_identical(unique(d$match_level), "family")
  expect_identical(unique(d$match_name), "Baetidae")
  expect_identical(unique(d$n_records), 4L)
  expect_identical(unique(d$unit), "affinity")
  expect_identical(ref$traits$lowest_level[ref$traits$trait == "max_body_size"], "genus")
  fam <- node_of(ref, "max_body_size", "family", "Baetidae")
  nv <- ref$node_values[ref$node_values$node_id == fam$node_id, ]
  est <- nv$value[match(d$modality, nv$modality)]
  pev <- nv$pev[match(d$modality, nv$modality)]
  est[is.na(est)] <- 0
  pev[is.na(pev)] <- 0
  expect_equal(d$value, est / sum(est))
  # The genus of the species is a new genus of the family; the species adds
  # nothing (the data are coded by genus). The variance of the genera scales
  # with the variance function of the family for each modality, p (1 - p) at
  # its estimate (version 0.6.0), over its mean over the families.
  g <- vapply(d$modality, function(m) comp_var(ref, "max_body_size", "genus", m), numeric(1), USE.NAMES = FALSE)
  vm <- vapply(d$modality, function(m) comp_vmean(ref, "max_body_size", "genus", m), numeric(1), USE.NAMES = FALSE)
  vf <- nv$vfun[match(d$modality, nv$modality)]
  vf[is.na(vf)] <- 0
  expect_equal(vf[est > 0], pmax(est * (1 - est), 1e-6)[est > 0], tolerance = 1e-5)
  expect_equal(d$sd, sqrt(pev + g * vf / vm), tolerance = 1e-8)
  # Between the means of its genera: mostly small.
  expect_true(d$value[2] > 0.75 && d$value[2] < 1)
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

test_that("relatives across a level without variance give no value, not zero", {
  tr <- tr_all(example_taxa)
  ref <- get_reference()
  # Daphnia magna: the traits of rotifers are defined for the zooplankton, but
  # their data hold a single phylum, Rotifera.
  d <- rows_of(tr, "t06", ref$traits$trait[ref$traits$source_id == "obertegger_wallace_2023"])
  expect_identical(unique(d$status), "not_estimable")
  expect_true(all(is.na(d$value)) && all(is.na(d$sd)) && all(is.na(d$modality)))
  expect_match(d$reason, "its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla")
  # A fish of a class without data (hagfishes are marine, out of the scope of
  # FishBase in btrets): the few classes have fixed intercepts.
  tx <- data.frame(taxon_id = "hagfish", broad_group = "fish", kingdom = "Animalia", phylum = "Chordata",
                   class = "Myxini", order = "Myxiniformes", family = "Myxinidae",
                   genus = "Myxine", species = "Myxine glutinosa")
  expect_warning(f <- get_traits(tx, traits = "max_body_length_cm"), class = "btrets_warning_not_estimable")
  expect_identical(f$status, "not_estimable")
  expect_match(f$reason, "its class is not in the data of the trait")
})

test_that("traits not defined for a broad group are not applicable", {
  tr <- tr_all(example_taxa)
  f <- as.data.frame(tr)[as.data.frame(tr)$taxon_id == "t18", ]
  expect_identical(nrow(f), 1L)
  expect_true(is.na(f$trait))
  expect_identical(f$status, "not_applicable")
  expect_match(f$reason, "no traits for the broad group 'bacterioplankton'")
  tr2 <- tr_all(example_taxa[c(1, 6), ], traits = c("colonial", "voltinism"))
  d <- as.data.frame(tr2)
  expect_identical(d$status[d$taxon_id == "t01" & d$trait == "voltinism"], "not_applicable")
  expect_identical(d$status[d$taxon_id == "t06" & d$trait == "colonial"], "not_applicable")
})

test_that("profiles of categorical and fuzzy traits sum to 1, and intervals hold their values", {
  d <- as.data.frame(tr_all(example_taxa))
  d <- d[d$status == "estimated", ]
  p <- d[d$trait_type %in% c("categorical", "fuzzy"), ]
  s <- tapply(p$value, paste(p$taxon_id, p$trait), sum)
  expect_true(all(abs(s - 1) < 1e-12))
  b <- d$trait_type != "continuous"
  expect_true(all(d$value[b] >= 0 & d$value[b] <= 1 & d$lower[b] >= 0 & d$upper[b] <= 1))
  expect_true(all(d$lower <= d$value + 1e-12 & d$value <= d$upper + 1e-12))
  expect_true(all(d$sd >= 0))
  lin <- d$trait_type == "continuous" & d$sd_scale == "linear"
  expect_true(all(d$lower[lin] >= 0))
  # A narrower level gives a narrower interval.
  n <- as.data.frame(tr_all(example_taxa, level = 0.5))
  n <- n[n$status == "estimated", ]
  expect_true(all(n$upper - n$lower <= d$upper - d$lower + 1e-12))
  expect_identical(unique(n$level), 0.5)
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
  expect_error(get_traits(e, level = 95), "between 0 and 1", class = "btrets_error_input")
  expect_error(get_traits(e, level = c(0.9, 0.95)), class = "btrets_error_input")
  expect_error(get_traits(e, reference = list()), class = "btrets_error_input")
  expect_error(get_traits("Daphnia"), class = "btrets_error_input")
})

test_that("the print method summarises the result", {
  expect_snapshot(print(tr_all(example_taxa)))
})

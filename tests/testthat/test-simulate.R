# simulate() ------------------------------------------------------------------------

tr_sim <- function(...) suppressWarnings(get_traits(...))

test_that("simulate() gives one row of draws per row of get_traits()", {
  tr <- tr_sim(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode", "voltinism"))
  sim <- simulate(tr, nsim = 20, seed = 1)
  expect_s3_class(sim, "btrets_simulation")
  d <- as.data.frame(tr)
  expect_identical(nrow(sim$rows), nrow(d))
  expect_identical(dim(sim$values), c(nrow(d), 20L))
  expect_identical(sim$rows$taxon_id, d$taxon_id)
  expect_identical(sim$rows$modality, d$modality)
  expect_identical(sim$rows$value, d$value)
  est <- d$status == "estimated"
  expect_true(all(is.na(sim$values[!est, ])))
  expect_false(anyNA(sim$values[est, ]))
  expect_identical(sim$settings$nsim, 20L)
  expect_identical(sim$settings$seed, 1)
  expect_identical(sim$settings$data_version, attr(tr, "settings")$data_version)
  # Bounded traits stay between 0 and 1, and the profiles sum to 1 in every
  # draw.
  b <- est & d$trait_type != "continuous"
  expect_true(all(sim$values[b, ] >= 0 & sim$values[b, ] <= 1))
  prof <- est & d$trait_type %in% c("categorical", "fuzzy")
  sums <- rowsum(sim$values[prof, ], paste(d$taxon_id, d$trait)[prof])
  expect_equal(unname(sums), matrix(1, nrow(sums), 20), tolerance = 1e-12)
  expect_output(print(sim), "20 joint draws")
})

test_that("the seed makes the draws reproducible and restores the random state", {
  tr <- tr_sim(example_taxa, traits = c("cell_biovolume_um3", "trophic_mode"))
  a <- simulate(tr, nsim = 5, seed = 42)
  b <- simulate(tr, nsim = 5, seed = 42)
  expect_identical(a$values, b$values)
  set.seed(7)
  x <- stats::runif(1)
  set.seed(7)
  simulate(tr, nsim = 5, seed = 3)
  expect_identical(stats::runif(1), x)
  # Without a seed, the draws use the random state of the session.
  set.seed(11)
  c1 <- simulate(tr, nsim = 5)
  set.seed(11)
  c2 <- simulate(tr, nsim = 5)
  expect_identical(c1$values, c2$values)
  expect_null(c1$settings$seed)
})

test_that("the draws have the mean and the SD of get_traits()", {
  tr <- tr_sim(example_taxa, traits = c("cell_biovolume_um3", "cell_length_um", "colonial", "trophic_mode",
                                        "voltinism", "max_body_length_cm"))
  sim <- simulate(tr, nsim = 4000, seed = 5)
  r <- sim$rows
  est <- r$status == "estimated" & r$sd > 0
  # Continuous traits: normal on the scale of the model.
  lg <- est & r$sd_scale == "log10"
  y <- log10(sim$values[lg, , drop = FALSE])
  expect_equal(rowMeans(y), log10(r$value[lg]), tolerance = 0.03)
  expect_equal(apply(y, 1, stats::sd), r$sd[lg], tolerance = 0.05)
  # Bounded traits: the mean of get_traits(), and the SD where a variable
  # between 0 and 1 with that mean can have it (summed over a profile).
  bd <- est & r$trait_type != "continuous"
  expect_equal(rowMeans(sim$values[bd, ]), r$value[bd], tolerance = 0.02)
  inner <- bd & r$sd^2 < 0.5 * r$value * (1 - r$value)
  key <- paste(r$taxon_id, r$trait)
  tv_draw <- tapply(apply(sim$values[inner, ], 1, stats::var), key[inner], sum)
  tv_model <- tapply(r$sd[inner]^2, key[inner], sum)
  expect_equal(unname(tv_draw), unname(tv_model[names(tv_draw)]), tolerance = 0.1)
  # A value taken as known (records of sources with one record per taxon)
  # does not vary.
  known <- r$status == "estimated" & r$sd == 0 & r$trait_type == "continuous"
  expect_true(any(known))
  expect_true(all(apply(sim$values[known, , drop = FALSE], 1, stats::sd) == 0))
})

test_that("taxa share the draws of their common nodes and of the levels without data", {
  tx <- data.frame(taxon_id = c("a", "b", "c", "d"), broad_group = "fish", kingdom = "Animalia",
                   phylum = "Chordata", class = "Teleostei", order = "Cypriniformes", family = "Leuciscidae",
                   genus = c("Fakegenus", "Fakegenus", "Othergenus", "Squalius"),
                   species = c("Fakegenus alpha", "Fakegenus beta", "Othergenus gamma", "Squalius fakeus"))
  tr <- tr_sim(tx, traits = "max_body_length_cm")
  d <- as.data.frame(tr)
  # Leuciscidae and its genera without data: the first three from the order.
  expect_identical(d$match_level, c("order", "order", "order", "genus"))
  ref <- get_reference()
  cp <- ref$components[ref$components$trait == "max_body_length_cm", ]
  s2 <- stats::setNames(cp$variance, cp$level)
  pev <- ref$nodes$pev[ref$nodes$trait == "max_body_length_cm" & ref$nodes$level == "order" &
                         ref$nodes$name == "Cypriniformes"]
  sim <- simulate(tr, nsim = 4000, seed = 9)
  y <- log10(sim$values)
  r <- stats::cor(t(y))
  tau2 <- d$sd[1]^2
  # a and b share the order, the family and the genus; a and c the order and
  # the family.
  expect_equal(r[1, 2], (pev + s2[["family"]] + s2[["genus"]]) / tau2, tolerance = 0.05)
  expect_equal(r[1, 3], (pev + s2[["family"]]) / tau2, tolerance = 0.05)
  expect_equal(r[1, 2], r[2, 1])
  # d comes from Squalius, below the order: correlated with the others only
  # through the estimates of their common ancestors, weakly.
  expect_true(abs(r[1, 4]) < 0.1)
  # Two rows of the same taxon in two calls are drawn alike with one seed.
  sim2 <- simulate(tr, nsim = 4000, seed = 9)
  expect_identical(sim$values, sim2$values)
})

test_that("as.data.frame() gives the long table of the draws", {
  tr <- tr_sim(example_taxa, traits = c("cell_biovolume_um3", "trophic_mode"))
  sim <- simulate(tr, nsim = 3, seed = 1)
  long <- as.data.frame(sim)
  n <- nrow(sim$rows)
  expect_identical(nrow(long), 3L * n)
  expect_identical(long$draw, rep(1:3, each = n))
  expect_identical(long$value, as.vector(sim$values))
  expect_false(any(c("sd", "sd_scale", "reason") %in% names(long)))
  expect_identical(names(long)[1:2], c("draw", "taxon_id"))
  expect_identical(match("value", names(long)), match("modality", names(long)) + 1L)
  two <- as.data.frame(sim, draws = c(3, 1))
  expect_identical(two$draw, rep(c(3L, 1L), each = n))
  expect_identical(two$value, as.vector(sim$values[, c(3, 1)]))
  expect_error(as.data.frame(sim, draws = 4), class = "btrets_error_input")
  expect_error(as.data.frame(sim, draws = 1.5), class = "btrets_error_input")
})

test_that("pivot_traits() gives one row per draw and taxon", {
  tr <- tr_sim(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode"))
  sim <- simulate(tr, nsim = 3, seed = 1)
  w <- pivot_traits(sim)
  w1 <- pivot_traits(tr)
  n_taxa <- nrow(example_taxa)
  expect_identical(nrow(w), 3L * n_taxa)
  expect_identical(names(w), c("draw", names(w1)))
  expect_identical(w$draw, rep(1:3, each = n_taxa))
  expect_identical(w$taxon_id, rep(example_taxa$taxon_id, 3))
  i <- which(sim$rows$taxon_id == "t02" & sim$rows$trait == "cell_biovolume_um3")
  expect_identical(w$cell_biovolume_um3[w$taxon_id == "t02"], sim$values[i, ])
  # Missing where get_traits() has no value.
  expect_identical(unname(is.na(w[w$draw == 2, -1])), unname(is.na(w1)))
  w2 <- pivot_traits(sim, draws = 2)
  expect_identical(w2[-1], w[w$draw == 2, -1], ignore_attr = TRUE)
  expect_error(pivot_traits(sim, what = "sd"), class = "btrets_error_input")
  expect_error(pivot_traits(tr, draws = 1), class = "btrets_error_input")
})

test_that("simulate() checks its arguments", {
  tr <- tr_sim(example_taxa, traits = "cell_biovolume_um3")
  expect_error(simulate(tr, nsim = 0), class = "btrets_error_input")
  expect_error(simulate(tr, nsim = 2.5), class = "btrets_error_input")
  expect_error(simulate(tr, nsim = 2, seed = "a"), class = "btrets_error_input")
  expect_error(simulate(tr, nsim = 2, foo = 1), class = "btrets_error_input")
  # Selecting columns drops the attributes that simulate() needs.
  expect_error(simulate(tr[, names(tr)], nsim = 2), class = "btrets_error_input")
  ref <- get_reference()
  ref$info$data_version <- "0.0.0"
  expect_error(simulate(tr, nsim = 2, reference = ref), class = "btrets_error_input")
  expect_error(simulate(tr, nsim = 2, reference = list()), class = "btrets_error_input")
})

test_that("zero rows and rows without values give empty draws", {
  tr0 <- get_traits(example_taxa[0, ])
  s0 <- simulate(tr0, nsim = 3, seed = 1)
  expect_identical(dim(s0$values), c(0L, 3L))
  expect_identical(nrow(as.data.frame(s0)), 0L)
  expect_identical(nrow(pivot_traits(s0)), 0L)
  tr <- tr_sim(example_taxa[example_taxa$taxon_id == "t18", ])
  s <- simulate(tr, nsim = 3, seed = 1)
  expect_true(all(is.na(s$values)))
})

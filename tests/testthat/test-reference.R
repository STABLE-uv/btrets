# get_reference() and list_traits() --------------------------------------------------

ref <- get_reference()

test_that("the reference has its tables and unique nodes", {
  expect_s3_class(ref, "btrets_reference")
  expect_true(all(c("traits", "modalities", "nodes", "node_values", "records", "record_taxa",
                    "sources", "info") %in% names(ref)))
  expect_false(anyDuplicated(ref$nodes$node_id) > 0)
  expect_false(anyDuplicated(paste(ref$nodes$trait, ref$nodes$level, ref$nodes$name, ref$nodes$kingdom)) > 0)
  expect_true(all(ref$nodes$trait %in% ref$traits$trait))
  expect_true(all(ref$node_values$node_id %in% ref$nodes$node_id))
  ok <- paste(ref$modalities$trait, ref$modalities$modality)
  expect_true(all(paste(sub("\\|.*$", "", ref$node_values$node_id), ref$node_values$modality) %in% ok))
  expect_true(all(ref$record_taxa$source_id %in% ref$sources$source_id))
})

test_that("node values are in range and profiles sum to 1", {
  ty <- ref$traits$trait_type[match(ref$nodes$trait, ref$traits$trait)]
  expect_true(all(ref$nodes$value[ty == "continuous"] > 0))
  b <- ref$nodes$value[ty == "binary"]
  expect_true(all(b >= 0 & b <= 1))
  expect_true(all(is.na(ref$nodes$value[ty %in% c("categorical", "fuzzy")])))
  s <- tapply(ref$node_values$value, ref$node_values$node_id, sum)
  expect_true(all(abs(s - 1) < 1e-9))
  expect_true(all(ref$nodes$n_values >= 1L))
})

test_that("a node of a higher rank is the mean of its children, each with the same weight", {
  n <- ref$nodes
  # Every family node of a continuous trait: geometric mean of its genera.
  fam <- n[n$trait == "cell_biovolume_um3" & n$level == "family", ]
  gen <- n[n$trait == "cell_biovolume_um3" & n$level == "genus", ]
  parent <- sub("\\|[^|]*$", "", gen$path)
  for (k in seq_len(min(nrow(fam), 25L))) {
    ch <- gen[parent == fam$path[k], ]
    if (nrow(ch) == 0L) next
    expect_equal(fam$value[k], exp(mean(log(ch$value))), tolerance = 1e-12)
    expect_identical(fam$n_values[k], nrow(ch))
  }
  # A family profile of a fuzzy trait: mean of its genus profiles.
  f <- n[n$trait == "voltinism" & n$level == "family" & n$name == "Baetidae", ]
  g <- n[n$trait == "voltinism" & n$level == "genus" & sub("\\|[^|]*$", "", n$path) == f$path, ]
  nv <- ref$node_values
  prof <- function(id) {
    v <- setNames(numeric(3), c("semivoltine", "univoltine", "multivoltine"))
    x <- nv[nv$node_id == id, ]
    v[x$modality] <- x$value
    v
  }
  expect_equal(prof(f$node_id), rowMeans(sapply(g$node_id, prof)))
})

test_that("the print method of the reference", {
  expect_snapshot(print(ref))
})

test_that("list_traits() describes the traits, by broad group", {
  all <- list_traits()
  expect_identical(all$trait, ref$traits$trait)
  ph <- list_traits("phytoplankton")
  expect_identical(nrow(ph), 19L)
  expect_identical(unique(ph$source_id), "rimet_druart_2018")
  mi <- list_traits("macroinvertebrate")
  expect_identical(mi$modalities[mi$trait == "voltinism"], "semivoltine;univoltine;multivoltine")
  expect_identical(nrow(list_traits("fish")), 0L)
  expect_identical(names(list_traits("fish")), names(all))
  expect_error(list_traits("algae"), class = "btrets_error_input")
})

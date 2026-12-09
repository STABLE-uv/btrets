# standardize_taxa(), with recorded answers of the COL XR ----------------------------

skip_if_not_installed("jsonlite")
skip_if_not_installed("curl")
skip_if_not_installed("withr")

test_that("each kind of name gets its COL XR taxon (recorded answers)", {
  fx <- local_colxr_answers()
  expect_warning(s <- standardize_taxa(fx$names, quiet = TRUE), "1 of 9 names were not found",
                 class = "btrets_warning_not_estimable")
  row <- function(name) s[s$scientific_name == name, ]
  expect_identical(nrow(s), nrow(fx$names))
  expect_identical(s$taxon_id, fx$names$taxon_id)
  # The phylum given tells the oligochaete genus from the crustacean class.
  b <- row("Branchiura")
  expect_identical(unlist(b[c("phylum", "family", "genus", "col_rank")], use.names = FALSE),
                   c("Annelida", "Naididae", "Branchiura", "genus"))
  expect_match(b$note, "other taxa with this name in the COL XR: Branchiura \\(class")
  # A nominotypical subgenus without genus in the COL XR gets the genus.
  a <- row("Attheyella")
  expect_identical(c(a$genus, a$col_rank), c("Attheyella", "subgenus"))
  # A ciliate is accepted in the zooplankton.
  p <- row("Paramecium caudatum")
  expect_identical(c(p$kingdom, p$phylum, p$species), c("Chromista", "Ciliophora", "Paramecium caudatum"))
  # "sp." goes to the genus; a family name stays a family.
  expect_identical(c(row("Chironomus sp.")$col_rank, row("Chironomus sp.")$genus), c("genus", "Chironomus"))
  expect_true(is.na(row("Chironomus sp.")$species))
  expect_identical(row("Chironomidae")$col_rank, "family")
  expect_true(is.na(row("Chironomidae")$genus))
  # A name not found keeps the classification given and says so.
  n <- row("Notaname inexistens")
  expect_identical(n$match_type, "none")
  expect_match(n$note, "not found in the COL XR")
  expect_identical(unique(stats::na.omit(s$col_release)), "COL26.10 XR")
})

test_that("standardize_taxa() keeps zero rows and checks its input", {
  z <- standardize_taxa(data.frame(taxon_id = character(), broad_group = character(),
                                   scientific_name = character()))
  expect_identical(nrow(z), 0L)
  expect_true(all(c("kingdom", "species", "col_id", "match_type", "note") %in% names(z)))
  expect_error(standardize_taxa(data.frame(taxon_id = "a", broad_group = "plankton",
                                           scientific_name = "Daphnia magna")),
               class = "btrets_error_input")
  expect_error(standardize_taxa(data.frame(taxon_id = c("a", "a"), broad_group = "zooplankton",
                                           scientific_name = c("Daphnia magna", "Daphnia pulex"))),
               class = "btrets_error_input")
})

test_that("epithets that differ in their ending are the same name", {
  # Grammatical gender, as in bmassa.
  expect_true(same_taxon_name("Chironomus plumosa", "Chironomus plumosus"))
  # Genitive -i and -ii (btrets).
  expect_true(same_taxon_name("Cosmarium blytti", "Cosmarium blyttii"))
  expect_true(same_taxon_name("Acanthoceras zachariasii", "Acanthoceras zachariasi"))
  expect_false(same_taxon_name("Daphnia magna", "Daphnia pulex"))
  expect_false(same_taxon_name("Daphnia magna", "Moina magna"))
})

test_that("names are parsed before the query", {
  p <- parse_taxon_names(c("Daphnia magna", "Chironomus sp.", "Gammarus pulex larvae",
                           "Fragilaria ulna var. acus", "Chironomidae", "Cyclotella cf. rossii"))
  expect_identical(p$rank, c("SPECIES", "GENUS", "SPECIES", "SPECIES", "FAMILY", "GENUS"))
  expect_identical(p$target, c("Daphnia magna", "Chironomus", "Gammarus pulex", "Fragilaria ulna",
                               "Chironomidae", "Cyclotella"))
})

test_that("a missing curl or jsonlite stops with an informative error", {
  local_mocked_bindings(is_installed = function(pkg) FALSE)
  expect_error(standardize_taxa(data.frame(taxon_id = "a", broad_group = "zooplankton",
                                           scientific_name = "Daphnia magna")),
               class = "btrets_error_missing_package")
})

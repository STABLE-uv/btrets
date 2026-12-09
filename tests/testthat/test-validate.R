# Tests for the input validators (template from the desarrollo-paquetes-r skill).
# Delete the blocks of validators the package does not use.

test_that("check_data_frame() accepts data frames and rejects other objects", {
  df <- data.frame(a = 1:2)
  expect_identical(check_data_frame(df), df)
  expect_error(check_data_frame(list(a = 1)), class = "btrets_error_input")
  expect_error(check_data_frame(df[0, , drop = FALSE], allow_empty = FALSE), "has no rows")
  err <- expect_error(check_data_frame(1:3, arg = "data"), class = "btrets_error_input")
  expect_match(conditionMessage(err), "`data` must be a data frame", fixed = TRUE)
})

test_that("check_data_frame() rejects grouped data frames instead of ignoring groups", {
  grouped <- structure(
    data.frame(site = c("a", "b"), n = 1:2),
    class = c("grouped_df", "tbl_df", "tbl", "data.frame")
  )
  expect_error(check_data_frame(grouped), "grouped data frame", class = "btrets_error_input")
})

test_that("as_plain_data_frame() keeps names and resets row names", {
  df <- data.frame(`a b` = 1:3, check.names = FALSE)[c(3, 1), , drop = FALSE]
  out <- as_plain_data_frame(df)
  expect_identical(names(out), "a b")
  expect_identical(rownames(out), c("1", "2"))
})

test_that("check_columns() lists missing and available columns and the argument to use", {
  df <- data.frame(site = "a", count = 1)
  expect_identical(check_columns(df, c("site", "count")), df)
  err <- expect_error(
    check_columns(df, c(taxon_col = "taxon", value_col = "count")),
    class = "btrets_error_input"
  )
  expect_match(conditionMessage(err), "Column 'taxon' not found in `data`", fixed = TRUE)
  expect_match(conditionMessage(err), "Available columns: site, count", fixed = TRUE)
  expect_match(conditionMessage(err), "`taxon_col`", fixed = TRUE)
  expect_identical(err$missing_columns, "taxon")
})

test_that("check_unique_key() reports every row of a duplicated key", {
  df <- data.frame(site = c("a", "a", "b"), taxon = c("x", "x", "x"))
  err <- expect_error(check_unique_key(df, c("site", "taxon")), class = "btrets_error_input")
  expect_identical(err$rows, c(1L, 2L))
  expect_identical(check_unique_key(df[2:3, ], c("site", "taxon")), df[2:3, ])
})

test_that("check_choice() matches exactly and rejects abbreviations and vectors", {
  method <- "linear"
  expect_identical(check_choice(method, c("linear", "log")), "linear")
  method <- "lin"
  err <- expect_error(check_choice(method, c("linear", "log")), class = "btrets_error_input")
  expect_match(conditionMessage(err), "`method` must be one of 'linear', 'log', not 'lin'", fixed = TRUE)
  expect_error(check_choice(c("linear", "log"), c("linear", "log"), arg = "method"))
  expect_error(check_choice(NA_character_, "a", arg = "method"))
})

test_that("check_flag() accepts only TRUE or FALSE", {
  expect_error(check_flag(NA, arg = "quiet"), "TRUE or FALSE")
  expect_error(check_flag(c(TRUE, FALSE), arg = "quiet"))
  expect_identical(check_flag(TRUE), TRUE)
})


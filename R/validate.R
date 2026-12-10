# Input validators (internal) -------------------------------------------------
#
# From the template of the desarrollo-paquetes-r skill. Call them at the start
# of exported functions; internal helpers assume validated input. Before
# delivery, delete the validators no function uses, together with their tests.
# Needs conditions.R (abort_input(), format_items(), format_rows(), ...).
#
# Every validator returns its input invisibly, so it can be used as a
# statement, and accepts `call` so the error shows the user's call.

# `x` must be a data frame (tibbles are data frames). Grouped data frames are
# rejected because their groups would be silently ignored.
check_data_frame <- function(x, arg = arg_name(substitute(x)), allow_empty = TRUE,
                             call = sys.call(-1)) {
  force(arg)
  if (!is.data.frame(x)) {
    abort_input(
      sprintf("`%s` must be a data frame, not %s.", arg, describe_value(x)),
      call = call
    )
  }
  if (inherits(x, "grouped_df")) {
    abort_input(
      sprintf(
        paste(
          "`%s` is a grouped data frame. Its groups would be ignored here;",
          "ungroup it first (dplyr::ungroup()) and, if the function has a `by`",
          "argument, give the grouping columns there."
        ),
        arg
      ),
      call = call
    )
  }
  if (!allow_empty && nrow(x) == 0L) {
    abort_input(sprintf("`%s` has no rows.", arg), call = call)
  }
  invisible(x)
}

# Tibbles and data.tables become plain data frames with unchanged column names
# and default row names.
as_plain_data_frame <- function(x) {
  x <- as.data.frame(x)
  rownames(x) <- NULL
  x
}

# Required columns. Name the elements of `columns` after the arguments that
# supply them, e.g. c(taxon_col = "taxon", value_col = "count"), so the
# message can say which argument to change.
check_columns <- function(data, columns, arg = "data", call = sys.call(-1)) {
  missing <- columns[!columns %in% names(data)]
  if (length(missing) == 0L) {
    return(invisible(data))
  }
  hint <- ""
  arg_names <- names(missing)
  if (!is.null(arg_names) && any(nzchar(arg_names))) {
    arg_names <- arg_names[nzchar(arg_names)]
    hint <- sprintf(
      " Use %s to give the name of the column to use.",
      format_items(paste0("`", arg_names, "`"), max = Inf)
    )
  }
  abort_input(
    sprintf(
      "%s %s not found in `%s`. Available columns: %s.%s",
      if (length(missing) == 1L) "Column" else "Columns",
      format_items(quote_items(missing), max = Inf),
      arg,
      if (ncol(data) == 0L) "none" else format_items(names(data), max = 20L),
      hint
    ),
    missing_columns = unname(missing),
    call = call
  )
}

# One row per combination of the key columns.
check_unique_key <- function(data, key, arg = "data", call = sys.call(-1)) {
  dup <- duplicated(data[key]) | duplicated(data[key], fromLast = TRUE)
  if (!any(dup)) {
    return(invisible(data))
  }
  rows <- which(dup)
  abort_input(
    sprintf(
      paste(
        "`%s` must have one row per combination of %s, but %d rows share a",
        "combination (%s). Aggregate or remove the duplicates first."
      ),
      arg, format_items(quote_items(key), max = Inf), length(rows), format_rows(rows)
    ),
    rows = rows,
    call = call
  )
}

# One option from a closed list, matched exactly (no abbreviations, no
# implicit default taken from the first element).
check_choice <- function(x, choices, arg = arg_name(substitute(x)),
                         call = sys.call(-1)) {
  force(arg)
  if (!is.character(x) || length(x) != 1L || is.na(x) || !x %in% choices) {
    abort_input(
      sprintf(
        "`%s` must be one of %s, not %s.",
        arg, format_items(quote_items(choices), max = Inf), describe_value(x)
      ),
      call = call
    )
  }
  invisible(x)
}

# A probability strictly between 0 and 1 (level of an interval).
check_level <- function(x, arg = arg_name(substitute(x)), call = sys.call(-1)) {
  force(arg)
  if (!is.numeric(x) || length(x) != 1L || is.na(x) || x <= 0 || x >= 1) {
    abort_input(sprintf("`%s` must be a single number between 0 and 1, not %s.", arg,
                        describe_value(x)), call = call)
  }
  invisible(x)
}

# TRUE or FALSE.
check_flag <- function(x, arg = arg_name(substitute(x)), call = sys.call(-1)) {
  force(arg)
  if (!is.logical(x) || length(x) != 1L || is.na(x)) {
    abort_input(
      sprintf("`%s` must be TRUE or FALSE, not %s.", arg, describe_value(x)),
      call = call
    )
  }
  invisible(x)
}

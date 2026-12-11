# Joint draws of traits -------------------------------------------------------------

#' Joint draws of the traits of the taxa
#'
#' `simulate()` draws the traits of every row of the result of [get_traits()],
#' with the errors that the models share between taxa: taxa estimated from the
#' same node take the same draw of it, the nodes of a branch of the taxonomy
#' are drawn together from the root down, and taxa of a genus or species
#' without data share its deviation. The draws are meant for analyses that use
#' the traits of several taxa at once, such as the functional diversity of a
#' community: compute the quantity of interest in each draw and summarise it
#' over the draws, so that the correlations between taxa are kept (see
#' `vignette("azoxystrobin", package = "btrets")`).
#'
#' @param object The result of [get_traits()].
#' @param nsim Number of draws (default 100).
#' @param seed `NULL` (default: the current random state is used) or a number:
#'   the draws are then made with that seed and the random state of the
#'   session is restored afterwards.
#' @param ... Not used; an error if anything is given.
#' @param reference The reference tables used by [get_traits()] (default:
#'   those of the package, [get_reference()]).
#' @param x A `btrets_simulation` object, from `simulate()`.
#' @param row.names,optional Not used (for compatibility with
#'   [as.data.frame()]).
#' @param draws `NULL` (default: all) or the numbers of the draws to return.
#'
#' @return `simulate()` returns an object of class `btrets_simulation`, a list
#'   with:
#'   * `rows`: a data frame with one row per row of `object`, in the same
#'     order, with its columns `taxon_id`, `broad_group`, `scientific_name`
#'     (if given), `trait`, `trait_type`, `modality`, `value`, `unit`, `sd`,
#'     `sd_scale`, `match_level`, `match_name`, `status` and `reason`.
#'   * `values`: a numeric matrix with one row per row of `rows` and one
#'     column per draw, in `unit` (probabilities for binary traits,
#'     proportions for the categories and modalities); `NA` for the rows
#'     without an estimate.
#'   * `settings`: `nsim`, `seed` and the settings of `object` (`max_level`,
#'     `level`, `data_version` and `col_release`).
#'
#'   `as.data.frame()` returns the long table: one row per row and draw (draw
#'   after draw, the rows in their order) with `draw`, the columns of `rows`
#'   except `sd`, `sd_scale` and `reason`, and `value`, the draw. Zero rows
#'   give zero rows. [pivot_traits()] gives one row per draw and taxon, with
#'   one column per trait or modality.
#'
#' @details
#' **The draws of a value.** The draws of each row have the mean and the SD of
#' the prediction of [get_traits()] (`value` and `sd`), on the scale of its
#' model:
#' * Continuous traits: normal; on the log10 scale (`sd_scale`), the draws are
#'   lognormal, with median `value`. On the linear scale, draws below 0 are
#'   set to 0, the lower limit of the intervals of [get_traits()].
#' * Binary traits: beta, between 0 and 1.
#' * Categorical and fuzzy-coded traits: Dirichlet, so that the categories or
#'   modalities of a taxon sum to 1 in every draw. A Dirichlet distribution has
#'   one parameter of spread: the draws have the variance of the profile (the
#'   sum of the variances of its categories), and each category its mean and,
#'   roughly, its SD.
#'
#' Where the SD of a probability or a proportion is larger than a variable
#' between 0 and 1 with that mean can have, the draws take the largest spread
#' possible: values near 0 and 1 (each category in turn near 1, for a
#' profile).
#'
#' **The errors shared.** In the model of a trait, the value of a taxon is the
#' estimate of its node, plus the deviations of the levels below the node
#' (its genus and species, when they have no data) and, when the records of a
#' taxon vary, that of a new record (see [get_traits()]). The draws keep that
#' structure:
#' * The estimates of the nodes are drawn from the root down, each given that
#'   of its parent, with the means, variances and covariances of the model
#'   (the conditional distribution of the random effects given the data,
#'   Henderson 1975): the nodes of a branch move together, as much as the data
#'   leave them uncertain. Taxa matched to the same node take the same draw
#'   of it. The nodes with records of their own at the lowest level of the
#'   model (`lowest_level` in [list_traits()]), and those at the level with
#'   fixed intercepts, are drawn apart from their ancestors.
#' * The deviation of a level without data is drawn once per taxon of that
#'   level: two species of a genus without data, matched to their family,
#'   share the deviation of the genus and have one each of their own. A level
#'   with a missing name in the classification of a taxon is drawn for that
#'   taxon alone.
#' * The deviation of a new record is drawn once per taxon (`taxon_id`).
#'
#' For binary, categorical and fuzzy-coded traits each step is a beta or
#' Dirichlet draw around the mean that the step above gives it, with the
#' concentration that gives it the variance of the model: the draws of a
#' taxon have the variance of [get_traits()] and covary with its relatives as
#' in the model, within the limits above.
#'
#' **Use.** Compute the quantity of interest (an index of functional
#' diversity, a community-weighted mean) in each draw; the mean and the SD of
#' its draws are its estimate and standard error from the uncertainty of the
#' traits, and its quantiles a prediction interval. With a statistical test in
#' each draw, pool the draws with Rubin's rules (Rubin 1987), as in
#' `vignette("azoxystrobin", package = "btrets")`. A hundred draws suffice
#' for means, SDs and pooled tests; quantiles near the tails need more.
#'
#' **Size.** The long table has `nsim` times as many rows as `object`: use
#' `draws` to take a subset, or work with `values` directly.
#'
#' @section Reproducibility:
#' With the same `seed`, the draws are the same on the same platform; the same
#' taxa and traits in a different order, or other rows, give different draws.
#'
#' @references
#' Henderson CR (1975). Best linear unbiased estimation and prediction under a
#' selection model. *Biometrics* 31: 423-447. \doi{10.2307/2529430}
#'
#' Rubin DB (1987). *Multiple Imputation for Nonresponse in Surveys*. Wiley,
#' New York. \doi{10.1002/9780470316696}
#'
#' @seealso [get_traits()] for the values and their SDs, [pivot_traits()] for
#'   one row per draw and taxon.
#' @importFrom stats simulate
#' @export
#' @examples
#' tr <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode"))
#' sim <- simulate(tr, nsim = 50, seed = 1)
#' sim
#' d <- as.data.frame(sim, draws = 1:2)
#' head(d[, c("draw", "taxon_id", "trait", "modality", "value")])
#' # One row per draw and taxon, for an index computed in each draw:
#' w <- pivot_traits(sim)
#' head(w[w$taxon_id == "t02", 1:6], 3)
#' # Mean and SD of the draws of a value, against get_traits():
#' i <- which(sim$rows$taxon_id == "t02" & sim$rows$trait == "colonial")
#' c(mean = mean(sim$values[i, ]), sd = stats::sd(sim$values[i, ]))
#' sim$rows[i, c("value", "sd")]
simulate.btrets_traits <- function(object, nsim = 100, seed = NULL, ..., reference = get_reference()) {
  check_dots_empty(...)
  check_nsim(nsim)
  check_seed(seed)
  check_reference(reference)
  matching <- attr(object, "matching")
  settings <- attr(object, "settings")
  if (is.null(matching) || is.null(settings)) {
    abort_input(paste(
      "`object` has lost the attributes that get_traits() gives it (selecting its columns, or",
      "subset(), drops them): call simulate() on the result of get_traits() and select from the",
      "draws, or call get_traits() on fewer taxa or traits."))
  }
  if (!identical(settings$data_version, reference$info$data_version)) {
    abort_input(sprintf(paste(
      "`object` comes from the reference tables %s and `reference` holds %s: give simulate() the",
      "reference used by get_traits()."), settings$data_version, reference$info$data_version))
  }
  d <- as.data.frame(object)
  check_columns(d, c("taxon_id", "trait", "modality", "status"), arg = "object")
  nsim <- as.integer(nsim)
  values <- matrix(NA_real_, nrow(d), nsim)
  est <- which(d$status %in% "estimated")
  if (length(est)) {
    run <- function() draw_trait_values(d, est, matching, nsim, reference)
    values[est, ] <- if (is.null(seed)) run() else with_seed(seed, run())
  }
  keep <- intersect(c("taxon_id", "broad_group", "scientific_name", "trait", "trait_type", "modality",
                      "value", "unit", "sd", "sd_scale", "match_level", "match_name", "status", "reason"),
                    names(d))
  rows <- d[keep]
  rownames(rows) <- NULL
  structure(list(rows = rows, values = values, settings = c(list(nsim = nsim, seed = seed), settings)),
            class = "btrets_simulation")
}

#' @rdname simulate.btrets_traits
#' @export
as.data.frame.btrets_simulation <- function(x, row.names = NULL, optional = FALSE, ..., draws = NULL) {
  check_dots_empty(...)
  draws <- check_draws(draws, ncol(x$values))
  r <- x$rows
  keep <- setdiff(names(r), c("value", "sd", "sd_scale", "reason"))
  if ("draw" %in% keep) {
    abort_input("The table of taxa has a column named 'draw', which the long table adds; rename it.")
  }
  n <- nrow(r)
  out <- data.frame(draw = rep(draws, each = n), r[rep(seq_len(n), times = length(draws)), keep, drop = FALSE],
                    stringsAsFactors = FALSE)
  out$value <- as.vector(x$values[, draws, drop = FALSE])
  # The value after the columns that describe it, as in get_traits().
  at <- match("modality", names(out))
  out <- out[c(names(out)[seq_len(at)], "value", setdiff(names(out)[-seq_len(at)], "value"))]
  rownames(out) <- NULL
  out
}

#' @export
print.btrets_simulation <- function(x, ...) {
  check_dots_empty(...)
  r <- x$rows
  s <- x$settings
  est <- r$status %in% "estimated"
  cat(sprintf("<btrets_simulation> %d joint draws of %d values (%d estimated) of %d taxa and %d traits\n",
              s$nsim, nrow(r), sum(est), length(unique(r$taxon_id)), length(unique(stats::na.omit(r$trait)))))
  cat(sprintf("  max_level = %s; reference %s (%s)%s\n", s$max_level, s$data_version, s$col_release,
              if (is.null(s$seed)) "" else sprintf("; seed %s", format(s$seed))))
  cat("as.data.frame() gives one row per value and draw, pivot_traits() one row per draw and taxon;",
      "x$values holds the draws\n")
  invisible(x)
}

# Internal --------------------------------------------------------------------------

# Smallest concentration of the beta and Dirichlet draws: the variance asked
# for is then near the largest possible.
kappa_min <- 1e-6

check_nsim <- function(nsim, call = sys.call(-1)) {
  if (!is.numeric(nsim) || length(nsim) != 1L || is.na(nsim) || nsim < 1 || nsim != round(nsim)) {
    abort_input(sprintf("`nsim` must be a whole number of at least 1, not %s.", describe_value(nsim)),
                call = call)
  }
  invisible(nsim)
}

check_seed <- function(seed, call = sys.call(-1)) {
  if (!is.null(seed) && (!is.numeric(seed) || length(seed) != 1L || is.na(seed))) {
    abort_input(sprintf("`seed` must be NULL or a single number, not %s.", describe_value(seed)), call = call)
  }
  invisible(seed)
}

check_draws <- function(draws, nsim, call = sys.call(-1)) {
  if (is.null(draws)) {
    return(seq_len(nsim))
  }
  if (!is.numeric(draws) || length(draws) == 0L || anyNA(draws) || any(draws != round(draws)) ||
      any(draws < 1 | draws > nsim)) {
    abort_input(sprintf("`draws` must be NULL or whole numbers between 1 and %d, not %s.", nsim,
                        describe_value(draws)), call = call)
  }
  as.integer(draws)
}

# Evaluates `code` with the random seed `seed`, and restores the random state
# of the session afterwards.
with_seed <- function(seed, code) {
  genv <- globalenv()
  had <- exists(".Random.seed", envir = genv, inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = genv, inherits = FALSE) else NULL
  on.exit(if (had) assign(".Random.seed", old, envir = genv) else rm(".Random.seed", envir = genv))
  set.seed(seed)
  code
}

# Draws of the rows `est` of the long table `d` (all estimated): a matrix with
# one row per row of `est` and one column per draw. Trait by trait, in the
# order of the rows.
draw_trait_values <- function(d, est, matching, nsim, reference) {
  out <- matrix(NA_real_, length(est), nsim)
  for (t in unique(d$trait[est])) {
    r <- est[d$trait[est] == t]
    out[match(r, est), ] <- draw_one_trait(t, d, r, matching, nsim, reference)
  }
  out
}

# Rows of a block layout: draw k of unit u is row (u - 1) * nsim + k.
block_rows <- function(u, nsim) {
  as.vector(outer(seq_len(nsim), (u - 1L) * nsim, "+"))
}

# Draws of the rows `r` of `d` (one trait `t`).
draw_one_trait <- function(t, d, r, matching, nsim, reference) {
  tr <- reference$traits[match(t, reference$traits$trait), ]
  type <- tr$trait_type
  log_scale <- identical(tr$scale, "log10")
  nodes <- reference$nodes
  mods <- NULL
  if (type %in% c("categorical", "fuzzy")) {
    mm <- reference$modalities[reference$modalities$trait == t, ]
    mods <- mm$modality[order(mm$position)]
  }
  K <- switch(type, continuous = 1L, binary = 2L, length(mods))
  # Pairs of taxon and trait: the rows of the categories of a taxon share one.
  pair_key <- paste(d$taxon_id[r], t, sep = "\u001f")
  pairs <- unique(pair_key)
  pr <- match(pair_key, pairs)
  first <- r[match(pairs, pair_key)]
  j <- match(unname(matching$node_id[pairs]), nodes$node_id)
  if (anyNA(j)) {
    abort_internal(sprintf("nodes of the taxa matched for %s not found in the reference", t))
  }
  # 1. The nodes and their ancestors, from the root down.
  ch <- node_chain(unique(j), nodes)
  mo <- node_moments(ch$rows, nodes, reference, type, mods, log_scale)
  n_nodes <- length(ch$rows)
  D <- matrix(0, n_nodes * nsim, K)
  for (dep in unique(ch$depth)) {
    u <- which(ch$depth == dep)
    p <- ch$parent[u]
    linked <- !is.na(p)
    b <- ifelse(linked, nodes$b[ch$rows[u]], 0)
    pp <- ifelse(linked, p, u)  # the node itself when it has no parent: b = 0
    ru <- block_rows(u, nsim)
    rp <- block_rows(pp, nsim)
    br <- rep(b, each = nsim)
    mu <- mo$value[rep(u, each = nsim), , drop = FALSE] +
      br * (D[rp, , drop = FALSE] - mo$value[rep(pp, each = nsim), , drop = FALSE])
    pev_u <- rowSums(mo$pev[u, , drop = FALSE])
    pev_p <- rowSums(mo$pev[pp, , drop = FALSE])
    add <- pmax(pev_u - b^2 * pev_p, 0)
    if (type == "continuous") {
      D[ru, 1L] <- mu[, 1L] + stats::rnorm(length(ru), 0, rep(sqrt(add), each = nsim))
    } else {
      room <- rowSums(mo$value[u, , drop = FALSE] * (1 - mo$value[u, , drop = FALSE])) - b^2 * pev_p
      D[ru, ] <- draw_simplex(mu, add, room, nsim)
    }
  }
  # 2. The values of the taxa: the draw of their node, then the deviations of
  # the levels below it without data and of a new record.
  pos <- match(j, ch$rows)
  cur <- D[block_rows(pos, nsim), , drop = FALSE]
  v_j <- mo$value[pos, , drop = FALSE]
  var_cum <- rowSums(mo$pev[pos, , drop = FALSE])
  steps <- deviation_steps(t, type, mods, K, d, first, j, nodes, matching, reference)
  for (st in steps) {
    sel <- st$pairs
    g <- match(st$key, unique(st$key))
    lead <- sel[match(seq_len(max(g)), g)]
    add <- st$var[match(lead, sel)]
    prev <- cur[block_rows(lead, nsim), , drop = FALSE]
    new <- if (type == "continuous") {
      prev + stats::rnorm(nrow(prev), 0, rep(sqrt(add), each = nsim))
    } else {
      room <- rowSums(v_j[lead, , drop = FALSE] * (1 - v_j[lead, , drop = FALSE])) - var_cum[lead]
      draw_simplex(prev, add, room, nsim)
    }
    cur[block_rows(sel, nsim), ] <- new[block_rows(g, nsim), , drop = FALSE]
    var_cum[sel] <- var_cum[sel] + st$var
  }
  # 3. The draws of each row.
  col <- if (is.null(mods)) rep(1L, length(r)) else match(d$modality[r], mods)
  if (anyNA(col)) {
    abort_internal(sprintf("modalities of %s not in the reference", t))
  }
  out <- matrix(cur[cbind(block_rows(pr, nsim), rep(col, each = nsim))], nrow = nsim)
  out <- t(out)
  if (type == "continuous") {
    out <- if (log_scale) 10^out else pmax(out, 0)
  }
  out
}

# Nodes needed to draw the nodes `start` (rows of `nodes`, one trait): each
# node with its ancestors, up to the root or to a node drawn apart from its
# ancestors (`b` = 0: the level with fixed intercepts, or a node of the lowest
# level with records of its own). Returns the rows sorted from the root down,
# the position of the parent of each one in them (NA: drawn apart) and their
# depth.
node_chain <- function(start, nodes) {
  t <- nodes$trait[start[1L]]
  idx <- which(nodes$trait == t)
  paths <- nodes$path[idx]
  linked <- function(k) nodes$level[k] != "root" & !is.na(nodes$b[k]) & nodes$b[k] > 0
  parent_of <- function(k) idx[match(parent_path(nodes$path[k]), paths)]
  rows <- unique(start)
  frontier <- rows
  while (length(frontier)) {
    up <- frontier[linked(frontier)]
    if (!length(up)) break
    p <- parent_of(up)
    if (anyNA(p)) {
      abort_internal(sprintf("parents of nodes of %s not found in the reference", t))
    }
    frontier <- setdiff(unique(p), rows)
    rows <- c(rows, frontier)
  }
  depth <- path_depth(nodes$path[rows])
  o <- order(depth, rows)
  rows <- rows[o]
  depth <- depth[o]
  parent <- rep(NA_integer_, length(rows))
  lk <- linked(rows)
  parent[lk] <- match(parent_of(rows[lk]), rows)
  list(rows = rows, parent = parent, depth = depth)
}

# Path of the parent of a node: its path without the last name ("" for the
# root).
parent_path <- function(p) {
  ifelse(grepl("|", p, fixed = TRUE), sub("\\|[^|]*$", "", p), "")
}

# Depth of a node: 0 for the root, then the number of names of its path.
path_depth <- function(p) {
  ifelse(nzchar(p), nchar(p) - nchar(gsub("|", "", p, fixed = TRUE)) + 1L, 0L)
}

# Estimates and conditional variances of the nodes `rows`, one column per
# component: the value on the scale of the model (continuous traits), the
# probability and its complement (binary traits), or the profile of the
# categories or modalities.
node_moments <- function(rows, nodes, reference, type, mods, log_scale) {
  if (type %in% c("continuous", "binary")) {
    v <- nodes$value[rows]
    pev <- nodes$pev[rows]
    if (anyNA(v) || anyNA(pev)) {
      abort_internal("nodes without estimates in the draws")
    }
    if (type == "continuous") {
      return(list(value = matrix(if (log_scale) log10(v) else v), pev = matrix(pev)))
    }
    return(list(value = cbind(v, 1 - v), pev = cbind(pev, pev)))
  }
  nv <- reference$node_values
  K <- length(mods)
  k <- match(paste(rep(nodes$node_id[rows], times = K), rep(mods, each = length(rows)), sep = "\u001f"),
             node_value_keys(nv))
  value <- matrix(ifelse(is.na(k), 0, nv$value[k]), ncol = K)
  pev <- matrix(ifelse(is.na(k), 0, nv$pev[k]), ncol = K)
  # As in get_traits(): kept between 0 and 1 and divided by their sum.
  value <- pmin(pmax(value, 0), 1)
  s <- rowSums(value)
  value[s > 0, ] <- value[s > 0, , drop = FALSE] / s[s > 0]
  list(value = value, pev = pev)
}

# Draws on the simplex (rows of `mu`, nsim per unit) with means `mu` and, per
# unit, the variance `add` (summed over the components) given `room`, the
# largest variance that the means leave: a Dirichlet distribution of
# concentration room / add - 1 (at least kappa_min), which gives a variable
# of mean mu that variance. Units with add = 0 keep their means.
draw_simplex <- function(mu, add, room, nsim) {
  mu <- pmin(pmax(mu, 0), 1)
  s <- rowSums(mu)
  mu <- mu / ifelse(s > 0, s, 1)
  go <- add > 0
  if (!any(go)) {
    return(mu)
  }
  kappa <- pmax(room / ifelse(go, add, 1) - 1, kappa_min)
  rr <- which(rep(go, each = nsim))
  mu[rr, ] <- rdirichlet_mean(mu[rr, , drop = FALSE], rep(kappa, each = nsim)[rr])
  mu
}

# Dirichlet draws with means `mu` (rows summing to 1) and concentrations
# `kappa` (one per row), from the logarithms of gamma draws: a Gamma(a) draw
# is Gamma(a + 1) U^(1/a), which keeps small shapes from underflowing. A
# component of mean 0 stays 0.
rdirichlet_mean <- function(mu, kappa) {
  a <- mu * kappa
  lg <- matrix(-Inf, nrow(a), ncol(a))
  pos <- a > 0
  ap <- a[pos]
  lg[pos] <- log(stats::rgamma(length(ap), shape = ap + 1)) + log(stats::runif(length(ap))) / ap
  m <- lg[, 1L]
  for (k in seq_len(ncol(lg))[-1L]) m <- pmax(m, lg[, k])
  e <- exp(lg - m)
  e / rowSums(e)
}

# Deviations of the taxa below their nodes, in the order of the draws: for
# each level below the node of a pair without data (a random level of the
# model) and then for a new record, the pairs concerned (`pairs`), the key of
# the deviation that they share (`key`) and its variance (`var`, summed over
# the components).
deviation_steps <- function(t, type, mods, K, d, first, j, nodes, matching, reference) {
  ml <- model_lookup(reference)
  models <- paste(t, if (is.null(mods)) "" else mods, sep = "\u001f")
  mi <- match(models, ml$models)
  role <- ml$role[t, ]
  hetero <- type != "continuous"
  n_pairs <- length(first)
  # The variance function of the node of each pair, per model.
  vf <- if (!hetero) {
    matrix(1, n_pairs, 1L)
  } else if (type == "binary") {
    matrix(nodes$vfun[j], ncol = 1L)
  } else {
    nv <- reference$node_values
    k <- match(paste(rep(nodes$node_id[j], times = length(mods)), rep(mods, each = n_pairs), sep = "\u001f"),
               node_value_keys(nv))
    matrix(ifelse(is.na(k), 0, nv$vfun[k]), ncol = length(mods))
  }
  # Variance of a level for each pair, summed over the components (twice the
  # variance of a binary trait: the probability and its complement).
  level_var <- function(l) {
    s2 <- ml$variance[mi, l]
    unit <- if (hetero) s2 / ml$vmean[mi, l] else s2
    unit[!is.finite(unit)] <- 0
    v <- as.vector(vf %*% unit)
    if (type == "binary") 2 * v else v
  }
  tx <- matching$taxa[match(d$taxon_id[first], matching$taxa$taxon_id), , drop = FALSE]
  above <- match(d$match_level[first], c("root", main_ranks)) - 1L
  # Running key of each pair: its node, then the names of its classification
  # below it; a missing name makes it the taxon's own.
  key <- nodes$node_id[j]
  steps <- list()
  for (L in seq_along(main_ranks)) {
    sel <- which(above < L)
    if (!length(sel)) next
    nm <- tx[[main_ranks[L]]][sel]
    key[sel] <- ifelse(is.na(nm), paste0("\u001e", d$taxon_id[first[sel]]), paste(key[sel], nm, sep = "\u001f"))
    if (!identical(unname(role[main_ranks[L]]), "random")) next
    steps[[length(steps) + 1L]] <- list(pairs = sel, key = key[sel], var = level_var(main_ranks[L])[sel])
  }
  if (identical(unname(role["within"]), "random")) {
    all <- seq_len(n_pairs)
    steps[[length(steps) + 1L]] <- list(pairs = all, key = d$taxon_id[first], var = level_var("within"))
  }
  steps
}

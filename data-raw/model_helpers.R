# Helpers of the hierarchical models of the traits, shared by
# data-raw/fit_models.R, data-raw/build_reference.R and dev/validation/.
#
# Model (one per trait, and one per modality of the categorical and
# fuzzy-coded traits), as the models of typical masses of bmassa:
#   y_r = mu + a_kingdom + a_phylum + a_class + a_order + a_family + a_genus
#         + a_species + e_r
# with y the value of a record (log10 of the value for the continuous traits
# averaged with geometric means; the value for those averaged with arithmetic
# means; 0/1 for binary traits; the indicator of the category for categorical
# traits; the affinity divided by the sum of the record for fuzzy-coded
# traits), a fixed intercept mu, random intercepts a_l ~ N(0, s2_l) for each
# nested taxonomic level that splits the data (more nodes than the level
# above), and e_r ~ N(0, s2_within), the variation between records of the same
# taxon (varieties, subspecies, sources), when at least `min_within_df`
# records repeat a taxon and they are at least `min_within_share` of the taxa
# of the lowest random level. With fewer, the records of a taxon are averaged and
# taken as known, and the residual of the fit is the variance of the lowest
# level with random intercepts. A taxon of that lowest level with records of
# its own keeps the mean of its records (its variance is that of the mean,
# s2_within / n); the model gives the estimates of the nodes above it and,
# through them, the values of the taxa without records. A level has random intercepts when it adds at
# least `min_level_df` nodes to the level above; the lowest level above them
# that splits the data with fewer nodes has fixed intercepts (the three orders
# of amphibians, the classes of fish), and the levels below the lowest random
# one are not resolved by the data (a trait coded by genus): see level_roles().
#
# Every record has a full path from kingdom to species: a rank missing in the
# middle of a classification is a node of its own (a genus without family is
# the only genus of an unknown family), and a record identified above the
# species (such as "Navicula sp.", or a genus coded as a whole) is a species of
# its own, unknown, of its taxon, unique to its source and name, as in bmassa.
#
# The variance components are fitted by REML in fit_models.R
# (fit_components(): the restricted likelihood computed exactly on the tree of
# the taxa, the same fits as lme4); the estimate of each node (the path from
# the root: the fixed intercepts plus the random effects of the node and its
# ancestors) and its conditional variance are computed in build_reference.R by
# an exact two-pass algorithm on the tree (tree_posterior()), which gives the
# same estimates as lme4 and the same variances as Henderson's mixed model
# equations (fixed effects included; dev/validation/check_model.R).
#
# Binary, categorical and fuzzy-coded traits (version 0.6.0): the predictions
# scale the variances below a node by its variance function. A probability or
# an affinity near 0 or 1 varies little between the children of a node and one
# near 0.5 the most, as the variance p (1 - p) of a binomial variable: the
# variance of a level for the children of a node j is s2 * v(p_j) / vbar, with
# v(p) = p (1 - p) (at least `vfun_floor`), p_j the estimate of the node and
# vbar the mean of v over the parents of the nodes of the level (vfun_means();
# for the variation between records of a taxon, the mean over the records of v
# of their taxon), so that s2 is the variance of the level for a typical node.
# The variances are fitted as before, with the same variance at every node of a
# level: a model that scales them inside the fit, with p_j from the records,
# draws the estimates of sparse branches with a deviating record towards their
# parents, and its predictions of the taxa left out one at a time were worse
# (dev/decisiones.md, version 0.6.0).

model_levels <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
level_order <- c("species", "genus", "family", "order", "class", "phylum")
rank_cols <- model_levels
resolution_order <- c("species", "genus", "tribe", "subfamily", "family", "order", "class", "phylum", "unknown")
# Degrees of freedom needed to estimate a variance: nodes that a level must
# add to the level above to have random intercepts, and records that must
# repeat a taxon (records minus nodes of the lowest random level) to estimate
# the variation between records of a taxon, both as a number and as a share
# of the taxa of that level. With fewer, the split between a level and the
# one above rests on a handful of taxa: in DISPERSE, five genera with two
# coded units moved whole modalities from their genera to their families; in
# FISHMORPH, eleven species with two subspecies took all the variation
# between species of a genus as variation between records of a species
# (version 0.3.0, while developing it); in the table of species of FishBase
# (one record per species), 37 pairs of species that the COL XR merges as
# synonyms, 0.2% of the species, did the same (version 0.4.0), as had up to
# 187 merged species of AmphiBIO (3% of them) in version 0.3.0.
min_level_df <- 10L
min_within_df <- 30L
min_within_share <- 0.1
# Lower bound of the variance function (version 0.6.0): a node at 0 or 1 keeps
# a variance a millionth of that of a node at 0.5.
vfun_floor <- 1e-6

# Records of the sources -------------------------------------------------------------

# Names and records of the sources included, with their taxa in the COL XR;
# `log` holds the lines for the log of the build.
prepare_records <- function(out_dir = "data-raw/derived") {
  log_lines <- character()
  say <- function(...) log_lines <<- c(log_lines, sprintf(...))
  reg <- read_sources()
  vocab <- utils::read.csv("data-raw/vocabulary.csv", stringsAsFactors = FALSE, na.strings = c("", "NA"))
  stopifnot(!anyDuplicated(vocab$trait),
            all(vocab$trait_type %in% c("continuous", "binary", "categorical", "fuzzy")),
            all(vocab$mean[vocab$trait_type == "continuous"] %in% c("geometric", "arithmetic")),
            all(is.na(vocab$mean[vocab$trait_type != "continuous"])))
  mods <- utils::read.csv("data-raw/modalities.csv", stringsAsFactors = FALSE, check.names = FALSE)
  mods$position <- stats::ave(seq_len(nrow(mods)), mods$trait, FUN = seq_along)

  used <- reg$source_id[use_source(reg$source_id, reg)]
  say("Sources included: %s.", paste(used, collapse = ", "))
  left <- setdiff(reg$source_id[reg$status == "included"], used)
  if (length(left)) say("Sources left out (records not redistributable): %s.", paste(left, collapse = ", "))
  say("")

  read_derived <- function(pattern) {
    f <- list.files(out_dir, pattern = pattern, full.names = TRUE)
    do.call(rbind, lapply(f, utils::read.csv, stringsAsFactors = FALSE, encoding = "UTF-8"))
  }
  nm <- read_derived("^names_.*\\.csv$")
  nm <- nm[nm$source_id %in% used, ]
  rec <- read_derived("^records_.*\\.csv$")
  rec <- rec[rec$record_id %in% nm$record_id, ]
  tx <- utils::read.csv(file.path(out_dir, "taxa_colxr.csv"), stringsAsFactors = FALSE, encoding = "UTF-8")

  key_cols <- c("query", "broad_group", "hint_phylum", "hint_class", "hint_order", "hint_family")
  nm$query_key <- do.call(paste, c(lapply(nm[key_cols], function(v) ifelse(is.na(v), "", v)), sep = "|"))
  i <- match(nm$query_key, tx$query_key)
  if (anyNA(i)) stop("Names without taxonomy: run data-raw/taxonomy_colxr.R first")
  for (r in c(rank_cols, "col_id", "col_name", "col_rank", "match_type", "col_release")) nm[[r]] <- tx[[r]][i]
  nm$taxonomy_note <- tx$note[i]

  # A species of a source whose name the COL XR does not accept is placed in
  # its genus by standardize_taxa(); it stays here a species of that genus,
  # under the name of the source. Records identified with "cf." or "aff."
  # before an epithet are treated in the same way (their name in the source is
  # in `species_unplaced`).
  unplaced <- nm$match_type == "higher_rank" & nm$level == "species" & !is.na(nm$genus)
  nm$species_unplaced[unplaced] <- nm$query[unplaced]
  unplaced <- !is.na(nm$species_unplaced) & is.na(nm$species) & !is.na(nm$genus)
  nm$species[unplaced] <- nm$species_unplaced[unplaced]

  # Records whose name is not in the COL XR are left out: their place in the
  # taxonomy is unknown. So are those whose taxon in the COL XR is in another
  # phylum than the one given by the source: a homonym; they are listed for a
  # check by hand.
  conflict <- !is.na(nm$hint_phylum) & !is.na(nm$phylum) & nm$hint_phylum != nm$phylum
  out <- nm$match_type == "none" | conflict
  say("## Records")
  say("")
  say("- Records: %d; left out: %d (name not found in the COL XR, or taxon in another phylum)", nrow(nm), sum(out))
  if (any(out)) say("  (%s)", paste(sprintf("%s [%s]", nm$original_name[out], nm$source_id[out]), collapse = "; "))
  if (any(conflict)) {
    say("- Of them, taxon of the COL XR in another phylum than the one of the source: %s",
        paste(sprintf("%s (source %s, COL XR %s %s)", nm$original_name[conflict], nm$hint_phylum[conflict],
                      nm$phylum[conflict], nm$col_name[conflict]), collapse = "; "))
  }
  nm <- nm[!out, ]
  rec <- rec[rec$record_id %in% nm$record_id, ]
  lv <- rep(NA_character_, nrow(nm))
  for (r in level_order) lv[is.na(lv) & !is.na(nm[[r]])] <- r
  nm$level <- lv
  if (anyNA(nm$level)) stop("Records without any rank below the kingdom: ",
                            paste(nm$original_name[is.na(nm$level)], collapse = ", "))
  tab <- table(factor(nm$level, levels = level_order))
  say("- By rank of their taxon in the COL XR: %s", paste(sprintf("%s %d", names(tab), as.integer(tab))[tab > 0],
                                                          collapse = ", "))
  say("- Species kept as species of their genus under the name of the source (name not accepted by the COL XR, or identified with cf. or aff.): %d (%s)",
      sum(unplaced[!out]), paste(nm$original_name[unplaced[!out]], collapse = "; "))
  # One classification per taxon: a few genera of the COL XR hold species
  # placed in another family than the genus itself (Chydorus, Ochromonas,
  # Staurosira); the ranks above a taxon are those of its own record, or else
  # the most frequent among its records.
  fix <- canonical_lineage(nm)
  nm <- fix$nm
  if (length(fix$changed)) {
    say("- Ranks above a taxon made the same in all its records (the classification of the taxon itself, or else the most frequent): %s",
        paste(fix$changed, collapse = "; "))
  }
  say("")
  list(nm = nm, rec = rec, vocab = vocab, mods = mods, reg = reg, used = used, log = log_lines)
}

# Ranks above each named taxon made the same in all the records that have it.
canonical_lineage <- function(nm) {
  changed <- character()
  for (k in 2:length(rank_cols)) {
    r <- rank_cols[k]
    up <- rank_cols[seq_len(k - 1L)]
    has <- which(!is.na(nm[[r]]))
    if (!length(has)) next
    key <- paste(r, nm[[r]][has], nm$kingdom[has], sep = "|")
    sig <- do.call(paste, c(lapply(nm[has, up, drop = FALSE], function(v) ifelse(is.na(v), "<NA>", v)),
                            sep = "|"))
    n_sig <- tapply(sig, key, function(v) length(unique(v)))
    for (kk in names(n_sig)[n_sig > 1L]) {
      rows <- has[key == kk]
      s <- sig[key == kk]
      own <- nm$level[rows] == r
      cand <- if (any(own)) s[own] else s
      tab <- sort(table(cand), decreasing = TRUE)
      pick <- names(tab)[1L]
      src <- rows[match(pick, s)]
      for (u in up) nm[[u]][rows] <- nm[[u]][src]
      changed <- c(changed, sprintf("%s %s (as %s)", r, nm[[r]][src],
                                    paste(stats::na.omit(unlist(nm[src, up])), collapse = " > ")))
    }
  }
  list(nm = nm, changed = changed)
}

# Model data -------------------------------------------------------------------------------

# Paths of the records from kingdom to species (a character matrix, one column
# per level of `model_levels`), with the nodes of their own for the ranks that
# are missing (names starting with "~"). `info`: the names of the records
# (columns of the ranks, `level`, `source_id` and `original_name`).
model_paths <- function(info) {
  n <- nrow(info)
  N <- as.matrix(info[model_levels])
  low <- match(info$level, model_levels)
  stopifnot(!anyNA(low))
  own <- paste0("~", info$source_id, ":", info$original_name)
  for (j in seq_along(model_levels)) {
    below <- j > low
    N[below, j] <- own[below]
  }
  for (j in rev(seq_len(length(model_levels) - 1L))) {
    gap <- is.na(N[, j])
    N[gap, j] <- paste0("~", N[gap, j + 1L])
  }
  stopifnot(!anyNA(N))
  P <- N
  for (j in 2:length(model_levels)) P[, j] <- paste(P[, j - 1L], N[, j], sep = "|")
  colnames(P) <- colnames(N) <- model_levels
  real <- matrix(!startsWith(N, "~"), nrow(N), dimnames = dimnames(N))
  list(paths = P, names = N, real = real)
}

# Nodes that each level adds to the level above (the root above the kingdom):
# the degrees of freedom of its variation.
level_df <- function(P) {
  n <- vapply(model_levels, function(l) length(unique(P[, l])), integer(1))
  n - c(1L, utils::head(n, -1L))
}

# Role of each level in the model of a trait:
#   "random"  random intercepts: the level adds at least `min_level_df` nodes;
#   "fixed"   fixed intercepts: the lowest level above the random ones that
#             splits the data with fewer nodes (such as the two or three
#             orders of amphibians), whose variance would not be estimable;
#   "none"    levels whose variation cannot be estimated: above the fixed one,
#             or between the random ones with fewer than `min_level_df` nodes
#             added (their variation goes to the levels below);
#   "finer"   below the lowest random level: the data do not resolve them (a
#             trait coded by genus), and a species takes the value of its genus.
level_roles <- function(df) {
  role <- stats::setNames(rep("none", length(model_levels)), model_levels)
  rnd <- which(df >= min_level_df)
  if (length(rnd)) {
    top <- min(rnd)
    role[rnd] <- "random"
    above <- which(seq_along(df) < top & df >= 1L)
    if (length(above)) role[max(above)] <- "fixed"
    low <- max(rnd)
  } else {
    split <- which(df >= 1L)
    if (!length(split)) return(role)
    low <- max(split)
    role[low] <- "fixed"
  }
  role[seq_along(df) > low] <- "finer"
  role
}

# Response of the model for each record: a matrix with one column (continuous
# and binary traits) or one per modality (categorical and fuzzy-coded traits).
model_response <- function(r, ids, type, geometric, modalities) {
  if (type %in% c("continuous", "binary")) {
    Y <- matrix(r$value[match(ids, r$record_id)], ncol = 1L, dimnames = list(NULL, "value"))
    if (geometric) {
      if (any(Y <= 0)) stop("Values <= 0 for a trait whose mean is geometric: use mean = arithmetic.")
      Y <- log10(Y)
    }
  } else {
    Y <- matrix(0, nrow = length(ids), ncol = length(modalities), dimnames = list(NULL, modalities))
    Y[cbind(match(r$record_id, ids), match(r$modality, modalities))] <- r$value
    if (type == "fuzzy") Y <- Y / rowSums(Y)
  }
  Y
}

# Structure of the model of a trait: role of each level, whether the
# variation between records of a taxon is estimated, and the observations of
# the fit (the records, or the mean of the records of each node of the lowest
# random level, taken as known).
model_design <- function(P, Y) {
  df <- level_df(P)
  role <- level_roles(df)
  rnd <- model_levels[role == "random"]
  fixed <- model_levels[role == "fixed"]
  low <- if (length(rnd)) utils::tail(rnd, 1L) else if (length(fixed)) fixed else NA_character_
  n_low <- if (is.na(low)) 1L else length(unique(P[, low]))
  repeated <- nrow(P) - n_low
  within <- !is.na(low) && repeated >= min_within_df && repeated >= min_within_share * n_low
  if (within || is.na(low)) {
    obs_P <- P
    obs_Y <- Y
  } else {
    first <- !duplicated(P[, low])
    obs_P <- P[first, , drop = FALSE]
    k <- match(P[, low], P[first, low])
    obs_Y <- rowsum(Y, k, reorder = TRUE) / tabulate(k, nbins = sum(first))
  }
  # Without the variation between records, the residual is the variance of
  # the lowest random level (its nodes are one to one with the observations).
  random <- if (within) rnd else setdiff(rnd, low)
  residual <- if (within) "within" else if (length(rnd)) low else NA_character_
  list(df = df, role = role, random = random, fixed = fixed, lowest = low, within = within,
       residual = residual, P = obs_P, Y = obs_Y, n_records = nrow(P), n_lowest = n_low)
}

# Fit of the variance components ----------------------------------------------------------

# REML criterion (-2 log restricted likelihood, up to a constant) computed on
# the tree of the taxa: the restricted likelihood is the likelihood with flat
# priors on the fixed intercepts (Harville 1974), and on a tree it is the
# product of the normalizing constants of the Gaussian messages of an upward
# pass. Observations `y` hang from the nodes of the lowest level of `P` with
# variance `r`; `s2` holds the variance of each level (0: the node is its
# parent; Inf: fixed intercepts). `st` is tree_structure(P).
tree_structure <- function(P) {
  L <- length(model_levels)
  idx <- matrix(0L, nrow(P), L)
  par <- vector("list", L)
  n <- integer(L)
  for (j in seq_len(L)) {
    u <- unique(P[, j])
    idx[, j] <- match(P[, j], u)
    n[j] <- length(u)
    par[[j]] <- if (j == 1L) rep(1L, length(u)) else idx[match(u, P[, j]), j - 1L]
  }
  list(obs = idx[, L], parent = par, n = n)
}

reml_criterion <- function(st, y, s2, r) {
  L <- length(model_levels)
  # Combine the messages N(theta; m_c, v_c) of the children of each group:
  # the product is exp(sum log Z) N(theta; m, v).
  combine <- function(m, v, cst, g, ng) {
    w <- 1 / v
    W <- as.numeric(rowsum(w, g, reorder = TRUE))[seq_len(ng)]
    mm <- as.numeric(rowsum(w * m, g, reorder = TRUE))[seq_len(ng)] / W
    lz <- -0.5 * as.numeric(rowsum(log(2 * pi * v) + w * (m - mm[g])^2, g, reorder = TRUE))[seq_len(ng)] +
      0.5 * log(2 * pi / W)
    list(m = mm, v = 1 / W, cst = as.numeric(rowsum(cst, g, reorder = TRUE))[seq_len(ng)] + lz)
  }
  msg <- combine(y, rep(r, length(y)), numeric(length(y)), st$obs, st$n[L])
  total <- 0
  for (j in rev(seq_len(L))) {
    s <- s2[[j]]
    if (is.infinite(s)) {
      # Flat prior for each node of the fixed level: its message integrates
      # to exp(cst); nothing goes up.
      return(-2 * sum(msg$cst))
    }
    msg$v <- msg$v + s
    ng <- if (j > 1L) st$n[j - 1L] else 1L
    msg <- combine(msg$m, msg$v, msg$cst, st$parent[[j]], ng)
  }
  # Flat prior for the root.
  -2 * sum(msg$cst)
}

# Variance components of one response by REML: the variances of the random
# levels and the residual (the variation between records of a taxon, or the
# variance of the lowest random level when the records of a taxon are taken as
# known), on the scale of the response. `design` from model_design(); `y` the
# response of the records (a column of the Y given to model_design()). Records
# of a taxon that never differ give a variation between them of 0 (the
# restricted likelihood has no maximum otherwise: it grows without bound as the
# residual tends to 0); in the same way, nodes of the lowest random level that
# never differ within their parents give that level a variance of 0. Several
# starts (SDs at 0.1, 0.3 and 1 times the SD of the response), keeping the
# lowest criterion. Returns the variances by level (Inf for the fixed level, 0
# for the levels without variance of their own; "within": NA when not
# estimated, 0 when estimated as 0) and the details of the fit.
fit_components <- function(design, P, y) {
  comp <- stats::setNames(rep(0, length(model_levels) + 1L), c(model_levels, "within"))
  comp[design$fixed] <- Inf
  comp["within"] <- if (design$within) 0 else NA_real_
  info <- list(method = NA_character_, reml = NA_real_, at_zero = character(), notes = character())
  sy <- stats::sd(y)
  if (!is.finite(sy) || sy <= 1e-10 * max(1, abs(mean(y)))) {
    info$method <- "constant"
    return(list(comp = comp, info = info))
  }
  rnd <- design$random
  low <- design$lowest
  if (is.na(low)) {
    info$method <- "none"
    return(list(comp = comp, info = info))
  }
  # Group of each node of a level in the level above with variance of its own
  # (random or fixed), or the root.
  above_of <- function(l) {
    up <- model_levels[seq_len(match(l, model_levels) - 1L)]
    up <- up[up %in% c(rnd, design$fixed)]
    if (length(up)) P[, utils::tail(up, 1L)] else rep("", nrow(P))
  }
  tol <- 1e-10 * sy^2
  # Observations: the records, or the means of the nodes of the lowest level
  # with variance of their own; the residual is the variance of that level.
  res_level <- if (design$within) "within" else low
  obs_P <- P
  obs_y <- y
  collapse_to <- function(l) {
    first <- !duplicated(P[, l])
    k <- match(P[, l], P[first, l])
    list(P = P[first, , drop = FALSE], y = as.numeric(rowsum(y, k, reorder = TRUE)) / tabulate(k, nbins = sum(first)))
  }
  if (res_level == "within") {
    o <- collapse_to(low)
    ss <- sum((y - o$y[match(P[, low], o$P[, low])])^2)
    if (ss <= tol * length(y)) {
      info$notes <- c(info$notes, "records of a taxon never differ: their variation is 0")
      res_level <- low
    }
  }
  repeat {
    if (res_level == "within") break
    o <- collapse_to(res_level)
    g <- above_of(res_level)[!duplicated(P[, res_level])]
    gm <- stats::ave(o$y, g)
    if (sum((o$y - gm)^2) > tol * length(o$y)) break
    # The nodes of this level never differ within their parents.
    comp[res_level] <- 0
    info$notes <- c(info$notes, sprintf("%s never differ within the level above: variance 0", level_plurals_dr[[res_level]]))
    rnd <- setdiff(rnd, res_level)
    nxt <- rev(rnd[match(rnd, model_levels) < match(res_level, model_levels)])
    if (!length(nxt)) {
      info$method <- "constant_within_fixed"
      return(list(comp = comp, info = info))
    }
    res_level <- nxt[1L]
  }
  if (res_level == "within") {
    obs_P <- P
    obs_y <- y
    free <- rnd
  } else {
    o <- collapse_to(res_level)
    obs_P <- o$P
    obs_y <- o$y
    free <- setdiff(rnd, res_level)
    comp["within"] <- if (design$within) 0 else NA_real_
  }
  st <- tree_structure(obs_P)
  z <- (obs_y - mean(obs_y)) / sy
  s2_of <- function(x) {
    s2 <- comp[model_levels]
    s2[!is.infinite(s2)] <- 0
    s2[free] <- x[seq_along(free)]^2
    s2
  }
  crit <- function(x) {
    v <- reml_criterion(st, z, s2_of(x), x[length(x)]^2)
    if (is.finite(v)) v else 1e15
  }
  best <- NULL
  if (!length(free)) {
    # One parameter: the residual (bobyqa needs two or more).
    o1 <- stats::optimize(function(lr) crit(exp(lr)), c(log(1e-6), log(10)), tol = 1e-10)
    best <- list(par = exp(o1$minimum), fval = o1$objective)
  } else {
    for (a in c(0.1, 0.3, 1)) {
      fit <- minqa::bobyqa(rep(a, length(free) + 1L), crit, lower = c(rep(0, length(free)), 1e-6),
                           control = list(maxfun = 1e5))
      if (is.null(best) || fit$fval < best$fval - 1e-6) best <- fit
    }
  }
  x <- best$par
  comp[free] <- (x[seq_along(free)] * sy)^2
  comp[res_level] <- (x[length(x)] * sy)^2
  info$method <- "reml_tree"
  info$reml <- best$fval
  info$at_zero <- free[x[seq_along(free)] < 1e-4]
  list(comp = comp, info = info)
}
level_plurals_dr <- c(kingdom = "kingdoms", phylum = "phyla", class = "classes", order = "orders",
                      family = "families", genus = "genera", species = "species")

# The same model fitted with lme4 (REML; random intercepts; the fixed level as
# a factor), for the checks of dev/validation/check_model.R. Returns the fit.
fit_lme4 <- function(design, y, start = NULL) {
  d <- data.frame(y = y)
  fixed <- if (length(design$fixed)) paste0("f_", design$fixed) else character()
  for (f in design$fixed) d[[paste0("f_", f)]] <- factor(design$P[, f])
  for (l in design$random) d[[paste0("g_", l)]] <- factor(design$P[, l])
  fm <- stats::as.formula(paste("y ~", paste(c("1", fixed), collapse = " + "), "+",
                                paste(sprintf("(1 | g_%s)", design$random), collapse = " + ")))
  ctrl <- lme4::lmerControl(calc.derivs = FALSE, optimizer = "bobyqa", optCtrl = list(maxfun = 1e5))
  suppressMessages(lme4::lmer(fm, data = d, REML = TRUE, control = ctrl, start = start))
}

# Exact estimates and conditional variances of the nodes ---------------------------------

# Gaussian tree: theta_root = mu (flat prior); theta_child = theta_parent + a,
# a ~ N(0, s2 of the level of the child) (s2 = Inf at the fixed level: a flat
# prior for each of its nodes; s2 = 0 at the levels without variance of their
# own: the node is its parent); observation y = theta_species + e, e ~ N(0,
# s2_within) (NA: observations taken as known). Upward pass: for each node, the
# precision P and the precision-weighted mean H of the data below it; downward
# pass: E[theta | all data] = a + b E[theta_parent | data] and Var = s/(1 + P s)
# + b^2 Var_parent, with b = 1/(1 + P s) and a = H s/(1 + P s) (at the fixed
# level, H/P and 1/P). Returns, for the root and every node of every level, its
# path, level, number of records below it, estimate and conditional variance
# (NA above the fixed level), and `b` (version 0.6.0): the weight of the
# estimate of the parent in that of the node, E[node | data, parent] = a +
# b parent (NA at the root, 0 at the level with fixed intercepts, 1 where a
# level adds no variance): the BLUP of the path with the GLS estimate of the
# fixed effects, and its prediction error variance (Henderson).
tree_posterior <- function(P, y, comp) {
  s2 <- comp[model_levels]
  e2 <- comp[["within"]]
  finite <- c(s2[is.finite(s2)], e2[is.finite(e2)], stats::var(y))
  scale <- max(c(finite, 1e-12), na.rm = TRUE)
  # Observations taken as known: a precision large against the components.
  if (is.na(e2)) e2 <- 0
  e2 <- max(e2, 1e-12 * scale)
  L <- length(model_levels)
  nodes <- vector("list", L)
  idx <- matrix(0L, nrow(P), L)
  for (j in seq_len(L)) {
    u <- unique(P[, j])
    idx[, j] <- match(P[, j], u)
    par <- if (j == 1L) rep(1L, length(u)) else idx[match(u, P[, j]), j - 1L]
    nodes[[j]] <- list(path = u, parent = par, n = tabulate(idx[, j], nbins = length(u)),
                       Pr = numeric(length(u)), H = numeric(length(u)))
  }
  n_low <- length(nodes[[L]]$path)
  nodes[[L]]$Pr <- nodes[[L]]$n / e2
  nodes[[L]]$H <- as.numeric(rowsum(y, idx[, L], reorder = TRUE)) / e2
  root_P <- 0
  root_H <- 0
  for (j in rev(seq_len(L))) {
    nd <- nodes[[j]]
    s <- s2[[j]]
    if (is.infinite(s)) {
      pm <- numeric(length(nd$Pr))
      hm <- pm
    } else {
      d <- 1 + nd$Pr * s
      pm <- nd$Pr / d
      hm <- nd$H / d
    }
    if (j > 1L) {
      np <- length(nodes[[j - 1L]]$path)
      nodes[[j - 1L]]$Pr <- nodes[[j - 1L]]$Pr + as.numeric(rowsum(pm, nd$parent, reorder = TRUE))[seq_len(np)]
      nodes[[j - 1L]]$H <- nodes[[j - 1L]]$H + as.numeric(rowsum(hm, nd$parent, reorder = TRUE))[seq_len(np)]
    } else {
      root_P <- sum(pm)
      root_H <- sum(hm)
    }
  }
  root_mean <- if (root_P > 0) root_H / root_P else NA_real_
  root_var <- if (root_P > 0) 1 / root_P else NA_real_
  out <- vector("list", L + 1L)
  out[[1L]] <- data.frame(level = "root", path = "", n_records = nrow(P), estimate = root_mean,
                          variance = root_var, b = NA_real_, stringsAsFactors = FALSE)
  pm <- root_mean
  pv <- root_var
  for (j in seq_len(L)) {
    nd <- nodes[[j]]
    s <- s2[[j]]
    if (is.infinite(s)) {
      m <- nd$H / nd$Pr
      v <- 1 / nd$Pr
      b <- rep(0, length(m))
    } else {
      d <- 1 + nd$Pr * s
      b <- 1 / d
      m <- nd$H * s / d + b * pm[nd$parent]
      v <- s / d + b^2 * pv[nd$parent]
    }
    out[[j + 1L]] <- data.frame(level = model_levels[j], path = nd$path, n_records = nd$n, estimate = m,
                                variance = v, b = b, stringsAsFactors = FALSE)
    pm <- m
    pv <- v
  }
  res <- do.call(rbind, out)
  # Variances below rounding (nodes known exactly) are 0.
  res$variance[!is.na(res$variance) & res$variance < 1e-9 * scale] <- 0
  res
}

# Estimates of all the columns of `Y` (the categories or modalities of a trait,
# or its one column) with the variances `comps` (one named vector per column:
# the levels and "within"): one tree_posterior() per column. Categorical and
# fuzzy-coded traits (`joint`): the estimates and weights `b` of every column
# with the same variances, those of all the columns summed, so that the
# estimates of a node sum to 1 as the records do; the conditional variances
# are those of the model of each column.
estimate_columns <- function(P, Y, comps, joint) {
  if (!joint) {
    return(lapply(seq_len(ncol(Y)), function(k) tree_posterior(P, Y[, k], comps[[k]])))
  }
  common <- Reduce(`+`, lapply(comps, function(cc) ifelse(is.finite(cc), cc, 0)))
  common[is.infinite(comps[[1L]])] <- Inf
  common[is.na(comps[[1L]])] <- NA_real_
  lapply(seq_len(ncol(Y)), function(k) {
    post <- tree_posterior(P, Y[, k], common)
    post$variance <- tree_posterior(P, Y[, k], comps[[k]])$variance
    post
  })
}

# Variance function (version 0.6.0) ---------------------------------------------------

# v(p) = p (1 - p), at least vfun_floor.
vfun <- function(p) pmax(p * (1 - p), vfun_floor)

# Means of the variance function by level for one model, from the paths `P` of
# its records and the estimates of its nodes (`post`, from tree_posterior() or
# estimate_columns()): for each level, the mean over its nodes of v of the
# estimate of their parent; for "within", the mean over the records of v of the
# estimate of their taxon of the level `lowest`. NA where the estimates are
# missing (above the level with fixed intercepts).
vfun_means <- function(P, post, lowest) {
  out <- stats::setNames(rep(NA_real_, length(model_levels) + 1L), c(model_levels, "within"))
  key <- paste(post$level, post$path)
  root <- post$estimate[post$level == "root"]
  for (j in seq_along(model_levels)) {
    u <- unique(P[, j])
    pe <- if (j == 1L) rep(root, length(u)) else
      post$estimate[match(paste(model_levels[j - 1L], P[match(u, P[, j]), j - 1L]), key)]
    if (any(!is.na(pe))) out[[model_levels[j]]] <- mean(vfun(pe), na.rm = TRUE)
  }
  if (!is.na(lowest)) {
    pe <- post$estimate[match(paste(lowest, P[, lowest]), key)]
    if (any(!is.na(pe))) out[["within"]] <- mean(vfun(pe), na.rm = TRUE)
  }
  out
}

# Weight `b` of each kept node relative to its nearest kept ancestor (version
# 0.6.0; the nodes whose last rank is missing, "~", are not kept): the product
# of the weights of the nodes in between. `post` from tree_posterior();
# `keep`, the rows kept. Returns `b`, one value per row of `post` (NA for the
# root and the rows not kept), and `parent`, the row of the kept ancestor.
kept_parent_weights <- function(post, keep) {
  parent_path <- ifelse(post$level == "root", NA_character_,
                        ifelse(post$level == model_levels[1L], "", sub("\\|[^|]*$", "", post$path)))
  lv <- match(post$level, c("root", model_levels))
  key <- paste(lv, post$path)
  row_of <- function(rows) {
    # Parent of each row: the node one level up with the parent path.
    match(paste(lv[rows] - 1L, parent_path[rows]), key)
  }
  n <- nrow(post)
  b_eff <- rep(NA_real_, n)
  anc <- rep(NA_integer_, n)
  todo <- which(keep & post$level != "root")
  b_eff[todo] <- post$b[todo]
  cur <- row_of(todo)
  while (length(todo)) {
    done <- keep[cur]
    anc[todo[done]] <- cur[done]
    todo <- todo[!done]
    cur <- cur[!done]
    if (!length(todo)) break
    b_eff[todo] <- b_eff[todo] * post$b[cur]
    cur <- row_of(cur)
  }
  list(b = b_eff, parent = anc)
}

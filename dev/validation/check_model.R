# Checks of the hierarchical models of version 0.4.0 against lme4
#
# 1. Variance components: the REML fit on the tree (fit_components() of
#    data-raw/model_helpers.R) against lme4::lmer() (REML, bobyqa), for every
#    continuous and binary trait and every category or modality, where lme4
#    fits without warnings; and the REML criterion of the tree at both sets of
#    variances.
# 2. Estimates and variances of the nodes: tree_posterior() against the BLUPs
#    of lme4 (fixed effects plus the random effects of the path) and the
#    prediction error variances of Henderson's mixed model equations, from the
#    Cholesky factors of lme4 (as in data-raw/fit_models.R of bmassa), with the
#    variances of lme4.
# 3. A dense calculation (joint normal distribution of the nodes and the
#    records, fixed intercepts with a diffuse prior) for small traits.
# Writes dev/validation/check_model.md. Packages: lme4 (>= 1.1-35), Matrix.
# Run from the package root in a UTF-8 locale: Rscript dev/validation/check_model.R

source("data-raw/sources.R")
source("data-raw/model_helpers.R")
pr <- suppressWarnings(prepare_records())
nm <- pr$nm
rec <- pr$rec
vocab <- pr$vocab
mods <- pr$mods
comps <- utils::read.csv("data-raw/derived/model_components.csv", stringsAsFactors = FALSE, na.strings = "")
fits <- utils::read.csv("data-raw/derived/model_fits.csv", stringsAsFactors = FALSE, na.strings = "")
out <- c("# Checks of the hierarchical models against lme4", "",
         sprintf("Run on %s with %s, lme4 %s, by `dev/validation/check_model.R`.", format(Sys.Date()),
                 R.version.string, utils::packageVersion("lme4")), "")

trait_data <- function(t) {
  v <- vocab[vocab$trait == t, ]
  r <- rec[rec$trait == t, ]
  ids <- unique(r$record_id)
  info <- nm[match(ids, nm$record_id), ]
  P <- model_paths(info)$paths
  m <- mods$modality[mods$trait == t][order(mods$position[mods$trait == t])]
  Y <- model_response(r, ids, v$trait_type, identical(v$mean, "geometric"), m)
  list(P = P, Y = Y, des = model_design(P, Y), type = v$trait_type)
}
comp_of <- function(t, mod) {
  ck <- comps[comps$trait == t & (if (is.na(mod)) is.na(comps$modality) else comps$modality %in% mod), ]
  stats::setNames(ck$variance, ck$level)[c(model_levels, "within")]
}

# 1. Variance components ------------------------------------------------------------
rows <- list()
for (t in vocab$trait) {
  td <- trait_data(t)
  if (!length(td$des$random)) next
  for (k in seq_len(ncol(td$Y))) {
    mod <- if (td$type %in% c("categorical", "fuzzy")) colnames(td$Y)[k] else NA_character_
    ct <- comp_of(t, mod)
    # Models with records or nodes that never differ (their variance is 0):
    # lme4 cannot fit them.
    fi <- fits[fits$trait == t & (if (is.na(mod)) is.na(fits$modality) else fits$modality %in% mod), ]
    if (!is.na(fi$notes) || fi$method != "reml_tree") next
    warn <- character()
    fit <- withCallingHandlers(tryCatch(fit_lme4(td$des, td$des$Y[, k]), error = function(e) {
      warn <<- c(warn, conditionMessage(e))
      NULL
    }), warning = function(w) {
      warn <<- c(warn, conditionMessage(w))
      invokeRestart("muffleWarning")
    })
    if (is.null(fit) || length(warn)) next
    vc <- as.data.frame(lme4::VarCorr(fit))
    l4 <- ct
    for (l in td$des$random) l4[l] <- vc$vcov[vc$grp == paste0("g_", l)]
    l4[td$des$residual] <- stats::sigma(fit)^2
    free <- c(td$des$random, td$des$residual)
    # REML criterion of lme4 at the variances of the tree (relative SDs to the
    # residual), against that of the fit of lme4.
    th <- lme4::getME(fit, "theta")
    lv_th <- sub("^g_", "", sub("\\..*$", "", names(th)))
    th_tree <- sqrt(ct[lv_th] / ct[[td$des$residual]])
    devfun <- suppressMessages(lme4::lmer(stats::formula(fit), data = fit@frame, REML = TRUE, devFunOnly = TRUE))
    crit_tree <- devfun(unname(th_tree))
    tot <- sum(ct[free])
    if (!is.finite(tot) || tot <= 0) next
    rows[[length(rows) + 1L]] <- data.frame(
      trait = t, modality = mod, n = nrow(td$des$Y), params = length(free),
      max_abs_diff_rel = max(abs(ct[free] - l4[free])) / tot,
      reml_tree_minus_lme4 = crit_tree - lme4::REMLcrit(fit), stringsAsFactors = FALSE)
  }
}
cmp <- do.call(rbind, rows)
out <- c(out, "## 1. Variance components: tree REML against lme4", "",
         sprintf("Models compared (lme4 fits without warnings; the models with records or nodes that never differ, whose variance is 0 in the tree, are left out, as lme4 cannot fit them): %d.", nrow(cmp)),
         sprintf("- Largest difference between the variances, relative to their sum: median %.2g, 99th percentile %.2g, maximum %.2g (%s).",
                 stats::median(cmp$max_abs_diff_rel), stats::quantile(cmp$max_abs_diff_rel, 0.99),
                 max(cmp$max_abs_diff_rel), with(cmp[which.max(cmp$max_abs_diff_rel), ],
                                                 paste(trait, ifelse(is.na(modality), "", modality)))),
         sprintf("- REML criterion of lme4 at the variances of the tree minus that at its own fit: median %.2g, minimum %.2g, maximum %.2g (negative: the tree found a better optimum).",
                 stats::median(cmp$reml_tree_minus_lme4), min(cmp$reml_tree_minus_lme4), max(cmp$reml_tree_minus_lme4)),
         "")
worst <- cmp[order(-cmp$max_abs_diff_rel), ][1:min(10, nrow(cmp)), ]
out <- c(out, "Largest differences:", "", "| Trait | Modality | Records | Parameters | Max. difference (relative) | REML tree - lme4 |",
         "|---|---|---|---|---|---|",
         sprintf("| %s | %s | %d | %d | %.2g | %.3g |", worst$trait, ifelse(is.na(worst$modality), "", worst$modality),
                 worst$n, worst$params, worst$max_abs_diff_rel, worst$reml_tree_minus_lme4), "")

# 2. Node estimates and variances against lme4 and Henderson ---------------------------
henderson <- function(fit, des) {
  s2 <- stats::sigma(fit)^2
  beta <- lme4::fixef(fit)
  bhat <- lme4::getME(fit, "b")
  cn <- lme4::getME(fit, "cnms")
  gp <- lme4::getME(fit, "Gp")
  fl <- lme4::getME(fit, "flist")
  asg <- attr(fl, "assign")
  X <- lme4::getME(fit, "X")
  lv <- intersect(model_levels, c(des$fixed, des$random))
  low <- utils::tail(lv, 1L)
  # Nodes: those of the random levels and of the fixed level.
  nodes <- do.call(rbind, lapply(lv, function(l) {
    u <- unique(des$P[, l])
    data.frame(level = l, path = u, row = match(u, des$P[, l]), stringsAsFactors = FALSE)
  }))
  q <- length(bhat)
  ci <- integer()
  cj <- integer()
  for (k in seq_len(nrow(nodes))) {
    for (l in lv[seq_len(match(nodes$level[k], lv))]) {
      if (!l %in% des$random) next
      g <- paste0("g_", l)
      t <- match(g, names(cn))
      key <- des$P[nodes$row[k], l]
      ci <- c(ci, gp[t] + match(key, levels(fl[[asg[t]]])))
      cj <- c(cj, k)
    }
  }
  Cb <- Matrix::sparseMatrix(i = ci, j = cj, x = 1, dims = c(q, nrow(nodes)))
  A <- t(X[nodes$row, , drop = FALSE])
  est <- as.vector(crossprod(A, beta) + Matrix::crossprod(Cb, bhat))
  L <- lme4::getME(fit, "L")
  Wu <- lme4::getME(fit, "Lambdat") %*% Cb
  Z1 <- as.matrix(Matrix::solve(L, Matrix::solve(L, Wu, system = "P"), system = "L"))
  RX <- as.matrix(lme4::getME(fit, "RX"))
  RZX <- as.matrix(lme4::getME(fit, "RZX"))
  Z2 <- forwardsolve(t(RX), as.matrix(A) - t(RZX) %*% Z1)
  nodes$estimate <- est
  nodes$variance <- s2 * (colSums(Z1^2) + colSums(Z2^2))
  nodes
}
rows <- list()
for (t in c("cell_biovolume_um3", "cell_length_um", "max_body_length_cm", "body_size_max_mm", "oral_gape_position",
            "colonial", "flagellate", "clutch_size_n", "litter_size_max_n")) {
  td <- trait_data(t)
  fit <- suppressWarnings(fit_lme4(td$des, td$des$Y[, 1]))
  vc <- as.data.frame(lme4::VarCorr(fit))
  cc <- comp_of(t, NA_character_)
  for (l in td$des$random) cc[l] <- vc$vcov[vc$grp == paste0("g_", l)]
  cc[td$des$residual] <- stats::sigma(fit)^2
  # The tree with the records of the fit (in case B, the means of the nodes of
  # the lowest random level, taken as known).
  tp <- tree_posterior(td$des$P, td$des$Y[, 1], cc)
  hn <- henderson(fit, td$des)
  k <- match(paste(hn$level, hn$path), paste(tp$level, tp$path))
  rows[[length(rows) + 1L]] <- data.frame(
    trait = t, nodes = nrow(hn), max_est_diff = max(abs(tp$estimate[k] - hn$estimate)),
    max_var_rel_diff = max(abs(tp$variance[k] - hn$variance) / pmax(hn$variance, 1e-12)),
    stringsAsFactors = FALSE)
}
nd <- do.call(rbind, rows)
out <- c(out, "## 2. Estimates and conditional variances of the nodes", "",
         "tree_posterior() against lme4 with the same variances: the estimates of the paths (fixed effects plus the random effects of the node and its ancestors) and the prediction error variances of Henderson's mixed model equations (from the Cholesky factors of lme4). Nodes of the fixed and random levels.", "",
         "| Trait | Nodes | Max. difference of the estimates | Max. relative difference of the variances |",
         "|---|---|---|---|",
         sprintf("| %s | %d | %.2g | %.2g |", nd$trait, nd$nodes, nd$max_est_diff, nd$max_var_rel_diff), "")

# 3. Dense calculation ---------------------------------------------------------------
dense <- function(P, y, cc, low) {
  # Covariance of every node with every node (shared ancestors) and with the
  # observations. The observations of the fit (the means of the nodes of the
  # lowest random level, taken as known, or the records) hang from the level
  # above with the variance of that level (or from their taxon with the
  # variation between records). Fixed level and root: a prior variance large
  # against the data (1e4 times their variance), close to flat.
  s2 <- cc[model_levels]
  e2 <- cc[["within"]]
  if (is.na(e2)) {
    e2 <- s2[[low]]
    s2[low] <- 0
  }
  big <- 1e4 * max(c(s2[is.finite(s2)], e2, stats::var(y)))
  s2[is.infinite(s2)] <- big
  keys <- lapply(seq_along(model_levels), function(j) unique(P[, j]))
  nodes <- data.frame(level = rep(model_levels, lengths(keys)), path = unlist(keys), stringsAsFactors = FALSE)
  A_n <- matrix(NA_character_, nrow(nodes), length(model_levels))
  for (k in seq_len(nrow(nodes))) {
    j <- match(nodes$level[k], model_levels)
    A_n[k, seq_len(j)] <- P[match(nodes$path[k], P[, j]), seq_len(j)]
  }
  same <- function(a, b) !is.na(a) & !is.na(b) & a == b
  cov_paths <- function(A1, A2) {
    out <- matrix(big, nrow(A1), nrow(A2))
    for (j in seq_along(model_levels)) {
      if (s2[[j]] != 0) out <- out + s2[[j]] * outer(A1[, j], A2[, j], same)
    }
    out
  }
  Cnn <- cov_paths(A_n, A_n)
  Cny <- cov_paths(A_n, P)
  Cyy <- cov_paths(P, P) + diag(e2, length(y))
  R <- chol(Cyy)
  Sy <- backsolve(R, forwardsolve(t(R), y))
  Q <- forwardsolve(t(R), t(Cny))
  nodes$estimate <- as.vector(Cny %*% Sy)
  S <- Cnn - crossprod(Q)
  nodes$variance <- diag(S)
  # Weight of the parent (version 0.6.0): Cov(node, parent | y) / Var(parent | y).
  j <- match(nodes$level, model_levels)
  par <- ifelse(j > 1L, match(paste(model_levels[pmax(j - 1L, 1L)], A_n[cbind(seq_len(nrow(nodes)), pmax(j - 1L, 1L))]),
                               paste(nodes$level, nodes$path)), NA_integer_)
  nodes$b <- ifelse(is.na(par), NA_real_, S[cbind(seq_len(nrow(nodes)), par)] / diag(S)[par])
  nodes
}
rows <- list()
for (t in c("clutch_size_n", "egg_diameter_mm", "explosive_breeding", "trophic_group_karabin")) {
  td <- trait_data(t)
  for (k in seq_len(min(2, ncol(td$Y)))) {
    mod <- if (td$type %in% c("categorical", "fuzzy")) colnames(td$Y)[k] else NA_character_
    cc <- comp_of(t, mod)
    # The observations of the fit: records, or the means of the nodes of the
    # lowest random level, taken as known.
    y <- td$des$Y[, k]
    tp <- tree_posterior(td$des$P, y, cc)
    dn <- dense(td$des$P, y - mean(y), cc, td$des$lowest)
    dn$estimate <- dn$estimate + mean(y)
    # Nodes of the fixed and random levels above the lowest one (whose nodes
    # are their own observations).
    lv <- setdiff(intersect(model_levels, c(td$des$fixed, td$des$random)), td$des$lowest)
    keep <- dn$level %in% lv
    kk <- match(paste(dn$level, dn$path), paste(tp$level, tp$path))[keep]
    rows[[length(rows) + 1L]] <- data.frame(
      trait = t, modality = mod, records = length(y), nodes = sum(keep),
      max_est_diff = max(abs(tp$estimate[kk] - dn$estimate[keep])),
      max_var_diff = max(abs(tp$variance[kk] - dn$variance[keep]) / dn$variance[keep]),
      max_b_diff = max(abs(tp$b[kk] - dn$b[keep])[dn$level[keep] %in% td$des$random]), stringsAsFactors = FALSE)
  }
}
dd <- do.call(rbind, rows)
out <- c(out, "## 3. Dense calculation", "",
         "tree_posterior() against the conditional normal distribution of the nodes given the observations, computed with dense matrices and a Cholesky factor (fixed level and root with a prior variance 10^4 times that of the data, close to a flat prior), with the variances of `model_components.csv`. Nodes of the fixed and random levels above the lowest one; `b` (version 0.6.0, for the joint draws of simulate()), the covariance of a node of a random level with its parent over the variance of the parent, both given the observations.", "",
         "| Trait | Modality | Observations | Nodes | Max. difference of the estimates | Max. relative difference of the variances | Max. difference of b |",
         "|---|---|---|---|---|---|---|",
         sprintf("| %s | %s | %d | %d | %.2g | %.2g | %.2g |", dd$trait, ifelse(is.na(dd$modality), "", dd$modality),
                 dd$records, dd$nodes, dd$max_est_diff, dd$max_var_diff, dd$max_b_diff), "")
writeLines(out, "dev/validation/check_model.md", useBytes = TRUE)
cat(out, sep = "\n")

# Coverage of the prediction intervals: taxa left out one at a time
#
# For each trait, up to 100 taxa of the lowest level resolved by its data
# (species, or genera for the traits coded by genus) with records of their own
# are drawn at random; each in turn is left out of the tree (its records
# removed; the variance components of data-raw/derived/model_components.csv
# kept), and its value is predicted from its relatives as get_traits() does:
# the deepest node of its classification left with data, and
#   tau^2 = V_j + sum(s2 of the random levels below the node) + s2_within / n
# (the mean of its n records); for binary, categorical and fuzzy-coded traits
# (version 0.6.0), with the variances below the node scaled by its variance
# function, s2 * v(eta_j) / vmean, vmean from the full data as in
# build_reference.R (data-raw/model_helpers.R). Continuous traits: share of the left-out means
# inside the 95% interval, and mean and SD of z = (y - eta) / tau (0 and 1 if
# the variances are right). Binary, categorical and fuzzy-coded traits: Brier
# score of the predicted probabilities (summed over the modalities) and its
# skill against the mean of all the other records.
# Writes dev/validation/coverage_model.md and, for the vignette "validation",
# inst/extdata/validation/leave_one_out.csv.gz: one row per taxon left out,
# trait and category or modality, with its group and classification, the level
# of the node used (level), whether it could be estimated (bad), the
# prediction (eta) and its SD (tau) on the scale of the model, the mean of its
# own records (y) and that of all the other records (root). Run from the
# package root in a UTF-8 locale: Rscript dev/validation/coverage_model.R

source("data-raw/sources.R")
source("data-raw/model_helpers.R")
set.seed(20261210)
pr <- suppressWarnings(prepare_records())
nm <- pr$nm
rec <- pr$rec
vocab <- pr$vocab
mods <- pr$mods
comps <- utils::read.csv("data-raw/derived/model_components.csv", stringsAsFactors = FALSE, na.strings = "")
n_out <- as.integer(Sys.getenv("BTRETS_CV_N", "100"))

predict_left_out <- function(P, Y, real, comps_t, des, j_path, vms) {
  low <- des$lowest
  keep <- P[, low] != j_path
  rows_j <- which(!keep)
  lin_names <- real[rows_j[1], ]
  res <- vector("list", ncol(Y))
  joint <- ncol(Y) > 1L
  cks <- lapply(seq_len(ncol(Y)), function(k) {
    comps_t[if (!joint) is.na(comps_t$modality) else comps_t$modality %in% colnames(Y)[k], ]
  })
  ccs <- lapply(cks, function(ck) stats::setNames(ck$variance, ck$level)[c(model_levels, "within")])
  # Categories and modalities: estimates with the variances summed over them,
  # as build_reference.R does.
  est <- estimate_columns(P[keep, , drop = FALSE], Y[keep, , drop = FALSE], ccs, joint)
  for (k in seq_len(ncol(Y))) {
    mod <- colnames(Y)[k]
    ck <- cks[[k]]
    cc <- ccs[[k]]
    tp <- est[[k]]
    # Deepest real node of the classification of the taxon left with data,
    # above its own level.
    li <- match(low, model_levels)
    hit <- NA_integer_
    lev <- NA_character_
    for (l in rev(model_levels[seq_len(li - 1L)])) {
      if (!lin_names[[l]]) next
      w <- which(tp$level == l & tp$path == P[rows_j[1], l])
      if (length(w)) {
        hit <- w
        lev <- l
        break
      }
    }
    if (is.na(hit)) {
      hit <- which(tp$level == "root")
      lev <- "root"
    }
    below <- if (lev == "root") model_levels else model_levels[seq_along(model_levels) > match(lev, model_levels)]
    roles <- stats::setNames(ck$role, ck$level)
    bad <- any(roles[below] %in% c("none", "fixed")) || is.na(tp$estimate[hit])
    # Binary, categorical and fuzzy-coded traits: the variances below the node
    # scale with its variance function.
    rb <- below[roles[below] == "random"]
    vj <- if (is.null(vms)) 1 else vfun(min(max(tp$estimate[hit], 0), 1))
    unit <- function(l) if (is.null(vms)) 1 else vj / vms[[k]][[l]]
    s2 <- sum(vapply(rb, function(l) cc[[l]] * unit(l), numeric(1)))
    n <- length(rows_j)
    w2 <- if (des$within) cc[["within"]] * unit("within") / n else 0
    # The same variances at every probability (up to version 0.5.0).
    s2c <- sum(cc[rb])
    w2c <- if (des$within) cc[["within"]] / n else 0
    res[[k]] <- data.frame(modality = mod, level = lev, bad = bad, eta = tp$estimate[hit],
                           tau = sqrt(tp$variance[hit] + s2 + w2),
                           tau_constant = sqrt(tp$variance[hit] + s2c + w2c), y = mean(Y[rows_j, k]),
                           root = mean(Y[keep, k]), stringsAsFactors = FALSE)
  }
  do.call(rbind, res)
}

cont <- list()
cat_rows <- list()
for (t in vocab$trait) {
  v <- vocab[vocab$trait == t, ]
  r <- rec[rec$trait == t, ]
  ids <- unique(r$record_id)
  info <- nm[match(ids, nm$record_id), ]
  mp <- model_paths(info)
  P <- mp$paths
  m <- mods$modality[mods$trait == t][order(mods$position[mods$trait == t])]
  Y <- model_response(r, ids, v$trait_type, identical(v$mean, "geometric"), m)
  des <- model_design(P, Y)
  if (is.na(des$lowest) || des$role[[des$lowest]] != "random") next
  comps_t <- comps[comps$trait == t, ]
  low <- des$lowest
  # Means of the variance function, from the estimates of the full data.
  vms <- NULL
  if (v$trait_type != "continuous") {
    joint <- ncol(Y) > 1L
    ccs <- lapply(seq_len(ncol(Y)), function(k) {
      ck <- comps_t[if (!joint) is.na(comps_t$modality) else comps_t$modality %in% colnames(Y)[k], ]
      stats::setNames(ck$variance, ck$level)[c(model_levels, "within")]
    })
    vms <- lapply(estimate_columns(P, Y, ccs, joint), function(p) vfun_means(P, p, low))
  }
  real_low <- mp$real[, low]
  cand <- unique(P[real_low, low])
  pick <- if (length(cand) > n_out) sample(cand, n_out) else cand
  if (v$trait_type %in% c("categorical", "fuzzy") && length(pick) > 30L) pick <- pick[seq_len(30L)]
  for (j in pick) {
    p <- predict_left_out(P, Y, mp$real, comps_t, des, j, vms)
    rj <- which(P[, low] == j)[1]
    p$broad_group <- info$broad_group[rj]
    p$phylum <- mp$names[rj, "phylum"]
    p$class <- mp$names[rj, "class"]
    p$taxon <- mp$names[rj, low]
    p$trait <- t
    p$type <- v$trait_type
    p$scale <- if (identical(v$mean, "geometric")) "log10" else "linear"
    if (v$trait_type == "continuous") cont[[length(cont) + 1L]] <- p else cat_rows[[length(cat_rows) + 1L]] <- cbind(p, unit = j)
  }
}
cont <- do.call(rbind, cont)
cat_rows <- do.call(rbind, cat_rows)
saveRDS(list(cont = cont, cat_rows = cat_rows), file.path(tempdir(), "coverage_model.rds"))

# Results for the vignette "validation".
cols <- c("trait", "type", "scale", "broad_group", "phylum", "class", "taxon", "modality", "level",
          "bad", "eta", "tau", "tau_constant", "y", "root")
loo <- rbind(cont[cols], cat_rows[cols])
loo$modality[loo$type == "continuous" | loo$type == "binary"] <- NA_character_
loo$tau_constant[loo$type == "continuous"] <- NA_real_
for (v in c("eta", "tau", "tau_constant", "y", "root")) loo[[v]] <- signif(loo[[v]], 5)
dir.create("inst/extdata/validation", showWarnings = FALSE, recursive = TRUE)
con <- gzfile("inst/extdata/validation/leave_one_out.csv.gz", "w")
utils::write.csv(loo, con, row.names = FALSE, fileEncoding = "UTF-8")
close(con)

out <- c("# Coverage of the prediction intervals: taxa left out one at a time", "",
         sprintf("Run on %s by `dev/validation/coverage_model.R` (seed 20261210; up to %d taxa per trait, 30 for categorical and fuzzy-coded traits).",
                 format(Sys.Date()), n_out), "")
ok <- !cont$bad
cont$z <- (cont$y - cont$eta) / cont$tau
cov95 <- function(z) mean(abs(z) <= stats::qnorm(0.975))
out <- c(out, "## Continuous traits", "",
         sprintf("Taxa left out: %d, of which %d not estimable from their relatives (a level crossed without variance).",
                 nrow(cont), sum(!ok)),
         sprintf("All the estimable ones: %.1f%% inside the 95%% interval; z mean %.2f, SD %.2f.",
                 100 * cov95(cont$z[ok]), mean(cont$z[ok]), stats::sd(cont$z[ok])), "",
         "By level of the node used:", "", "| Level | Taxa | Inside the 95% interval | Mean z | SD of z |", "|---|---|---|---|---|")
for (l in c("genus", "family", "order", "class", "phylum", "kingdom", "root")) {
  s <- ok & cont$level == l
  if (!any(s)) next
  out <- c(out, sprintf("| %s | %d | %.1f%% | %.2f | %.2f |", l, sum(s), 100 * cov95(cont$z[s]), mean(cont$z[s]),
                        stats::sd(cont$z[s])))
}
out <- c(out, "", "By trait:", "", "| Trait | Scale | Taxa | Inside the 95% interval | Mean z | SD of z | Median SD of the prediction |",
         "|---|---|---|---|---|---|---|")
for (t in unique(cont$trait)) {
  s <- ok & cont$trait == t
  if (!any(s)) next
  out <- c(out, sprintf("| %s | %s | %d | %.1f%% | %.2f | %.2f | %.3g |", t, cont$scale[s][1], sum(s),
                        100 * cov95(cont$z[s]), mean(cont$z[s]), stats::sd(cont$z[s]), stats::median(cont$tau[s])))
}
ok2 <- !cat_rows$bad
cat_rows$key <- paste(cat_rows$trait, cat_rows$unit)
cb <- cat_rows[ok2, ]
cb$model <- (cb$y - pmin(pmax(cb$eta, 0), 1))^2
cb$mean <- (cb$y - cb$root)^2
b <- stats::aggregate(cbind(model, mean) ~ key + trait + type, data = cb, FUN = sum)
out <- c(out, "", "## Binary, categorical and fuzzy-coded traits", "",
         "Brier score of the predicted probabilities or affinities of the taxa left out (summed over the categories or modalities), against that of the mean of all the other records: skill = 1 - model / mean.", "",
         "| Type | Traits | Taxa | Brier (model) | Brier (mean of the records) | Skill |", "|---|---|---|---|---|---|")
for (ty in c("binary", "categorical", "fuzzy")) {
  s <- b$type == ty
  if (!any(s)) next
  out <- c(out, sprintf("| %s | %d | %d | %.3f | %.3f | %.2f |", ty, length(unique(b$trait[s])), sum(s),
                        mean(b$model[s]), mean(b$mean[s]), 1 - mean(b$model[s]) / mean(b$mean[s])))
}
# Calibration by predicted probability: the SDs scaled by the variance
# function (version 0.6.0) and the same variances at every probability.
nz <- cb[cb$tau > 0 & cb$tau_constant > 0, ]
nz$eta <- pmin(pmax(nz$eta, 0), 1)
nz$bin <- cut(nz$eta, c(-Inf, 0.05, 0.2, 0.4, 0.6, 0.8, 0.95, Inf),
              labels = c("< 0.05", "0.05-0.2", "0.2-0.4", "0.4-0.6", "0.6-0.8", "0.8-0.95", "> 0.95"))
in95 <- function(tau, s) mean(abs(nz$y[s] - nz$eta[s]) <= stats::qnorm(0.975) * tau[s])
sdz <- function(tau, s) stats::sd((nz$y[s] - nz$eta[s]) / tau[s])
out <- c(out, "", sprintf(paste("Values with an SD (%d; %d with an SD of 0, traits that vary only between higher",
                                "levels, left out), by predicted probability or affinity: share inside the 95%%",
                                "interval and SD of z, with the variances scaled by the variance function of the",
                                "node (version 0.6.0) and with the same variances at every probability (up to",
                                "0.5.0)."), nrow(nz), sum(cb$tau == 0)), "",
         "| Predicted | Values | Inside (scaled) | SD of z (scaled) | Inside (same variances) | SD of z (same variances) |",
         "|---|---|---|---|---|---|")
for (l in levels(nz$bin)) {
  s <- nz$bin == l
  out <- c(out, sprintf("| %s | %d | %.1f%% | %.2f | %.1f%% | %.2f |", l, sum(s), 100 * in95(nz$tau, s),
                        sdz(nz$tau, s), 100 * in95(nz$tau_constant, s), sdz(nz$tau_constant, s)))
}
writeLines(out, "dev/validation/coverage_model.md", useBytes = TRUE)
cat(out, sep = "\n")

# Hierarchical models of the traits (version 0.3.0): REML fit of the variance
# components and their export
#
# Reads the records of the sources and their taxa as build_reference.R does
# (data-raw/model_helpers.R, where the model is described) and writes, in
# data-raw/derived/:
#   model_components.csv  one row per trait, modality and level (kingdom to
#                         species, and "within", the variation between records
#                         of a taxon): role of the level ("random", "fixed",
#                         "none", "finer"), degrees of freedom (nodes added to
#                         the level above; for "within", records minus nodes of
#                         the lowest random level) and variance (Inf for the
#                         fixed level; NA for "within" when not estimated)
#   model_fits.csv        one row per trait and modality: records, lowest
#                         random level and its nodes, whether the variation
#                         between records is estimated, method ("reml_tree";
#                         "constant" for a modality with the same value in all
#                         records; "constant_within_fixed" when the records do
#                         not differ within the nodes of the fixed level), REML
#                         criterion (on the standardized response), random
#                         levels with variance 0, and notes
#   model_fit_log.md      summary
#
# The variances are fitted by REML (fit_components() of model_helpers.R): the
# restricted likelihood is computed exactly on the tree of the taxa and
# maximized with bobyqa (minqa) from three starts. It gives the same variances
# as lme4 (dev/validation/check_model.R), and it also fits the many categories
# and modalities whose records of a taxon never differ, where the residual of
# lme4 tends to 0 and its fit fails or stops at a bound.
#
# Packages: minqa (a dependency of lme4) and parallel (BTRETS_CORES cores,
# default 2). Run from the package root, after the scripts of the sources and
# data-raw/taxonomy_colxr.R, in a UTF-8 locale:
#   Rscript data-raw/fit_models.R

source("data-raw/sources.R")
source("data-raw/model_helpers.R")

out_dir <- "data-raw/derived"
cores <- as.integer(Sys.getenv("BTRETS_CORES", "2"))
pr <- prepare_records(out_dir)
nm <- pr$nm
rec <- pr$rec
vocab <- pr$vocab
mods <- pr$mods

fit_trait <- function(t) {
  v <- vocab[vocab$trait == t, ]
  r <- rec[rec$trait == t, ]
  if (!nrow(r)) return(NULL)
  ids <- unique(r$record_id)
  info <- nm[match(ids, nm$record_id), ]
  P <- model_paths(info)$paths
  m <- mods$modality[mods$trait == t][order(mods$position[mods$trait == t])]
  Y <- model_response(r, ids, v$trait_type, identical(v$mean, "geometric"), m)
  des <- model_design(P, Y)
  comps <- list()
  fits <- list()
  for (k in seq_len(ncol(Y))) {
    mod <- if (v$trait_type %in% c("categorical", "fuzzy")) colnames(Y)[k] else NA_character_
    f <- fit_components(des, P, Y[, k])
    role <- c(des$role, within = if (des$within) "random" else "none")
    df <- c(des$df, within = des$n_records - des$n_lowest)
    comps[[k]] <- data.frame(trait = t, modality = mod, level = c(model_levels, "within"),
                             role = unname(role[c(model_levels, "within")]),
                             df = as.integer(df[c(model_levels, "within")]),
                             variance = unname(f$comp[c(model_levels, "within")]), stringsAsFactors = FALSE)
    fits[[k]] <- data.frame(trait = t, modality = mod, n_records = des$n_records, lowest = des$lowest,
                            n_lowest = des$n_lowest, within = des$within, method = f$info$method,
                            reml = f$info$reml, at_zero = paste(f$info$at_zero, collapse = ";"),
                            notes = paste(f$info$notes, collapse = "; "), stringsAsFactors = FALSE)
  }
  list(components = do.call(rbind, comps), fits = do.call(rbind, fits))
}

t0 <- Sys.time()
res <- parallel::mclapply(vocab$trait, fit_trait, mc.cores = cores, mc.preschedule = FALSE)
bad <- vapply(res, function(x) inherits(x, "try-error"), logical(1))
if (any(bad)) stop("Fits failed for ", paste(vocab$trait[bad], collapse = ", "), ":\n",
                   paste(unlist(res[bad]), collapse = "\n"))
components <- do.call(rbind, lapply(res, `[[`, "components"))
fits <- do.call(rbind, lapply(res, `[[`, "fits"))
rownames(components) <- rownames(fits) <- NULL
elapsed <- as.numeric(difftime(Sys.time(), t0, units = "mins"))

fmt <- function(x) ifelse(is.na(x), NA_character_, ifelse(is.infinite(x), "Inf", formatC(signif(x, 10), format = "g", digits = 10)))
write_csv <- function(d, f) {
  d[] <- lapply(d, function(v) if (is.double(v)) fmt(v) else v)
  utils::write.csv(d, file.path(out_dir, f), row.names = FALSE, na = "", fileEncoding = "UTF-8")
}
write_csv(components, "model_components.csv")
write_csv(fits, "model_fits.csv")

# Log ------------------------------------------------------------------------------
lines <- c("# Hierarchical models of the traits", "",
           sprintf("Fitted by `data-raw/fit_models.R` on %s (%s, minqa %s), in %.1f minutes on %d cores.",
                   format(Sys.Date()), R.version.string, utils::packageVersion("minqa"), elapsed, cores), "",
           sprintf("- Models: %d (%d traits; categorical and fuzzy-coded traits, one per modality).",
                   nrow(fits), length(unique(fits$trait))),
           sprintf("- Methods: %s.", paste(sprintf("%s %d", names(table(fits$method)), table(fits$method)),
                                           collapse = ", ")),
           sprintf("- Models with a random level whose variance is estimated at 0: %d.", sum(nzchar(fits$at_zero))),
           sprintf("- Models with notes: %d.", sum(nzchar(fits$notes))), "")
if (any(nzchar(fits$notes))) {
  lines <- c(lines, "Notes:", "",
             sprintf("- %s%s: %s", fits$trait, ifelse(is.na(fits$modality), "", paste0(" ", fits$modality)),
                     fits$notes)[nzchar(fits$notes)], "")
}
lines <- c(lines, "## Roles of the levels by trait", "",
           "Random (r), fixed (F), none (-) or finer than the data (.); degrees of freedom in parentheses; `within`: variation between records of a taxon (r: estimated).", "",
           "| Trait | Kingdom | Phylum | Class | Order | Family | Genus | Species | Within | Records |",
           "|---|---|---|---|---|---|---|---|---|---|")
first <- components[!duplicated(paste(components$trait, components$level)), ]
code <- c(random = "r", fixed = "F", none = "-", finer = ".")
for (t in unique(first$trait)) {
  d <- first[first$trait == t, ]
  d <- d[match(c(model_levels, "within"), d$level), ]
  lines <- c(lines, sprintf("| %s | %s | %d |", t, paste(sprintf("%s (%d)", code[d$role], d$df), collapse = " | "),
                            fits$n_records[match(t, fits$trait)]))
}
lines <- c(lines, "", "## Variance components (continuous and binary traits)", "",
           "Variances on the scale of the model (log10 for traits averaged with geometric means). Fixed: Inf.", "",
           "| Trait | Kingdom | Phylum | Class | Order | Family | Genus | Species | Within |",
           "|---|---|---|---|---|---|---|---|---|")
single <- components[is.na(components$modality), ]
for (t in unique(single$trait)) {
  d <- single[single$trait == t, ]
  d <- d[match(c(model_levels, "within"), d$level), ]
  val <- ifelse(d$role %in% c("random"), formatC(d$variance, format = "g", digits = 3),
                ifelse(d$role == "fixed", "F", ""))
  lines <- c(lines, sprintf("| %s | %s |", t, paste(val, collapse = " | ")))
}
writeLines(lines, file.path(out_dir, "model_fit_log.md"), useBytes = TRUE)
cat(sprintf("fit_models.R: %d models of %d traits in %.1f minutes\n", nrow(fits), length(unique(fits$trait)), elapsed))

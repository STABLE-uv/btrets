# Reference tables of btrets: R/sysdata.rda (object `ref_tables`)
#
# From the records of the sources (data-raw/derived/records_*.csv and
# names_*.csv), their taxa in the COL XR (data-raw/derived/taxa_colxr.csv), the
# vocabulary (data-raw/vocabulary.csv, data-raw/modalities.csv), the source
# registry (data-raw/sources.csv) and the variance components of the
# hierarchical models of the traits (data-raw/derived/model_components.csv and
# model_fits.csv, from data-raw/fit_models.R; the model is described in
# data-raw/model_helpers.R), builds:
#   * nodes: the nodes of the taxonomy with data for each trait, from the
#     kingdom down to the lowest level with random intercepts of the trait
#     (below it the data do not resolve the taxa: a trait coded by genus has no
#     species nodes), and a root ("all") per trait; for each, `value` (the
#     estimate of the model for the node; the nodes of that lowest level keep
#     the mean of their own records; back on the scale of the trait:
#     10^estimate for the traits averaged with geometric means, whose model is
#     on the log10 scale; the estimate for the others; NA for categorical and
#     fuzzy-coded traits, whose values are in node_values), `pev` (the
#     conditional variance of the estimate, on the scale of the model),
#     `estimable` (FALSE above the level with fixed intercepts, where the model
#     gives no estimate), `n_records` (records below the node), `resolution`,
#     `sources` and, version 0.6.0, `b` (the weight of the estimate of its
#     nearest kept ancestor in its own, for the joint draws of simulate(): 0
#     at the fixed level and for the nodes that keep the mean of their own
#     records) and `vfun` (binary traits: the variance function of the node at
#     its estimate, p (1 - p), which scales the variances of the levels below
#     it in the predictions; see data-raw/model_helpers.R);
#   * node_values: for categorical and fuzzy-coded traits, the estimate and
#     conditional variance of each modality of each node (rows with estimate 0
#     and variance 0 are left out: an observed 0 taken as known); the
#     estimates of all the modalities of a trait use the weights of the
#     variances summed over its modalities, so that they sum to 1 at every
#     node, and the variances are those of the model of each modality; with
#     `vfun`, the variance function of each modality of the node (version
#     0.6.0);
#   * components: the variance components of each model, by level (role,
#     degrees of freedom and variance), from model_components.csv, and, for
#     binary, categorical and fuzzy-coded traits (version 0.6.0), `vmean`:
#     the mean of the variance function over the parents of the nodes of each
#     random level (for "within", over the taxa of the records), by which it is
#     divided to scale the variances of the levels below a node;
#   * records, record_taxa, traits, modalities, sources and info, as before.
# The estimates and variances are computed by tree_posterior() (exact: the
# same as the BLUPs of lme4 and Henderson's prediction error variances,
# dev/validation/check_model.R).
# Writes data-raw/derived/build_reference_log.md.
#
# Sources whose records cannot be redistributed are left out unless
# BTRETS_INCLUDE_PENDING = "true" (a build that is not distributed); see
# data-raw/sources.R and data-raw/check_permissions.R.
#
# Run from the package root after the scripts of the sources,
# data-raw/taxonomy_colxr.R and data-raw/fit_models.R, in a UTF-8 locale:
#   Rscript data-raw/build_reference.R

source("data-raw/sources.R")
source("data-raw/model_helpers.R")

out_dir <- "data-raw/derived"
version <- unname(read.dcf("DESCRIPTION", fields = "Version")[1, 1])
log_lines <- c("# Reference tables of btrets", "",
               paste0("Built by `data-raw/build_reference.R` on ", format(Sys.Date()), " (",
                      R.version.string, "), version ", version, "."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

pr <- prepare_records(out_dir)
log_lines <- c(log_lines, pr$log)
nm <- pr$nm
rec <- pr$rec
vocab <- pr$vocab
mods <- pr$mods
reg <- pr$reg
used <- pr$used
if (anyNA(nm$kingdom)) stop("Records without a kingdom: ", paste(nm$original_name[is.na(nm$kingdom)], collapse = ", "))

read_model <- function(f) {
  d <- utils::read.csv(file.path(out_dir, f), stringsAsFactors = FALSE, na.strings = "", encoding = "UTF-8")
  d$modality[is.na(d$modality)] <- NA_character_
  d
}
comps <- read_model("model_components.csv")
fits <- read_model("model_fits.csv")
comps$variance <- as.numeric(comps$variance)

join_set <- function(x, order = NULL) {
  v <- unique(unlist(strsplit(x[!is.na(x)], ";", fixed = TRUE)))
  if (!is.null(order)) v <- v[order(match(v, order))] else v <- sort(v)
  paste(v, collapse = ";")
}
last_token <- function(p) sub("^.*\\|", "", p)
real_path <- function(p) {
  vapply(strsplit(p, "|", fixed = TRUE), function(v) paste(v[!startsWith(v, "~")], collapse = "|"), "")
}

nodes_all <- list()
values_all <- list()
vmeans <- list()
within_df <- integer()
traits_extra <- list()
for (t in vocab$trait) {
  v <- vocab[vocab$trait == t, ]
  type <- v$trait_type
  geometric <- identical(v$mean, "geometric")
  r <- rec[rec$trait == t, ]
  if (!nrow(r)) next
  ids <- unique(r$record_id)
  info <- nm[match(ids, nm$record_id), ]
  P <- model_paths(info)$paths
  m <- mods$modality[mods$trait == t][order(mods$position[mods$trait == t])]
  Y <- model_response(r, ids, type, geometric, m)
  des <- model_design(P, Y)
  # The models must be those of these data.
  ft <- fits[fits$trait == t, ]
  ct <- comps[comps$trait == t, ]
  ok <- nrow(ft) == ncol(Y) && all(ft$n_records == des$n_records) && all(ft$within == des$within) &&
    all(ft$n_lowest == des$n_lowest) && identical(sort(unique(ct$level)), sort(c(model_levels, "within")))
  if (ok) {
    first <- ct[seq_len(length(model_levels) + 1L), ]
    ok <- all(first$role[match(model_levels, first$level)] == des$role) &&
      all(first$df[match(model_levels, first$level)] == des$df)
  }
  if (!ok) stop("The models of ", t, " are not those of the data: run data-raw/fit_models.R")
  # Nodes kept: from the kingdom down to the lowest random (or fixed) level.
  keep_lv <- if (is.na(des$lowest)) model_levels else model_levels[seq_len(match(des$lowest, model_levels))]
  joint <- type %in% c("categorical", "fuzzy")
  hetero <- type != "continuous"
  comp_k <- lapply(seq_len(ncol(Y)), function(k) {
    mk <- if (joint) colnames(Y)[k] else NA_character_
    ck <- ct[if (is.na(mk)) is.na(ct$modality) else ct$modality %in% mk, ]
    stats::setNames(ck$variance, ck$level)[c(model_levels, "within")]
  })
  # Estimates (estimate_columns()): categories and modalities with the same
  # weights, those of their variances summed, so that the estimates of a node
  # sum to 1 as the records do; the conditional variances are those of the
  # model of each column.
  post <- estimate_columns(P, Y, comp_k, joint)
  # Binary, categorical and fuzzy-coded traits (version 0.6.0): the variance
  # function of each node at its estimate (for the nodes that keep the mean of
  # their own records, at the estimate of the model), and its means by level,
  # which scale the variances of the levels below a node in the predictions.
  vfun_k <- if (hetero) lapply(post, function(p) vfun(pmin(pmax(p$estimate, 0), 1))) else NULL
  vm_k <- if (hetero) lapply(post, function(p) vfun_means(P, p, des$lowest)) else NULL
  if (hetero) {
    vmeans[[t]] <- do.call(rbind, lapply(seq_len(ncol(Y)), function(k) {
      data.frame(trait = t, modality = if (joint) colnames(Y)[k] else NA_character_,
                 level = names(vm_k[[k]]), vmean = unname(vm_k[[k]]), stringsAsFactors = FALSE)
    }))
  }
  for (k in seq_len(ncol(Y))) {
    comp <- comp_k[[k]]
    # The nodes of the lowest random level keep the mean of their own records,
    # with the variance of that mean (records taken as known: 0), and are not
    # drawn with their ancestors (b = 0).
    if (!is.na(des$lowest)) {
      w <- which(post[[k]]$level == des$lowest)
      g <- match(P[, des$lowest], post[[k]]$path[w])
      n_own <- tabulate(g, nbins = length(w))
      post[[k]]$estimate[w] <- as.numeric(rowsum(Y[, k], g, reorder = TRUE)) / n_own
      scale_w <- if (hetero && des$within) vfun_k[[k]][w] / vm_k[[k]][["within"]] else 1
      post[[k]]$variance[w] <- if (des$within) comp[["within"]] * scale_w / n_own else 0
      post[[k]]$b[w] <- 0
    }
  }
  base <- post[[1L]]
  keep <- base$level == "root" | (base$level %in% keep_lv & !startsWith(last_token(base$path), "~"))
  kp <- kept_parent_weights(base, keep)
  nd <- base[keep, c("level", "path", "n_records")]
  nd$b <- kp$b[keep]
  nd$name <- ifelse(nd$level == "root", "all", last_token(nd$path))
  nd$kingdom <- ifelse(nd$level == "root", NA_character_, sub("\\|.*$", "", nd$path))
  # Resolution and sources of the records below each node.
  res <- character(nrow(nd))
  src <- character(nrow(nd))
  for (j in seq_along(model_levels)) {
    w <- which(nd$level == model_levels[j])
    if (!length(w)) next
    g <- match(P[, j], nd$path[w])
    hit <- !is.na(g)
    res[w] <- vapply(split(info$resolution[hit], factor(g[hit], levels = seq_along(w))), join_set, "",
                     order = resolution_order)
    src[w] <- vapply(split(info$source_id[hit], factor(g[hit], levels = seq_along(w))), join_set, "")
  }
  root <- nd$level == "root"
  res[root] <- join_set(info$resolution, order = resolution_order)
  src[root] <- join_set(info$source_id)
  nd$resolution <- res
  nd$sources <- src
  nd$trait <- t
  nd$node_id <- paste(t, nd$level, nd$name, ifelse(is.na(nd$kingdom), "", nd$kingdom), sep = "|")
  if (anyDuplicated(nd$node_id)) {
    stop("Duplicated nodes for ", t, ": ", paste(utils::head(nd$node_id[duplicated(nd$node_id)]), collapse = ", "))
  }
  rows <- which(keep)
  est <- vapply(post, function(p) p$estimate[rows], numeric(length(rows)))
  pev <- vapply(post, function(p) p$variance[rows], numeric(length(rows)))
  est <- matrix(est, nrow = length(rows))
  pev <- matrix(pev, nrow = length(rows))
  nd$estimable <- !is.na(est[, 1L])
  if (type %in% c("continuous", "binary")) {
    # Estimates are weighted means of the records: rounding aside, a
    # probability stays within 0 and 1, and a value on the linear scale (ratios,
    # counts) at 0 or above.
    v <- est[, 1L]
    if (type == "binary") v <- pmin(pmax(v, 0), 1) else if (!geometric) v <- pmax(v, 0)
    nd$value <- if (geometric) 10^v else v
    nd$pev <- pev[, 1L]
    nd$vfun <- if (hetero) vfun_k[[1L]][rows] else NA_real_
  } else {
    nd$vfun <- NA_real_
    nd$value <- NA_real_
    nd$pev <- NA_real_
    est[abs(est) < 1e-12] <- 0
    est <- pmin(pmax(est, 0), 1)
    z <- which(nd$estimable[row(est)] & !(est == 0 & pev == 0), arr.ind = FALSE)
    rr <- (z - 1L) %% nrow(est) + 1L
    cc <- (z - 1L) %/% nrow(est) + 1L
    vfm <- matrix(unlist(lapply(vfun_k, function(x) x[rows])), nrow = length(rows))
    values_all[[t]] <- data.frame(node_id = nd$node_id[rr], modality = colnames(Y)[cc], value = est[z],
                                  pev = pev[z], vfun = vfm[z], stringsAsFactors = FALSE)
  }
  if (des$within) within_df[t] <- des$n_records - des$n_lowest
  traits_extra[[t]] <- data.frame(trait = t, scale = if (geometric) "log10" else "linear",
                                  lowest_level = if (is.na(des$lowest)) NA_character_ else des$lowest,
                                  within_taxon = des$within, n_records = des$n_records, stringsAsFactors = FALSE)
  nodes_all[[t]] <- nd
}

node_levels_all <- c("species", "genus", "family", "order", "class", "phylum", "kingdom", "root")
nodes <- do.call(rbind, nodes_all)
nodes$path <- ifelse(nodes$level == "root", "", real_path(nodes$path))
# simulate() finds the parent of a node by its path: one node per trait and path.
if (anyDuplicated(paste(nodes$trait, nodes$path))) stop("Nodes of a trait with the same path")
nodes <- nodes[c("node_id", "trait", "level", "name", "kingdom", "path", "value", "pev", "b", "vfun",
                 "estimable", "n_records", "resolution", "sources")]
nodes <- nodes[order(match(nodes$trait, vocab$trait), match(nodes$level, node_levels_all), nodes$path,
                     method = "radix"), ]
nodes$n_records <- as.integer(nodes$n_records)
nodes$pev <- signif(nodes$pev, 8)
nodes$b <- signif(nodes$b, 6)
nodes$vfun <- signif(nodes$vfun, 6)
rownames(nodes) <- NULL
node_values <- do.call(rbind, values_all)
node_values <- node_values[order(match(node_values$node_id, nodes$node_id),
                                 match(paste(sub("\\|.*$", "", node_values$node_id), node_values$modality),
                                       paste(mods$trait, mods$modality)), method = "radix"), ]
node_values$pev <- signif(node_values$pev, 8)
node_values$vfun <- signif(node_values$vfun, 6)
rownames(node_values) <- NULL

say("## Nodes")
say("")
say("Nodes with data by level (down to the lowest level with random intercepts of each trait; the roles of the levels are in `model_fit_log.md`).")
say("")
say("| Trait | Species | Genera | Families | Orders | Classes | Phyla | Kingdoms | Not estimable |")
say("|---|---|---|---|---|---|---|---|---|")
for (t in vocab$trait) {
  d <- nodes[nodes$trait == t, ]
  n <- table(factor(d$level, levels = node_levels_all[1:7]))
  say("| %s | %s | %d |", t, paste(as.integer(n), collapse = " | "), sum(!d$estimable))
}
say("")
say("Traits whose variation between records of a taxon is estimated (records that repeat a taxon: at least %d, and at least %d%% of the taxa of the lowest level): %s.",
    min_within_df, round(100 * min_within_share), paste(sprintf("%s (%d)", names(within_df), within_df), collapse = ", "))
say("")

# Harmonised records (fuzzy affinities divided by their sum).
fz <- rec$trait %in% vocab$trait[vocab$trait_type == "fuzzy"]
s <- stats::ave(rec$value, rec$record_id, rec$trait, FUN = sum)
rec$value[fz] <- rec$value[fz] / s[fz]
records <- rec[order(match(rec$record_id, nm$record_id), match(rec$trait, vocab$trait),
                     match(paste(rec$trait, rec$modality), paste(mods$trait, mods$modality)),
                     method = "radix"), ]
rownames(records) <- NULL
record_taxa <- nm[c("record_id", "source_id", "broad_group", "original_name", "query", "col_id", "col_name",
                    "level", rank_cols, "resolution", "match_type", "taxonomy_note")]
names(record_taxa)[names(record_taxa) == "taxonomy_note"] <- "note"
rownames(record_taxa) <- NULL

n_sp <- tapply(nodes$level == "species", nodes$trait, sum)
n_ge <- tapply(nodes$level == "genus", nodes$trait, sum)
traits <- vocab[vocab$trait %in% nodes$trait, ]
extra <- do.call(rbind, traits_extra)
traits <- cbind(traits, extra[match(traits$trait, extra$trait), c("scale", "lowest_level", "within_taxon", "n_records")])
traits$n_species <- as.integer(n_sp[traits$trait])
traits$n_genera <- as.integer(n_ge[traits$trait])
rownames(traits) <- NULL
modalities <- mods[mods$trait %in% traits$trait, c("trait", "modality", "label", "position")]
rownames(modalities) <- NULL
components <- comps[comps$trait %in% traits$trait, c("trait", "modality", "level", "role", "df", "variance")]
# Means of the variance function (version 0.6.0): binary, categorical and
# fuzzy-coded traits, random levels only.
vm <- do.call(rbind, vmeans)
components$vmean <- vm$vmean[match(paste(components$trait, components$modality, components$level),
                                   paste(vm$trait, vm$modality, vm$level))]
components$vmean[components$role != "random"] <- NA_real_
components$vmean <- signif(components$vmean, 8)
components <- components[order(match(components$trait, traits$trait),
                               match(paste(components$trait, components$modality), paste(mods$trait, mods$modality)),
                               match(components$level, c(model_levels, "within")), method = "radix"), ]
components$df <- as.integer(components$df)
rownames(components) <- NULL
sources <- reg[reg$source_id %in% used, c("source_id", "citation", "doi", "licence")]
rownames(sources) <- NULL

ref_tables <- list(
  traits = traits, modalities = modalities, nodes = nodes, node_values = node_values,
  components = components, records = records, record_taxa = record_taxa, sources = sources,
  info = list(data_version = version, built_on = format(Sys.Date()),
              col_release = paste(unique(stats::na.omit(nm$col_release)), collapse = ", "),
              r_version = paste(R.version$major, R.version$minor, sep = "."))
)
save(ref_tables, file = "R/sysdata.rda", compress = "xz", version = 2)
writeLines(log_lines, file.path(out_dir, "build_reference_log.md"), useBytes = TRUE)
cat(sprintf("build_reference.R: %d nodes, %d modality values, %d records; R/sysdata.rda %.0f kB\n",
            nrow(nodes), nrow(node_values), length(unique(records$record_id)),
            file.size("R/sysdata.rda") / 1024))

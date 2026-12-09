# Reference tables of btrets: R/sysdata.rda (object `ref_tables`)
#
# From the records of the sources (data-raw/derived/records_*.csv and
# names_*.csv), their taxa in the COL XR (data-raw/derived/taxa_colxr.csv), the
# vocabulary (data-raw/vocabulary.csv, data-raw/modalities.csv) and the source
# registry (data-raw/sources.csv), builds the nodes of the taxonomy with their
# trait values:
#   * a species node is the mean of its records (varieties and forms are
#     records of their species);
#   * a node of a higher rank is the mean of its children with data (the nodes
#     of the next rank below it in the classification), each child with the
#     same weight; when no child has data, the mean of the records identified
#     at that rank (such as "Genus sp.");
#   * means: geometric for continuous traits (on the log scale), arithmetic for
#     binary traits (a proportion), for categorical traits (the share of each
#     category) and for fuzzy-coded traits (affinities divided by their sum in
#     each record, so that every profile sums to 1).
# Writes data-raw/derived/build_reference_log.md.
#
# Sources whose records cannot be redistributed are left out unless
# BTRETS_INCLUDE_PENDING = "true" (a build that is not distributed); see
# data-raw/sources.R and data-raw/check_permissions.R.
#
# Run from the package root after the scripts of the sources and
# data-raw/taxonomy_colxr.R, in a UTF-8 locale:
#   Rscript data-raw/build_reference.R

source("data-raw/sources.R")

out_dir <- "data-raw/derived"
level_order <- c("species", "genus", "family", "order", "class", "phylum")
rank_cols <- c("kingdom", "phylum", "class", "order", "family", "genus", "species")
resolution_order <- c("species", "genus", "family", "order", "class", "phylum", "unknown")
version <- unname(read.dcf("DESCRIPTION", fields = "Version")[1, 1])
log_lines <- c("# Reference tables of btrets", "",
               paste0("Built by `data-raw/build_reference.R` on ", format(Sys.Date()), " (",
                      R.version.string, "), version ", version, "."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

reg <- read_sources()
vocab <- utils::read.csv("data-raw/vocabulary.csv", stringsAsFactors = FALSE)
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

# A species of a source whose name the COL XR does not accept is placed in its
# genus by standardize_taxa(); it stays here a species of that genus, under the
# name of the source, so that its values count as one more species of the
# genus (not as a record of the genus as a whole, used only for genera without
# species with data).
# Records identified with "cf." or "aff." before an epithet are treated in the
# same way (their name in the source is in `species_unplaced`).
unplaced <- nm$match_type == "higher_rank" & nm$level == "species" & !is.na(nm$genus)
nm$species_unplaced[unplaced] <- nm$query[unplaced]
unplaced <- !is.na(nm$species_unplaced) & is.na(nm$species) & !is.na(nm$genus)
nm$species[unplaced] <- nm$species_unplaced[unplaced]

# Records whose name is not in the COL XR are left out: their place in the
# taxonomy is unknown. So are those whose taxon in the COL XR is in another
# phylum than the one given by the source: a homonym (the nematode Plectus is
# matched to a synonym of a beetle genus); they are listed for a check by hand.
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
lowest <- function(d) {
  lv <- rep(NA_character_, nrow(d))
  for (r in level_order) lv[is.na(lv) & !is.na(d[[r]])] <- r
  lv
}
nm$level <- lowest(nm)
if (anyNA(nm$level)) stop("Records without any rank below the kingdom: ",
                          paste(nm$original_name[is.na(nm$level)], collapse = ", "))
tab <- table(factor(nm$level, levels = level_order))
say("- By rank of their taxon in the COL XR: %s", paste(sprintf("%s %d", names(tab), as.integer(tab))[tab > 0],
                                                        collapse = ", "))
say("- Species kept as species of their genus under the name of the source (name not accepted by the COL XR, or identified with cf. or aff.): %d (%s)",
    sum(unplaced[!out]), paste(nm$original_name[unplaced[!out]], collapse = "; "))
say("")

# Parent of a unit (record or node) at level `lv`: the next rank above with a
# name, as "level|name|kingdom".
node_key <- function(level, name, kingdom) paste(level, name, kingdom, sep = "|")
parent_of <- function(lin, lv) {
  out <- rep(NA_character_, nrow(lin))
  plev <- rep(NA_character_, nrow(lin))
  for (k in seq_len(nrow(lin))) {
    above <- level_order[match(lv[k], level_order) + seq_len(length(level_order) - match(lv[k], level_order))]
    for (a in above) {
      if (!is.na(lin[[a]][k])) {
        out[k] <- node_key(a, lin[[a]][k], lin$kingdom[k])
        plev[k] <- a
        break
      }
    }
  }
  list(key = out, level = plev)
}
join_set <- function(x, order = NULL) {
  v <- unique(unlist(strsplit(x[!is.na(x)], ";", fixed = TRUE)))
  if (!is.null(order)) v <- v[order(match(v, order))] else v <- sort(v)
  paste(v, collapse = ";")
}

nodes_all <- list()
values_all <- list()
for (t in vocab$trait) {
  type <- vocab$trait_type[vocab$trait == t]
  r <- rec[rec$trait == t, ]
  if (!nrow(r)) next
  m <- mods[mods$trait == t, ]
  ids <- unique(r$record_id)
  # Matrix of record values: one column (continuous: ln value; binary: 0/1) or
  # one per modality (categorical: indicator; fuzzy: affinities / sum).
  if (type %in% c("continuous", "binary")) {
    M <- matrix(r$value[match(ids, r$record_id)], ncol = 1L)
    if (type == "continuous") M <- log(M)
  } else {
    M <- matrix(0, nrow = length(ids), ncol = nrow(m), dimnames = list(NULL, m$modality))
    M[cbind(match(r$record_id, ids), match(r$modality, m$modality))] <- r$value
    if (type == "fuzzy") M <- M / rowSums(M)
  }
  info <- nm[match(ids, nm$record_id), ]
  # Units of the current level: start with the records.
  unit <- data.frame(key = node_key(info$level, ifelse(info$level == "species", info$species,
                                                       info[cbind(seq_len(nrow(info)),
                                                                  match(info$level, names(info)))]),
                                    info$kingdom),
                     level = info$level, stringsAsFactors = FALSE)
  unit$resolution <- info$resolution
  unit$sources <- info$source_id
  lin <- info[rank_cols]
  nodes <- list()
  vals <- list()
  for (L in level_order) {
    # Nodes of level L: from their children (nodes of lower levels whose parent
    # is at L), or, if a node has none, from its own records.
    child_nodes <- if (length(nodes)) do.call(rbind, nodes) else NULL
    from_children <- character()
    groups <- list()
    if (!is.null(child_nodes)) {
      ch <- child_nodes[child_nodes$parent_level %in% L, ]
      if (nrow(ch)) {
        from_children <- unique(ch$parent)
        cv <- do.call(rbind, vals)[match(ch$key, do.call(rbind, nodes)$key), , drop = FALSE]
        groups$children <- list(key = ch$parent, M = cv, sd_input = cv, res = ch$resolution,
                                src = ch$sources, lin = ch[rank_cols])
      }
    }
    own <- which(unit$level == L & !unit$key %in% from_children)
    if (length(own)) {
      groups$records <- list(key = unit$key[own], M = M[own, , drop = FALSE], res = unit$resolution[own],
                             src = unit$sources[own], lin = lin[own, , drop = FALSE])
    }
    for (g in groups) {
      keys <- unique(g$key)
      k <- match(g$key, keys)
      n <- tabulate(k, nbins = length(keys))
      mean_M <- rowsum(g$M, k, reorder = TRUE) / n
      sdl <- rep(NA_real_, length(keys))
      if (type == "continuous") {
        l10 <- g$M[, 1] / log(10)
        s <- tapply(l10, k, function(v) if (length(v) > 1L) stats::sd(v) else NA_real_)
        sdl <- as.numeric(s[as.character(seq_along(keys))])
      }
      first <- match(seq_along(keys), k)
      nl <- g$lin[first, , drop = FALSE]
      # Ranks below level L are not part of the node.
      below <- rank_cols[match(rank_cols, rank_cols) > match(L, rank_cols)]
      nl[below] <- NA_character_
      if (L == "species") nl$species <- sub("^species\\|(.*)\\|[^|]*$", "\\1", keys)
      pa <- parent_of(nl, rep(L, length(keys)))
      nd <- data.frame(key = keys, level = L, n_values = n, sd_log10 = sdl,
                       resolution = vapply(split(g$res, k), join_set, "", order = resolution_order),
                       sources = vapply(split(g$src, k), join_set, ""),
                       parent = pa$key, parent_level = pa$level, nl, stringsAsFactors = FALSE)
      nodes[[length(nodes) + 1L]] <- nd
      vals[[length(vals) + 1L]] <- mean_M
    }
  }
  nd <- do.call(rbind, nodes)
  vv <- do.call(rbind, vals)
  if (anyDuplicated(nd$key)) stop("Duplicated nodes for ", t, ": ", paste(head(nd$key[duplicated(nd$key)]), collapse = ", "))
  nd$trait <- t
  nd$name <- sub("^[^|]*\\|(.*)\\|[^|]*$", "\\1", nd$key)
  nd$value <- if (type == "continuous") exp(vv[, 1]) else if (type == "binary") vv[, 1] else NA_real_
  nd$node_id <- paste(t, nd$key, sep = "|")
  nodes_all[[t]] <- nd
  if (type %in% c("categorical", "fuzzy")) {
    nz <- which(vv > 0, arr.ind = TRUE)
    values_all[[t]] <- data.frame(node_id = nd$node_id[nz[, 1]], modality = colnames(vv)[nz[, 2]],
                                  value = vv[nz], stringsAsFactors = FALSE)
  }
}

nodes <- do.call(rbind, nodes_all)
nodes$path <- apply(nodes[rank_cols], 1, function(v) paste(v[!is.na(v)], collapse = "|"))
nodes <- nodes[c("node_id", "trait", "level", "name", "kingdom", "path", "value", "n_values", "sd_log10",
                 "resolution", "sources")]
nodes <- nodes[order(match(nodes$trait, vocab$trait), match(nodes$level, level_order), nodes$path,
                     method = "radix"), ]
rownames(nodes) <- NULL
node_values <- do.call(rbind, values_all)
node_values <- node_values[order(match(node_values$node_id, nodes$node_id),
                                 match(paste(sub("\\|.*$", "", node_values$node_id), node_values$modality),
                                       paste(mods$trait, mods$modality)), method = "radix"), ]
rownames(node_values) <- NULL

say("## Nodes")
say("")
say("| Trait | Species | Genera | Families | Orders | Classes | Phyla |")
say("|---|---|---|---|---|---|---|")
for (t in vocab$trait) {
  n <- table(factor(nodes$level[nodes$trait == t], levels = level_order))
  say("| %s | %s |", t, paste(as.integer(n), collapse = " | "))
}
say("")

# Harmonised records (fuzzy affinities divided by their sum).
fz <- rec$trait %in% vocab$trait[vocab$trait_type == "fuzzy"]
s <- stats::ave(rec$value, rec$record_id, rec$trait, FUN = sum)
rec$value[fz] <- rec$value[fz] / s[fz]
records <- rec[order(match(rec$record_id, nm$record_id), match(rec$trait, vocab$trait),
                     match(paste(rec$trait, rec$modality), paste(mods$trait, mods$modality)),
                     method = "radix"), ]
rownames(records) <- NULL
record_taxa <- nm[c("record_id", "source_id", "original_name", "query", "col_id", "col_name", "level",
                    rank_cols, "resolution", "match_type", "taxonomy_note")]
names(record_taxa)[names(record_taxa) == "taxonomy_note"] <- "note"
rownames(record_taxa) <- NULL

n_sp <- tapply(nodes$level == "species", nodes$trait, sum)
n_ge <- tapply(nodes$level == "genus", nodes$trait, sum)
traits <- vocab[vocab$trait %in% nodes$trait, ]
traits$n_species <- as.integer(n_sp[traits$trait])
traits$n_genera <- as.integer(n_ge[traits$trait])
rownames(traits) <- NULL
modalities <- mods[mods$trait %in% traits$trait, c("trait", "modality", "label", "position")]
rownames(modalities) <- NULL
sources <- reg[reg$source_id %in% used, c("source_id", "citation", "doi", "licence")]
rownames(sources) <- NULL

ref_tables <- list(
  traits = traits, modalities = modalities, nodes = nodes, node_values = node_values,
  records = records, record_taxa = record_taxa, sources = sources,
  info = list(data_version = version, built_on = format(Sys.Date()),
              col_release = paste(unique(stats::na.omit(nm$col_release)), collapse = ", "),
              r_version = paste(R.version$major, R.version$minor, sep = "."))
)
save(ref_tables, file = "R/sysdata.rda", compress = "xz", version = 2)
writeLines(log_lines, file.path(out_dir, "build_reference_log.md"), useBytes = TRUE)
cat(sprintf("build_reference.R: %d nodes, %d modality values, %d records; R/sysdata.rda %.0f kB\n",
            nrow(nodes), nrow(node_values), length(unique(records$record_id)),
            file.size("R/sysdata.rda") / 1024))

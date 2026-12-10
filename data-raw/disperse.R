# Records of DISPERSE, the dispersal traits of European aquatic
# macroinvertebrates (Sarremejane et al. 2020)
#
# Builds, in data-raw/derived, records_sarremejane_2020.csv,
# names_sarremejane_2020.csv and disperse_log.md (see data-raw/source_helpers.R)
# from the original file (figshare 10.6084/m9.figshare.12417251.v1, CC0), read
# from the folder of BTRETS_DATABASES (see data-raw/sources.R).
#
# One record per row: a genus, or a family, subfamily or tribe for the taxa coded
# at those levels. The classification used by btrets has no subfamilies or
# tribes, so the taxa coded at those levels are records of their family (with
# that resolution); the family node is then the mean of those records when no
# genus of the family has data. Two rows coded for a pair of genera often merged
# ("Pristina/Pristinella", "Dero / Aulophorus") are records of the first genus.
# The fuzzy codes (affinities 0 to 3) are kept as given; DISPERSE traits are not
# merged with the traits of the same name of data-raw/invertebrate_traits.R,
# whose sources (such as Tachet et al. 2010) DISPERSE also uses.
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/disperse.R
# Packages used only here: readxl.

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "sarremejane_2020"
path <- source_files(source_id)
sheet <- "Data"
d <- as.data.frame(readxl::read_excel(path, sheet = sheet, skip = 2, col_types = "text"))
excel_row <- seq_len(nrow(d)) + 3L # rows 1-3 hold the headers
rs <- record_set(source_id)
log_lines <- c("# Records of DISPERSE (Sarremejane et al. 2020)", "",
               paste0("Built by `data-raw/disperse.R` on ", format(Sys.Date()), " (", R.version.string,
                      ") from `", basename(path), "`, sheet \"", sheet, "\": ", nrow(d), " rows."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

taxon_cols <- c("Group", "Family", "Tribe/sub-family (if coded at this level)", "Genus (if coded at this level)",
                "Synonyms", "Lowest taxonomic level")
fuzzy <- c(max_body_size_disperse = "s", life_cycle_duration_disperse = "cd", reproductive_cycles_disperse = "cy",
           dispersal_strategy = "dis", adult_life_span = "life", female_wing_length = "fwl", wing_pair_type = "wnb",
           lifelong_fecundity = "egg", drift_propensity = "drift")
code_cols <- unlist(lapply(names(fuzzy), function(t) rs$mods$source_column[rs$mods$trait == t]))
missing_cols <- setdiff(c(taxon_cols, code_cols), names(d))
if (length(missing_cols)) stop("Columns not found: ", paste(missing_cols, collapse = ", "))
if (nrow(d) != 480L) stop("Expected 480 taxa, found ", nrow(d))

# Names -----------------------------------------------------------------------------------
family <- trimws(sub("\\s*=?\\s*\\(=?.*\\)\\s*$", "", d$Family))
genus_col <- trimws(d[["Genus (if coded at this level)"]])
tribe_col <- trimws(d[["Tribe/sub-family (if coded at this level)"]])
pair <- !is.na(genus_col) & grepl("/", genus_col)
genus <- trimws(sub("\\s*/.*$", "", genus_col))
if (any(!is.na(genus) & !grepl("^[A-Z][a-z]+$", genus))) {
  stop("Unexpected genus names: ", paste(genus[!is.na(genus) & !grepl("^[A-Z][a-z]+$", genus)], collapse = ", "))
}
if (any(!grepl("^[A-Z][a-z]+idae$", family))) stop("Unexpected family names: ",
                                                   paste(unique(family[!grepl("^[A-Z][a-z]+idae$", family)]), collapse = ", "))
level <- ifelse(!is.na(genus), "genus", "family")
query <- ifelse(level == "genus", genus, family)
# Tribes end in -ini, subfamilies in -inae; "other Tubificidae (...)" are
# records of the family.
resolution <- ifelse(level == "genus", "genus",
                     ifelse(is.na(tribe_col), "family",
                            ifelse(grepl("ini$", tribe_col), "tribe",
                                   ifelse(grepl("inae", tribe_col), "subfamily", "family"))))
# Groups of DISPERSE that are ranks of the COL XR, as hints.
group <- trimws(d$Group)
phylum_of <- c(Bivalvia = "Mollusca", Prosobranchia = "Mollusca", Pulmonates = "Mollusca", Hirudinoidea = "Annelida",
               Oligochaeta = "Annelida", Hydrozoa = "Cnidaria", Porifera = "Porifera", Tricladida = "Platyhelminthes")
orders <- c("Coleoptera", "Diptera", "Ephemeroptera", "Hymenoptera", "Lepidoptera", "Megaloptera", "Neuroptera",
            "Odonata", "Plecoptera", "Trichoptera")
hint_phylum <- ifelse(group %in% c(orders, "Heteroptera", "Crustacea"), "Arthropoda", unname(phylum_of[group]))
if (anyNA(hint_phylum)) stop("Groups without phylum: ", paste(unique(group[is.na(hint_phylum)]), collapse = ", "))
hint_class <- ifelse(group %in% c(orders, "Heteroptera"), "Insecta",
                     ifelse(group %in% c("Bivalvia", "Hydrozoa"), group, NA_character_))
hint_order <- ifelse(group %in% orders, group, ifelse(group == "Heteroptera", "Hemiptera",
                                                      ifelse(group == "Tricladida", "Tricladida", NA_character_)))
if (anyDuplicated(paste(level, query)[level == "genus"])) stop("Duplicated genera")
say("## Records: %d", nrow(d))
say("")
say("- Genus: %d (of them %d coded for a pair of genera, records of the first: %s)", sum(level == "genus"), sum(pair),
    paste(genus_col[pair], collapse = "; "))
say("- Family: %d; subfamily: %d; tribe: %d (records of their family, with that resolution: %s)",
    sum(resolution == "family"), sum(resolution == "subfamily"), sum(resolution == "tribe"),
    paste(sprintf("%s (%s)", ifelse(is.na(tribe_col), family, tribe_col), family)[level == "family"], collapse = "; "))
say("- Hints for the COL XR: the family (without the synonyms in brackets), and the phylum, class and order given by the group of DISPERSE (Heteroptera: order Hemiptera)")
say("")

record_id <- sprintf("%s:%03d", source_id, excel_row)
original <- ifelse(level == "genus", genus_col, ifelse(is.na(tribe_col), family, paste0(family, " (", tribe_col, ")")))
names_tab <- names_table(record_id, source_id, original_name = original, query = query, level = level,
                         broad_group = "macroinvertebrate", hint_phylum = hint_phylum, hint_class = hint_class,
                         hint_order = hint_order, hint_family = family, resolution = resolution)

# Traits -------------------------------------------------------------------------------
say("## Traits (fuzzy codes 0-3, as given)")
say("")
for (t in names(fuzzy)) {
  m <- rs$mods[rs$mods$trait == t, ]
  raw <- as.matrix(d[m$source_column])
  x <- suppressWarnings(matrix(as.numeric(raw), nrow(raw), dimnames = list(NULL, m$modality)))
  odd <- !is.na(raw) & is.na(x) & raw != "NA"
  if (any(odd)) stop("Values that are not numbers in ", t, ": ", paste(unique(raw[odd]), collapse = ", "))
  res <- add_profile(rs, t, record_id, x, na_as_zero = TRUE)
  say("- %s (columns %s): %d records%s", t, paste(m$source_column, collapse = ", "), res$kept,
      if (res$partial) sprintf(" (%d with some modalities missing, taken as 0)", res$partial) else "")
}

write_source(rs, names_tab, log_lines, "disperse_log.md")

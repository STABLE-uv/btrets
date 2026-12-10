# Records of the trait matrix of the rotifer genera (Obertegger and Wallace 2023)
#
# Builds, in data-raw/derived, records_obertegger_wallace_2023.csv,
# names_obertegger_wallace_2023.csv and rotifer_traits_log.md (see
# data-raw/source_helpers.R) from Supplementary Table S2 of the article (CC BY
# 4.0), in the zip file read from the folder of BTRETS_DATABASES (see
# data-raw/sources.R).
#
# One record per genus (the 138 valid genera of Rotifera). Values "n.d.", "not
# defined sensu ..." and "parasite; not defined" are missing values; the
# references in brackets after the corona type are dropped.
#
# Run from the package root in a UTF-8 locale:  Rscript data-raw/rotifer_traits.R
# Packages used only here: readxl.

source("data-raw/sources.R")
source("data-raw/source_helpers.R")

source_id <- "obertegger_wallace_2023"
path <- source_files(source_id)
tmp <- tempfile("rotifers")
dir.create(tmp)
xlsx <- utils::unzip(path, files = "water-2295616-supplementary.xlsx", exdir = tmp)
sheet <- "Supplementary Table S2"
d <- as.data.frame(readxl::read_excel(xlsx, sheet = sheet, col_types = "text"))
unlink(tmp, recursive = TRUE)
rs <- record_set(source_id)
log_lines <- c("# Records of the rotifer genera of Obertegger and Wallace (2023)", "",
               paste0("Built by `data-raw/rotifer_traits.R` on ", format(Sys.Date()), " (", R.version.string,
                      ") from `", basename(path), "` (`water-2295616-supplementary.xlsx`, sheet \"", sheet, "\")."), "")
say <- function(...) log_lines <<- c(log_lines, sprintf(...))

expected <- c("genus", "family", "habitat", "habitat coding summarizing information", "trophi type", "lorica",
              "defence", "foot", "corona*", "feeding mode sensu Smith et al. (2009)",
              "trophic groups sensu Karabin (1985)", "feeding mechanism sensu Monakov (1976)",
              "feeding-niche categories sensu Gilbert (2022)", "feeding types sensu Monakov (1976)",
              "size of ingested particles after Monakov (1976)", "feeding types sensu Palazzo (2020)",
              "literature to fill missing information on feeding traits")
if (!identical(names(d), expected)) stop("Unexpected columns: ", paste(names(d), collapse = " | "))
# The genera fill the rows up to the first empty row; the list of references follows.
end <- which(is.na(d$genus))[1] - 1L
d <- d[seq_len(end), ]
excel_row <- seq_len(nrow(d)) + 1L
if (nrow(d) != 138L || anyDuplicated(d$genus) || !all(grepl("^[A-Z][a-z]+$", d$genus))) {
  stop("Expected 138 distinct genera")
}
say("## Records: %d genera (Excel rows %d-%d)", nrow(d), min(excel_row), max(excel_row))
say("")

record_id <- sprintf("%s:%03d", source_id, excel_row)
names_tab <- names_table(record_id, source_id, original_name = d$genus, query = d$genus, level = "genus",
                         broad_group = "zooplankton", hint_phylum = "Rotifera", hint_family = trimws(d$family))

# Traits -------------------------------------------------------------------------------
missing_value <- function(x) {
  x <- trimws(x)
  x[x %in% c("n.d.", "parasite; not defined") | grepl("^not defined", x)] <- NA
  x
}
code_of <- function(trait, x) {
  m <- rs$mods[rs$mods$trait == trait, ]
  code <- m$modality[match(x, m$source_column)]
  bad <- !is.na(x) & is.na(code)
  if (any(bad)) stop("Values of ", trait, " not in data-raw/modalities.csv: ", paste(unique(x[bad]), collapse = ", "))
  code
}
say("## Traits")
say("")
categ <- c(habitat_rotifer = "habitat coding summarizing information", trophi_type = "trophi type",
           feeding_mode_rotifer = "feeding mode sensu Smith et al. (2009)",
           trophic_group_karabin = "trophic groups sensu Karabin (1985)",
           feeding_mechanism_monakov = "feeding mechanism sensu Monakov (1976)",
           food_particle_size_monakov = "size of ingested particles after Monakov (1976)",
           feeding_type_palazzo = "feeding types sensu Palazzo (2020)",
           feeding_niche_gilbert = "feeding-niche categories sensu Gilbert (2022)")
for (t in names(categ)) {
  x <- missing_value(d[[categ[[t]]]])
  # Karabin: the group of the raptors is written once in lower case.
  if (t == "trophic_group_karabin") x <- sub("^macrofilter", "Macrofilter", x)
  code <- code_of(t, x)
  add_category(rs, t, record_id, code)
  say("- %s (column \"%s\"): %d records", t, categ[[t]], sum(!is.na(code)))
}
# Corona: the type, then the references in brackets ("Notommata type" once without hyphen).
corona <- trimws(sub("\\s*\\[.*$", "", d[["corona*"]]))
corona <- sub("^Notommata type$", "Notommata-type", corona)
code <- code_of("corona_type", corona)
add_category(rs, "corona_type", record_id, code)
say("- corona_type (column \"corona*\", without the references in brackets): %d records", sum(!is.na(code)))

yn <- function(x, yes, no) {
  x <- trimws(x)
  if (any(!x %in% c(yes, no, NA))) stop("Unexpected values: ", paste(unique(x[!x %in% c(yes, no)]), collapse = ", "))
  ifelse(x == yes, 1, 0)
}
add_values(rs, "lorica", record_id, yn(d$lorica, "loricate", "illoricate"), type = "binary")
add_values(rs, "predation_defence", record_id, yn(d$defence, "yes", "no"), type = "binary")
add_values(rs, "foot", record_id, yn(d$foot, "yes", "no"), type = "binary")
say("- lorica (loricate 1, illoricate 0), predation_defence (column \"defence\") and foot: %d records each", nrow(d))

# Feeding types of Monakov: food sources named in the type (trypto-: detritus;
# bacterio-; phyto-; zoo-).
ft <- missing_value(d[["feeding types sensu Monakov (1976)"]])
m <- rs$mods[rs$mods$trait == "diet_monakov", ]
x <- vapply(m$source_column, function(p) as.numeric(grepl(p, ft)), numeric(nrow(d)))
x[is.na(ft), ] <- NA
if (any(rowSums(x) == 0, na.rm = TRUE)) stop("Feeding types without a known food source: ",
                                             paste(unique(ft[rowSums(x) == 0]), collapse = ", "))
colnames(x) <- m$modality
add_profile(rs, "diet_monakov", record_id, x)
say("- diet_monakov (column \"feeding types sensu Monakov (1976)\"; 1 for each food source named in the type): %d records (%s)",
    sum(!is.na(ft)), paste(sprintf("%s %d", names(table(ft)), as.integer(table(ft))), collapse = ", "))
say("")
say("Not used: the habitat as free text with references (its summary is used), and the column of references.")

write_source(rs, names_tab, log_lines, "rotifer_traits_log.md")

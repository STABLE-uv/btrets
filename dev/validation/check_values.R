# Independent check of get_traits() against the original Excel files.
#
# Reads the sources directly with readxl (without the code of data-raw/ or of
# the package), computes some values by hand and compares them with
# get_traits(). Run from the root of the package with BTRETS_DATABASES
# pointing to the original files:  Rscript dev/validation/check_values.R
# Packages: readxl, pkgload; standardize_taxa() needs internet.

pkgload::load_all(".", quiet = TRUE)
db <- Sys.getenv("BTRETS_DATABASES", "data-raw/databases")
rd <- as.data.frame(readxl::read_excel(file.path(db, "rimet_druart_2018",
                                                 "Appendix-1-Phytoplankton metrics database-revised.xlsx"),
                                       sheet = 1, guess_max = 5000))
inv <- as.data.frame(readxl::read_excel(file.path(db, "amador_invertebrates", "traits.xlsx"),
                                        skip = 2, col_types = "text"))
res <- list()
check <- function(case, expected, got, tol = 1e-9) {
  ok <- isTRUE(all.equal(unname(expected), unname(got), tolerance = tol))
  res[[length(res) + 1L]] <<- data.frame(case = case, expected = paste(signif(expected, 6), collapse = ", "),
                                         got = paste(signif(got, 6), collapse = ", "), ok = ok)
}
val <- function(tr, id, trait, modality = NA) {
  d <- as.data.frame(tr)
  r <- d[d$taxon_id == id & d$trait == trait & (if (all(is.na(modality))) is.na(d$modality) else d$modality %in% modality), ]
  r$value
}
taxa <- function(...) {
  x <- data.frame(...)
  standardize_taxa(x, quiet = TRUE)
}

# 1. Microcystis aeruginosa: a single row without morphotype in the Excel file.
tx <- taxa(taxon_id = "a", broad_group = "phytoplankton", scientific_name = "Microcystis aeruginosa")
tr <- suppressWarnings(get_traits(tx))
row <- rd[rd$`Genus + species name` == "Microcystis aeruginosa", ]
check("M. aeruginosa: cell biovolume (row of the Excel file)", row$`Cell biovolume µm3`, val(tr, "a", "cell_biovolume_um3"))
check("M. aeruginosa: cells per colony", row$`Number of cells per colony`, val(tr, "a", "cells_per_colony"))
check("M. aeruginosa: colonial", row$Colonial, val(tr, "a", "colonial"))

# 2. Asterionella formosa: geometric mean of its rows in the Excel file.
tx <- taxa(taxon_id = "b", broad_group = "phytoplankton", scientific_name = "Asterionella formosa")
tr <- suppressWarnings(get_traits(tx))
rows <- rd[rd$Genus == "Asterionella" & rd$Species %in% "formosa" & !grepl("single cell|cyst", rd$`Genus + species name`, ignore.case = TRUE), ]
check(sprintf("A. formosa: biovolume, geometric mean of %d row%s", nrow(rows), if (nrow(rows) == 1L) "" else "s"),
      exp(mean(log(rows$`Cell biovolume µm3`))), val(tr, "b", "cell_biovolume_um3"))
check("A. formosa: colonial, mean of the rows", mean(rows$Colonial), val(tr, "b", "colonial"))

# 3. Baetidae (family, invertebrates): mean of the profiles of its genera, each
#    one divided by its sum, for Centroptilum luteolum (no data of its own).
tx <- taxa(taxon_id = "c", broad_group = "macroinvertebrate", scientific_name = "Centroptilum luteolum")
tr <- suppressWarnings(get_traits(tx, traits = "max_body_size"))
g <- inv[inv$Family == "Baetidae", ]
sz <- sapply(c("Size tiny", "Size small", "Size medium", "Size large"), function(n) as.numeric(g[[n]]))
sz <- sz / rowSums(sz)
check(sprintf("Baetidae: maximum body size, mean of %d genera (%s)", nrow(g), paste(g$Genus, collapse = ", ")),
      colMeans(sz), val(tr, "c", "max_body_size", c("tiny", "small", "medium", "large")))

# 4. Chironomidae identified to family.
tx <- taxa(taxon_id = "d", broad_group = "macroinvertebrate", scientific_name = "Chironomidae")
tr <- suppressWarnings(get_traits(tx, traits = "voltinism"))
g <- inv[inv$Family == "Chironomidae", ]
vo <- sapply(c("Volti semi", "Volti uni", "Volti multi"), function(n) as.numeric(g[[n]]))
vo <- vo / rowSums(vo)
check(sprintf("Chironomidae: voltinism, mean of %d genera", nrow(g)), colMeans(vo),
      val(tr, "d", "voltinism", c("semivoltine", "univoltine", "multivoltine")))

# 5. Genus with several species: Staurastrum sp. = geometric mean of the means
#    of its species (each species with the same weight). Which rows of the
#    Excel file belong to each species is given by the taxonomy of the COL XR
#    (record_taxa: a synonymy, for instance, takes a row of another genus to
#    S. dejectum); the values are read from the Excel file by row number.
tx <- taxa(taxon_id = "e", broad_group = "phytoplankton", scientific_name = "Staurastrum sp.")
tr <- suppressWarnings(get_traits(tx, traits = "cell_biovolume_um3"))
rt <- get_reference()$record_taxa
rt <- rt[rt$source_id == "rimet_druart_2018" & rt$genus %in% "Staurastrum" & !is.na(rt$species), ]
excel_row <- as.integer(sub("^.*:", "", rt$record_id))
bv <- rd[[grep("^Cell biovolume", names(rd))]][excel_row - 1L]
by_sp <- tapply(log(bv), rt$species, mean)
check(sprintf("Staurastrum: biovolume, geometric mean of %d species (rows of the Excel file)", length(by_sp)),
      exp(mean(by_sp)), val(tr, "e", "cell_biovolume_um3"))
check("Staurastrum: n_values = number of species", length(by_sp),
      as.data.frame(tr)$n_values[1])

out <- do.call(rbind, res)
print(out, right = FALSE)
writeLines(c("# Independent check against the Excel files", "",
             paste0("Run on ", format(Sys.Date()), " with ", R.version.string,
                    " (script: dev/validation/check_values.R)."), "",
             "| Case | Expected (Excel file, by hand) | get_traits() | Equal |", "|---|---|---|---|",
             sprintf("| %s | %s | %s | %s |", out$case, out$expected, out$got, ifelse(out$ok, "yes", "NO"))),
           "dev/validation/results.md")
if (!all(out$ok)) quit(status = 1)

# Example list of taxa shipped with the package: data/example_taxa.rda
#
# A constructed list (not field data) that shows the cases of get_traits():
# species with their own data, species and genera that take the values of their
# genus or family, a family-level identification, a ciliate, a snail with data
# for some traits only, a fish, an amphibian and a bacterium, whose broad group
# has no traits yet. Their classification is that of the COL XR, from
# standardize_taxa().
#
# Run from the package root, with internet:  Rscript data-raw/examples.R
# Packages used only here: pkgload, usethis, curl, jsonlite.

pkgload::load_all(".", quiet = TRUE)

taxa <- data.frame(
  taxon_id = sprintf("t%02d", 1:18),
  broad_group = c(rep("phytoplankton", 5), rep("zooplankton", 4), rep("macroinvertebrate", 6), "fish",
                  "amphibian", "bacterioplankton"),
  scientific_name = c("Asterionella formosa", "Microcystis aeruginosa", "Cyclotella sp.",
                      "Ceratium hirundinella", "Staurastrum gracile",
                      "Daphnia magna", "Keratella cochlearis", "Acanthocyclops robustus",
                      "Paramecium caudatum",
                      "Gammarus pulex", "Chironomus plumosus", "Centroptilum luteolum", "Chironomidae",
                      "Physella acuta", "Potamopyrgus antipodarum",
                      "Squalius pyrenaicus", "Pelophylax perezi", "Polynucleobacter necessarius"),
  stringsAsFactors = FALSE
)
example_taxa <- standardize_taxa(taxa)
print(example_taxa[, c("taxon_id", "scientific_name", "family", "genus", "species", "match_type", "note")])
usethis::use_data(example_taxa, overwrite = TRUE)

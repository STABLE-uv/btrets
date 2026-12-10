# Complete workflow of a user of btrets. The package check runs it with
# Rscript --vanilla in an empty folder, and tests/testthat/test-workflow.R
# repeats its steps.
library(btrets)

# 1. List of taxa with their classification in the COL XR. Here, the example
#    list of the package; for your own list (taxon_id, broad_group,
#    scientific_name), standardize_taxa() gives it (it needs internet).
taxa <- example_taxa
print(taxa[, c("taxon_id", "broad_group", "scientific_name", "genus", "family")])

# 2. The traits of each broad group.
print(list_traits("zooplankton")[, c("trait", "trait_type", "modalities")])

# 3. From which level each trait would come.
print(check_coverage(taxa))

# 4. The traits: mean, standard deviation and prediction interval, with the
#    level and the sources of each value.
tr <- get_traits(taxa)
print(tr)
d <- as.data.frame(tr)
print(d[d$taxon_id == "t12" & d$trait == "max_body_size",
        c("modality", "value", "sd", "lower", "upper", "match_level", "match_name", "n_records")])

# 5. One row per taxon, for analyses of functional diversity: the means and
#    their standard deviations.
wide <- pivot_traits(tr)
wide_sd <- pivot_traits(tr, what = "sd")
print(dim(wide))
print(identical(dim(wide), dim(wide_sd)))

# 6. The sources to cite.
print(cite_sources(tr))

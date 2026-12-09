
<!-- README.md is generated from README.Rmd. Edit README.Rmd and render it with rmarkdown::render("README.Rmd", output_format = rmarkdown::github_document(html_preview = FALSE)) after installing the package. -->

# *btrets*

<!-- badges: start -->

[![R-CMD-check](https://github.com/STABLE-uv/btrets/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/STABLE-uv/btrets/actions/workflows/R-CMD-check.yaml)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

*btrets* gives the functional traits of aquatic taxa (phytoplankton,
zooplankton and macroinvertebrates in this version) from harmonized
reference databases. Each taxon takes the values of its own records or,
when it has no data for a trait, the mean of its closest relatives with
data in the taxonomy of the Catalogue of Life (its genus, then its
family…), up to a level the user chooses. Every value comes with the
level and name of the node it was taken from, the number of values
averaged and the sources behind it. Its architecture (taxonomy, source
registry, coverage) is that of
[*bmassa*](https://github.com/STABLE-uv/bmassa), and its
`standardize_taxa()` is that of *bmassa* with small changes (see
`NEWS.md`).

## Installation

From GitHub, with its dependencies:

``` r
# install.packages("remotes")
remotes::install_github("STABLE-uv/btrets", dependencies = TRUE)
```

*btrets* needs R (\>= 3.6.0) and the base packages *stats* and *utils*.
*curl* and *jsonlite* are needed only by `standardize_taxa()`, which
queries the Catalogue of Life through the GBIF API.

## Example

A list of taxa with their classification in the Catalogue of Life
eXtended Release (here the example list of the package; for your own
names, `standardize_taxa()` gives it):

``` r
library(btrets)
example_taxa[, c("taxon_id", "broad_group", "scientific_name", "genus", "family")]
#>    taxon_id       broad_group          scientific_name          genus            family
#> 1       t01     phytoplankton     Asterionella formosa   Asterionella    Fragilariaceae
#> 2       t02     phytoplankton   Microcystis aeruginosa    Microcystis    Microcystaceae
#> 3       t03     phytoplankton           Cyclotella sp.     Cyclotella Stephanodiscaceae
#> 4       t04     phytoplankton    Ceratium hirundinella       Ceratium       Ceratiaceae
#> 5       t05     phytoplankton      Staurastrum gracile    Staurastrum      Desmidiaceae
#> 6       t06       zooplankton            Daphnia magna        Daphnia        Daphniidae
#> 7       t07       zooplankton     Keratella cochlearis      Keratella      Brachionidae
#> 8       t08       zooplankton  Acanthocyclops robustus Acanthocyclops        Cyclopidae
#> 9       t09       zooplankton      Paramecium caudatum     Paramecium      Parameciidae
#> 10      t10 macroinvertebrate           Gammarus pulex       Gammarus        Gammaridae
#> 11      t11 macroinvertebrate      Chironomus plumosus     Chironomus      Chironomidae
#> 12      t12 macroinvertebrate    Centroptilum luteolum   Centroptilum          Baetidae
#> 13      t13 macroinvertebrate             Chironomidae           <NA>      Chironomidae
#> 14      t14 macroinvertebrate           Physella acuta       Physella          Physidae
#> 15      t15 macroinvertebrate Potamopyrgus antipodarum   Potamopyrgus          Tateidae
#> 16      t16              fish      Squalius pyrenaicus       Squalius        Cyprinidae
```

The traits of the reference, by broad group:

``` r
list_traits("zooplankton")[, c("trait", "trait_type", "modalities")]
#>                     trait trait_type                          modalities
#> 1           max_body_size      fuzzy             tiny;small;medium;large
#> 2             respiration      fuzzy               tegument;gills;aerial
#> 3     life_cycle_duration      fuzzy                          short;long
#> 4  temperature_preference      fuzzy             cold;warm;no_preference
#> 5          sclerotization      fuzzy                    none;medium;good
#> 6               voltinism      fuzzy semivoltine;univoltine;multivoltine
#> 7   adult_flying_strength      fuzzy                    none;weak;strong
#> 8        drift_occurrence      fuzzy                rare;common;abundant
#> 9       crawling_capacity      fuzzy                     low;medium;high
#> 10       swimming_ability      fuzzy                    none;weak;strong
```

From which level each trait would come, before using the values:

``` r
check_coverage(example_taxa)
#> <btrets_coverage> 16 taxa, 195 combinations of taxon and trait; max_level = family
#>   phytoplankton      95 taxa x traits: species 55, genus 38, family 2
#>   zooplankton        40 taxa x traits: genus 40
#>   macroinvertebrate  60 taxa x traits: genus 30, family 20, not estimable 10
#>   fish               no traits in the reference
```

The traits, with the node each value comes from. *Centroptilum luteolum*
(`t12`) has no data of its own nor of its genus, and takes the mean of
the four genera of Baetidae with data:

``` r
tr <- get_traits(example_taxa)
#> Warning in get_traits(example_taxa): 10 of 195 combinations of taxon and trait could not be
#> estimated (no data up to the family, or a classification that cannot be matched); see `status` and
#> `reason`.
tr
#> <btrets_traits> 16 taxa, 29 traits; max_level = family; reference 0.1.0 (COL26.10 XR)
#>   185 of 195 combinations of taxon and trait estimated (from species 55, genus 108, family 22)
#>   not estimable: 10
#>   not applicable (trait not defined for the broad group): 1
#> Use as.data.frame() for the table, pivot_traits() for one row per taxon and cite_sources() for the sources.
d <- as.data.frame(tr)
d[d$taxon_id == "t12" & d$trait == "max_body_size",
  c("modality", "value", "unit", "match_level", "match_name", "n_values")]
#>     modality  value     unit match_level match_name n_values
#> 666     tiny 0.0000 affinity      family   Baetidae        4
#> 667    small 0.9375 affinity      family   Baetidae        4
#> 668   medium 0.0625 affinity      family   Baetidae        4
#> 669    large 0.0000 affinity      family   Baetidae        4
d[d$taxon_id == "t02" & d$trait %in% c("cell_biovolume_um3", "colonial", "functional_group_padisak") &
    (is.na(d$modality) | d$value > 0),
  c("trait", "modality", "value", "unit", "match_level", "match_name")]
#>                        trait modality    value       unit match_level             match_name
#> 102       cell_biovolume_um3     <NA> 65.41667        um3     species Microcystis aeruginosa
#> 157 functional_group_padisak        M  1.00000 proportion     species Microcystis aeruginosa
#> 187                 colonial     <NA>  1.00000 proportion     species Microcystis aeruginosa
```

One row per taxon, for analyses of functional diversity, and the sources
to cite:

``` r
wide <- pivot_traits(get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial",
                                                          "voltinism"), max_level = "genus"))
#> Warning in get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", : 3 of 20 combinations of taxon and trait could
#> not be estimated (no data up to the genus, or a classification that cannot be matched); see `status` and `reason`.
wide[, -2]
#>    taxon_id cell_biovolume_um3 colonial voltinism.semivoltine voltinism.univoltine voltinism.multivoltine
#> 1       t01          260.00000        1                    NA                   NA                     NA
#> 2       t02           65.41667        1                    NA                   NA                     NA
#> 3       t03         1479.10077        0                    NA                   NA                     NA
#> 4       t04        39250.00000        0                    NA                   NA                     NA
#> 5       t05         8379.71027        0                    NA                   NA                     NA
#> 6       t06                 NA       NA                     0                 0.00                   1.00
#> 7       t07                 NA       NA                     0                 0.00                   1.00
#> 8       t08                 NA       NA                     0                 0.00                   1.00
#> 9       t09                 NA       NA                     0                 0.00                   1.00
#> 10      t10                 NA       NA                     0                 0.00                   1.00
#> 11      t11                 NA       NA                     0                 0.33                   0.67
#> 12      t12                 NA       NA                    NA                   NA                     NA
#> 13      t13                 NA       NA                    NA                   NA                     NA
#> 14      t14                 NA       NA                     0                 1.00                   0.00
#> 15      t15                 NA       NA                    NA                   NA                     NA
#> 16      t16                 NA       NA                    NA                   NA                     NA
cite_sources(tr)[, c("source_id", "licence", "n_values")]
#>              source_id   licence n_values
#> 1 amador_invertebrates CC BY 4.0       90
#> 2    rimet_druart_2018 CC BY 4.0       95
```

The vignette (`vignette("btrets")`) goes through the same workflow step
by step.

## Methods and decisions

- **Nodes.** The values of every node of the taxonomy are computed when
  the reference is built (`data-raw/` in the source repository): a
  species node is the mean of its records (varieties and forms are
  records of their species); a node of a higher rank is the mean of its
  children with data, each child with the same weight, or, when none of
  its children has data, the mean of the records identified at its rank
  (“Genus sp.”). Means are geometric for continuous traits and
  arithmetic for the others, so binary traits give proportions and
  categorical and fuzzy-coded traits profiles that sum to 1 (the
  affinities of each record are divided by their sum).
- **Substitution.** `get_traits()` takes, for each taxon and trait, the
  first node with data from the rank of the taxon up to `max_level`
  (default `"family"`, a choice of the authors, not taken from a
  reference). `match_level`, `n_values` and, for continuous traits,
  `sd_log10` show how far and how variable the relatives are; the
  uncertainty of the substitution is not quantified with intervals in
  this version.
- **Missing values.** A trait without data is never filled with zeros:
  it is a row with `value = NA`, `status` (`"not_estimable"` or
  `"not_applicable"`) and `reason`.
- **Taxonomy.** Names are matched with the Catalogue of Life eXtended
  Release by `standardize_taxa()` (from *bmassa*), and nodes by level,
  name and kingdom.
- **Sources.** Rimet and Druart (2018) for the phytoplankton (cell
  dimensions and biovolume, colonies, motility, trophic mode, functional
  groups of Reynolds, Padisák and Kruk, Brettum index weights), and a
  compilation of fuzzy-coded traits of invertebrate genera (Tachet et
  al. 2010, PondFX, Poff et al. 2006, other sources and expert
  consultation). Rows of the sources that are not taxa (cysts, single
  cells of colonial taxa, size groups) are left out; `data-raw/derived/`
  lists every decision.

## Status

The values of `get_traits()` were checked against the original files of
the sources, read and averaged by hand outside the package (two species,
a genus with 16 species and two families: 9 of 9 values equal;
`dev/validation/results.md`). Version 0.1.0, experimental and not on
CRAN.

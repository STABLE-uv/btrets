# *btrets*

*btrets* gives the functional traits of aquatic taxa (phytoplankton,
zooplankton, macroinvertebrates, fish and amphibians in this version)
from harmonized reference databases, with their uncertainty. For each
trait, a hierarchical model of the taxonomy of the Catalogue of Life is
fitted to the records of the sources, as the models of
[*bmassa*](https://github.com/STABLE-uv/bmassa): each taxon gets a mean,
a standard deviation and a prediction interval, from its own records or,
when it has none, from its closest relatives with data (its genus, then
its family…), and the further the relatives, the larger the standard
deviation. Every value comes with the node it was taken from, the
records below it and the sources behind it. Its architecture (taxonomy,
source registry, coverage) is that of *bmassa*, and its
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
is that of *bmassa* with small changes (see `NEWS.md`).

The documentation, with the vignettes, is on the website of the package:
<https://stable-uv.github.io/btrets/>.

## Installation

From GitHub, with its dependencies:

``` r

# install.packages("remotes")
remotes::install_github("STABLE-uv/btrets", dependencies = TRUE)
```

*btrets* needs R (\>= 3.6.0) and the base packages *stats* and *utils*.
*curl* and *jsonlite* are needed only by
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md),
which queries the Catalogue of Life through the GBIF API.

## Example

A list of taxa with their classification in the Catalogue of Life
eXtended Release (here the example list of the package; for your own
names,
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
gives it):

``` r

library(btrets)
example_taxa[, c("taxon_id", "broad_group", "scientific_name", "genus", "family")]
#>    taxon_id       broad_group              scientific_name            genus            family
#> 1       t01     phytoplankton         Asterionella formosa     Asterionella    Fragilariaceae
#> 2       t02     phytoplankton       Microcystis aeruginosa      Microcystis    Microcystaceae
#> 3       t03     phytoplankton               Cyclotella sp.       Cyclotella Stephanodiscaceae
#> 4       t04     phytoplankton        Ceratium hirundinella         Ceratium       Ceratiaceae
#> 5       t05     phytoplankton          Staurastrum gracile      Staurastrum      Desmidiaceae
#> 6       t06       zooplankton                Daphnia magna          Daphnia        Daphniidae
#> 7       t07       zooplankton         Keratella cochlearis        Keratella      Brachionidae
#> 8       t08       zooplankton      Acanthocyclops robustus   Acanthocyclops        Cyclopidae
#> 9       t09       zooplankton          Paramecium caudatum       Paramecium      Parameciidae
#> 10      t10 macroinvertebrate               Gammarus pulex         Gammarus        Gammaridae
#> 11      t11 macroinvertebrate          Chironomus plumosus       Chironomus      Chironomidae
#> 12      t12 macroinvertebrate        Centroptilum luteolum     Centroptilum          Baetidae
#> 13      t13 macroinvertebrate                 Chironomidae             <NA>      Chironomidae
#> 14      t14 macroinvertebrate               Physella acuta         Physella          Physidae
#> 15      t15 macroinvertebrate     Potamopyrgus antipodarum     Potamopyrgus          Tateidae
#> 16      t16              fish          Squalius pyrenaicus         Squalius        Cyprinidae
#> 17      t17         amphibian            Pelophylax perezi       Pelophylax           Ranidae
#> 18      t18  bacterioplankton Polynucleobacter necessarius Polynucleobacter  Burkholderiaceae
```

The traits of the reference: how many for each broad group, and those of
the fish:

``` r

groups <- c("phytoplankton", "zooplankton", "macroinvertebrate", "fish", "amphibian")
sapply(groups, function(g) nrow(list_traits(g)))
#>     phytoplankton       zooplankton macroinvertebrate              fish         amphibian 
#>                64                26                19                27                32
list_traits("fish")[, c("trait", "trait_type", "unit", "mean", "label")]
#>                             trait  trait_type       unit       mean                           label
#> 1              max_body_length_cm  continuous         cm  geometric             Maximum body length
#> 2                 body_elongation  continuous      ratio  geometric                 Body elongation
#> 3           vertical_eye_position  continuous      ratio arithmetic           Vertical eye position
#> 4               relative_eye_size  continuous      ratio arithmetic               Relative eye size
#> 5              oral_gape_position  continuous      ratio arithmetic              Oral gape position
#> 6       relative_maxillary_length  continuous      ratio arithmetic       Relative maxillary length
#> 7              body_lateral_shape  continuous      ratio arithmetic              Body lateral shape
#> 8  pectoral_fin_vertical_position  continuous      ratio arithmetic  Pectoral fin vertical position
#> 9               pectoral_fin_size  continuous      ratio arithmetic               Pectoral fin size
#> 10     caudal_peduncle_throttling  continuous      ratio arithmetic      Caudal peduncle throttling
#> 11               salinity_habitat       fuzzy   affinity       <NA>         Salinity of the habitat
#> 12               vertical_habitat categorical proportion       <NA>    Position in the water column
#> 13                     body_shape categorical proportion       <NA>                      Body shape
#> 14                  trophic_level  continuous      level arithmetic                   Trophic level
#> 15              feeding_type_fish categorical proportion       <NA>                    Feeding type
#> 16             reproductive_guild categorical proportion       <NA>              Reproductive guild
#> 17                 spawning_guild categorical proportion       <NA>                  Spawning guild
#> 18         parental_care_provider categorical proportion       <NA> Parent that cares for the young
#> 19                  fertilization categorical proportion       <NA>                   Fertilization
#> 20                      migration categorical proportion       <NA>                       Migration
#> 21          length_at_maturity_cm  continuous         cm  geometric        Length at first maturity
#> 22           growth_coefficient_k  continuous     1/year  geometric            Growth coefficient K
#> 23                fecundity_max_n  continuous      count  geometric      Maximum absolute fecundity
#> 24                body_mass_max_g  continuous          g  geometric         Maximum adult body mass
#> 25                longevity_max_y  continuous      years  geometric               Maximum longevity
#> 26              age_at_maturity_y  continuous      years  geometric                 Age at maturity
#> 27                  parental_care      binary proportion       <NA>                   Parental care
```

From which level each trait would come, before using the values:

``` r

check_coverage(example_taxa)
#> <btrets_coverage> 18 taxa, 597 combinations of taxon and trait; max_level = root
#>   phytoplankton      320 taxa x traits: species 188, genus 128, family 4
#>   bacterioplankton   no traits in the reference
#>   zooplankton        104 taxa x traits: species 6, genus 53, not estimable 45
#>   macroinvertebrate  114 taxa x traits: genus 63, family 38, order 10, not estimable 3
#>   fish               27 taxa x traits: species 24, genus 2, family 1
#>   amphibian          32 taxa x traits: species 30, genus 2
```

The traits, with their mean, standard deviation and 95% prediction
interval, and the node each value comes from. *Microcystis aeruginosa*
(`t02`) has records of its own: its cell biovolume is the mean of the
records of two sources, and its SD (on the log10 scale) is that of a new
record of the species, from the variation between records of a taxon.
*Centroptilum luteolum* (`t12`) has no data of its own nor of its genus
in the invertebrate traits, which are coded by genus: its profile is the
estimate of Baetidae, and its SDs add the variation between genera of a
family:

``` r

tr <- get_traits(example_taxa)
#> Warning in get_traits(example_taxa): 48 of 597 combinations of taxon and trait could not be
#> estimated (no data up to the root, relatives too distant for the model, or a classification that
#> cannot be matched); see `status` and `reason`.
tr
#> <btrets_traits> 18 taxa, 153 traits; max_level = root, level = 0.95; reference 0.6.0 (COL26.10 XR)
#>   549 of 597 combinations of taxon and trait estimated (from species 248, genus 248, family 43, order 10)
#>   mean, sd and 95% prediction interval: from own records 363 (taken as known, sd = 0: 305), from relatives 186
#>   not estimable: 48
#>   not applicable (trait not defined for the broad group): 1
#> Use as.data.frame() for the table, pivot_traits() for one row per taxon and cite_sources() for the sources.
d <- as.data.frame(tr)
d[d$taxon_id == "t02" & d$trait %in% c("cell_biovolume_um3", "colonial"),
  c("trait", "value", "unit", "sd", "sd_scale", "lower", "upper", "match_level", "n_records")]
#>                  trait    value       unit         sd sd_scale      lower    upper match_level
#> 204 cell_biovolume_um3 79.65812        um3 0.40338445    log10 12.9006348 491.8686     species
#> 290           colonial  1.00000 proportion 0.06454054   linear  0.8735029   1.0000     species
#>     n_records
#> 204         2
#> 290         1
d[d$taxon_id == "t12" & d$trait == "max_body_size",
  c("modality", "value", "sd", "lower", "upper", "match_level", "match_name")]
#>      modality        value         sd     lower      upper match_level match_name
#> 1373     tiny 0.0003123125 0.02000424 0.0000000 0.03951991      family   Baetidae
#> 1374    small 0.8779614454 0.24794260 0.3920029 1.00000000      family   Baetidae
#> 1375   medium 0.1212544006 0.23046891 0.0000000 0.57296516      family   Baetidae
#> 1376    large 0.0004718415 0.05820976 0.0000000 0.11456087      family   Baetidae
```

The SD grows with the levels between a taxon and its relatives. The
maximum body length of a species in FishBase is taken as known (one
record per species); a species without data of the same genus, a new
genus of the family and a new family of the order get larger SDs:

``` r

fish <- data.frame(taxon_id = c("own", "species", "genus", "family"), broad_group = "fish",
                   kingdom = "Animalia", phylum = "Chordata", class = "Teleostei", order = "Cypriniformes",
                   family = c("Cyprinidae", "Cyprinidae", "Cyprinidae", "Nonexistidae"),
                   genus = c("Barbus", "Barbus", "Nonexistus", NA),
                   species = c("Barbus barbus", "Barbus nonexistens", "Nonexistus nonexistens", NA))
f <- as.data.frame(get_traits(fish, traits = "max_body_length_cm"))
f[, c("taxon_id", "value", "sd", "lower", "upper", "match_level", "uncertainty")]
#>   taxon_id     value        sd      lower     upper match_level            uncertainty
#> 1      own 120.00000 0.0000000 120.000000 120.00000     species                   none
#> 2  species  28.82213 0.1875213  12.364916  67.18325       genus parameter;between_taxa
#> 3    genus  14.91369 0.3109355   3.665749  60.67467      family parameter;between_taxa
#> 4   family  10.08117 0.4183877   1.525759  66.60939       order parameter;between_taxa
```

One row per taxon, for analyses of functional diversity (the means, or
their SDs), and the sources to cite:

``` r

tr3 <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", "voltinism"))
pivot_traits(tr3)[, -2]
#>    taxon_id cell_biovolume_um3     colonial voltinism.semivoltine voltinism.univoltine voltinism.multivoltine
#> 1       t01          260.00000 1.0000000000                    NA                   NA                     NA
#> 2       t02           79.65812 1.0000000000                    NA                   NA                     NA
#> 3       t03          918.97378 0.0007827746                    NA                   NA                     NA
#> 4       t04        39623.22551 0.0000000000                    NA                   NA                     NA
#> 5       t05         7156.72331 0.0034936623                    NA                   NA                     NA
#> 6       t06                 NA           NA          0.000000e+00            0.0000000             1.00000000
#> 7       t07                 NA           NA          0.000000e+00            0.0000000             1.00000000
#> 8       t08                 NA           NA          0.000000e+00            0.0000000             1.00000000
#> 9       t09                 NA           NA          0.000000e+00            0.0000000             1.00000000
#> 10      t10                 NA           NA          0.000000e+00            0.0000000             1.00000000
#> 11      t11                 NA           NA          0.000000e+00            0.3300000             0.67000000
#> 12      t12                 NA           NA          7.569397e-04            0.3360094             0.66323371
#> 13      t13                 NA           NA          4.068674e-05            0.3302762             0.66968310
#> 14      t14                 NA           NA          0.000000e+00            1.0000000             0.00000000
#> 15      t15                 NA           NA          3.883633e-01            0.5926184             0.01901834
#> 16      t16                 NA           NA                    NA                   NA                     NA
#> 17      t17                 NA           NA                    NA                   NA                     NA
#> 18      t18                 NA           NA                    NA                   NA                     NA
pivot_traits(tr3, what = "sd")[1:5, -2]
#>   taxon_id cell_biovolume_um3    colonial voltinism.semivoltine voltinism.univoltine voltinism.multivoltine
#> 1      t01          0.4033844 0.180918003                    NA                   NA                     NA
#> 2      t02          0.4033844 0.064540540                    NA                   NA                     NA
#> 3      t03          0.5740996 0.038401782                    NA                   NA                     NA
#> 4      t04          0.4033844 0.001228072                    NA                   NA                     NA
#> 5      t05          0.5729354 0.063696670                    NA                   NA                     NA
cite_sources(tr)[, c("source_id", "licence", "n_values")]
#>                  source_id      licence n_values
#> 1     amador_invertebrates    CC BY 4.0      100
#> 2             beisner_2021    CC BY 4.0        6
#> 3              brosse_2021    CC BY 4.0        9
#> 4        froese_pauly_2026 CC BY-NC 4.0       18
#> 5    laplace_treyture_2021   etalab 2.0      245
#> 6  obertegger_wallace_2023    CC BY 4.0       13
#> 7            oliveira_2017    CC BY 4.0       17
#> 8        rimet_druart_2018    CC BY 4.0       95
#> 9         sarremejane_2020      CC0 1.0       51
#> 10            trochet_2014    CC BY 4.0       15
```

Joint draws of all the values, with the errors that the models share
between taxa of the same branch, to carry the uncertainty of the traits
to an analysis (compute it in each draw);
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
gives one row per draw and taxon:

``` r

sim <- simulate(tr3, nsim = 100, seed = 1)
sim
#> <btrets_simulation> 100 joint draws of 74 values (40 estimated) of 18 taxa and 3 traits
#>   max_level = root; reference 0.6.0 (COL26.10 XR); seed 1
#> as.data.frame() gives one row per value and draw, pivot_traits() one row per draw and taxon; x$values holds the draws
head(pivot_traits(sim)[, -3], 4)
#>   draw taxon_id cell_biovolume_um3 colonial voltinism.semivoltine voltinism.univoltine voltinism.multivoltine
#> 1    1      t01           214.9418        1                    NA                   NA                     NA
#> 2    1      t02           190.0733        1                    NA                   NA                     NA
#> 3    1      t03          3472.0499        0                    NA                   NA                     NA
#> 4    1      t04         77531.5774        0                    NA                   NA                     NA
```

The vignette
[`vignette("btrets")`](https://stable-uv.github.io/btrets/articles/btrets.md)
goes through the same workflow step by step;
[`vignette("azoxystrobin")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md)
takes the traits of the taxa of a mesocosm experiment to their
functional diversity and to the effects of a fungicide, with the
uncertainty of the traits; and
[`vignette("validation")`](https://stable-uv.github.io/btrets/articles/validation.md)
shows how well the values and their intervals hold.

## Methods and decisions

- **Models.** For each trait, and each category or modality of the
  categorical and fuzzy-coded traits, a hierarchical model is fitted to
  the records of the sources when the reference is built (`data-raw/` in
  the source repository): the value of a record (its log10 for the
  continuous traits averaged with geometric means; 0 or 1, the indicator
  of a category or the affinity for the others) is the sum of an
  intercept and random effects of its kingdom, phylum, class, order,
  family, genus and species, for the levels that add at least ten taxa
  to the level above (the level above them with fewer has fixed
  intercepts), plus the variation between records of a taxon when 30 or
  more records repeat a taxon and they are at least a tenth of the taxa
  (otherwise the records of a taxon are averaged and taken as known).
  The variances are fitted by REML, and the estimates of the nodes and
  their conditional variances are the BLUPs and Henderson’s prediction
  error variances, computed exactly on the tree of the taxa (the same as
  *lme4*, Bates et al. 2015). A trait fed by several sources pools their
  records.
- **Predictions.** For a taxon,
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
  takes the first node with data from its own rank up (to `max_level`,
  by default the root): its mean is the estimate of that node (the mean
  of its own records, for a taxon with records), and its variance adds
  the conditional variance of the node, the variance of each level below
  the node (its own genus and species, when they have no data) and the
  variation between records of a taxon. A relative across a level whose
  variation the data cannot estimate gives no value. For binary,
  categorical and fuzzy-coded traits, the variances of the levels below
  the node and between records scale with *p*(1 − *p*) of the node, as
  in a binomial variable. `sd`, `lower`, `upper` and `uncertainty` carry
  this; the categories and modalities of a taxon sum to 1.
- **Joint draws.** [`simulate()`](https://rdrr.io/r/stats/simulate.html)
  draws the values of all the taxa at once: the nodes from the root
  down, each given its parent, as in the model, so that taxa estimated
  from the same nodes covary; normal on the scale of the model for
  continuous traits, beta for binary traits and Dirichlet for the
  categories and modalities of a taxon.
- **Missing values.** A trait without data is never filled with zeros:
  it is a row with `value = NA`, `status` (`"not_estimable"` or
  `"not_applicable"`) and `reason`.
- **Taxonomy.** Names are matched with the Catalogue of Life eXtended
  Release by
  [`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
  (from *bmassa*), and nodes by level, name and kingdom.
- **Sources**
  ([`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)):
  - phytoplankton: Rimet and Druart (2018) (cell dimensions and
    biovolume, colonies, motility, trophic mode, functional groups of
    Reynolds, Padisák and Kruk, Brettum index weights) and
    Laplace-Treyture et al. (2021) (French water bodies: life form,
    geometric forms, cell dimensions and biovolumes, size classes,
    flagella, aerotopes and other structures, pigments, potential
    toxins, reproduction, trophic state, functional groups);
  - zooplankton: crustaceans of Canadian lakes (LakePulse, Beisner et
    al. 2021: feeding type, lake zone, trophic group) and the 138 genera
    of rotifers of Obertegger and Wallace (2023) (habitat, trophi,
    lorica, foot, corona, feeding classifications);
  - invertebrates: a compilation of fuzzy-coded traits of genera (Tachet
    et al. 2010, PondFX, Poff et al. 2006, other sources and expert
    consultation), for zooplankton and macroinvertebrates, and DISPERSE
    (Sarremejane et al. 2020: dispersal traits of European aquatic
    macroinvertebrates);
  - fish: FishBase (Froese and Pauly 2026, release 06/2026, read with
    *rfishbase*, Boettiger et al. 2012: length, weight, longevity,
    salinity, position in the water column, migration, body shape,
    trophic level, feeding, reproductive guilds, parental care,
    fertilization, and the studies of maturity, growth and fecundity of
    the 20 175 species of fresh and brackish waters; licence CC BY-NC
    4.0, non-commercial use only) and FISHMORPH (Brosse et al. 2021:
    nine morphological ratios of 8 342 freshwater species);
  - amphibians: AmphiBIO (Oliveira et al. 2017: ecology, size, life
    history and development of 6 776 species) and the European
    amphibians of Trochet et al. (2014) (size, eggs, larvae, clutch,
    diets, locomotion).

  Traits with the same definition in two sources are one trait (the cell
  biovolume, flagella, trophic mode and functional groups of Padisák et
  al. in the phytoplankton); traits coded with other classes or by
  sources that compile the same literature are kept apart. Rows of the
  sources that are not taxa (cysts, single cells of colonial taxa, size
  groups, copepodids) are left out; `data-raw/derived/` lists every
  decision.

## Status

The values of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
were checked against the original files of the ten sources, read and
averaged by hand outside the package (`dev/validation/results.md`). The
fits of the models agree with *lme4*, and the estimates and variances of
the nodes with *lme4* and Henderson’s equations and with a dense
calculation (`dev/validation/check_model.md`). Leaving out taxa one at a
time, 95.1% of the values of 46 continuous traits fell inside their 95%
intervals, and 23 of the 26 cell biovolumes measured in Tuesday Lake
(Michigan), a lake that is not in the data, inside theirs; with the
variance function, the intervals of the binary traits and of the
categories and modalities hold 90 to 99% of the taxa left out at every
probability, where the same variances at every probability held 82 to
84% between 0.2 and 0.8
([`vignette("validation")`](https://stable-uv.github.io/btrets/articles/validation.md)).
Version 0.6.0, experimental and not on CRAN.

## References

- Bates D, Mächler M, Bolker B, Walker S (2015). Fitting linear
  mixed-effects models using *lme4*. *Journal of Statistical Software*
  67(1), 1-48. <https://doi.org/10.18637/jss.v067.i01>
- Boettiger C, Temple Lang D, Wainwright PC (2012). *rfishbase*:
  exploring, manipulating and visualizing FishBase data from R. *Journal
  of Fish Biology* 81(6), 2030-2039.
  <https://doi.org/10.1111/j.1095-8649.2012.03464.x>

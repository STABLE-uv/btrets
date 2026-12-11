# Traits of aquatic taxa with btrets

This vignette goes through the workflow of *btrets* with the example
list of the package, a mixed community of phytoplankton, zooplankton,
macroinvertebrates, a fish, an amphibian and a bacterium, and explains
the decisions behind each value.

``` r

library(btrets)
```

## 1. The list of taxa

The functions take a table with one row per taxon: an identifier
(`taxon_id`), its broad group (`broad_group`) and its classification in
the Catalogue of Life eXtended Release (COL XR), in the columns
`kingdom` to `species`.
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
builds that table from the names of a survey, querying the COL XR
through the GBIF API (it needs internet, so it is not run here):

``` r

survey <- data.frame(
  taxon_id = c("s1", "s2", "s3"),
  broad_group = c("phytoplankton", "zooplankton", "macroinvertebrate"),
  scientific_name = c("Asterionella formosa", "Daphnia magna", "Baetidae")
)
taxa <- standardize_taxa(survey)
```

`example_taxa` is such a table, built with
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
(COL26.10 XR):

``` r

example_taxa[, c("taxon_id", "broad_group", "scientific_name", "col_rank", "genus", "family")]
#>    taxon_id       broad_group              scientific_name   col_rank            genus
#> 1       t01     phytoplankton         Asterionella formosa    species     Asterionella
#> 2       t02     phytoplankton       Microcystis aeruginosa    species      Microcystis
#> 3       t03     phytoplankton               Cyclotella sp.      genus       Cyclotella
#> 4       t04     phytoplankton        Ceratium hirundinella    species         Ceratium
#> 5       t05     phytoplankton          Staurastrum gracile    species      Staurastrum
#> 6       t06       zooplankton                Daphnia magna    species          Daphnia
#> 7       t07       zooplankton         Keratella cochlearis    species        Keratella
#> 8       t08       zooplankton      Acanthocyclops robustus subspecies   Acanthocyclops
#> 9       t09       zooplankton          Paramecium caudatum    species       Paramecium
#> 10      t10 macroinvertebrate               Gammarus pulex    species         Gammarus
#> 11      t11 macroinvertebrate          Chironomus plumosus    species       Chironomus
#> 12      t12 macroinvertebrate        Centroptilum luteolum    species     Centroptilum
#> 13      t13 macroinvertebrate                 Chironomidae     family             <NA>
#> 14      t14 macroinvertebrate               Physella acuta    species         Physella
#> 15      t15 macroinvertebrate     Potamopyrgus antipodarum    species     Potamopyrgus
#> 16      t16              fish          Squalius pyrenaicus    species         Squalius
#> 17      t17         amphibian            Pelophylax perezi    species       Pelophylax
#> 18      t18  bacterioplankton Polynucleobacter necessarius    species Polynucleobacter
#>               family
#> 1     Fragilariaceae
#> 2     Microcystaceae
#> 3  Stephanodiscaceae
#> 4        Ceratiaceae
#> 5       Desmidiaceae
#> 6         Daphniidae
#> 7       Brachionidae
#> 8         Cyclopidae
#> 9       Parameciidae
#> 10        Gammaridae
#> 11      Chironomidae
#> 12          Baetidae
#> 13      Chironomidae
#> 14          Physidae
#> 15          Tateidae
#> 16        Cyprinidae
#> 17           Ranidae
#> 18  Burkholderiaceae
```

## 2. What the reference holds

``` r

get_reference()
#> <btrets_reference> data version 0.6.0, built on 2026-12-11; taxonomy of the COL26.10 XR
#>   rimet_druart_2018        1144 records; 19 traits (7 continuous, 5 binary, 6 categorical, 1 fuzzy) for phytoplankton
#>   amador_invertebrates      261 records; 10 traits (10 fuzzy) for zooplankton, macroinvertebrate
#>   laplace_treyture_2021     634 records; 49 traits (7 continuous, 28 binary, 13 categorical, 1 fuzzy) for phytoplankton
#>   beisner_2021              135 records;  3 traits (2 categorical, 1 fuzzy) for zooplankton
#>   obertegger_wallace_2023   138 records; 13 traits (3 binary, 9 categorical, 1 fuzzy) for zooplankton
#>   sarremejane_2020          477 records;  9 traits (9 fuzzy) for macroinvertebrate
#>   brosse_2021              8340 records;  9 traits (9 continuous) for fish
#>   oliveira_2017            6557 records; 17 traits (12 continuous, 5 fuzzy) for amphibian
#>   trochet_2014               86 records; 15 traits (7 continuous, 3 binary, 5 fuzzy) for amphibian
#>   froese_pauly_2026       41766 records; 18 traits (8 continuous, 1 binary, 8 categorical, 1 fuzzy) for fish
#> Nodes (trait x taxon): species 259027, genus 70998, family 17821, order 5877, class 1650, phylum 837, kingdom 414
#> Models: 471 (153 traits; one per category or modality of the categorical and fuzzy-coded traits)
lt <- list_traits()
groups <- c("phytoplankton", "zooplankton", "macroinvertebrate", "fish", "amphibian")
sapply(groups, function(g) table(factor(list_traits(g)$trait_type,
                                        levels = c("continuous", "binary", "categorical", "fuzzy"))))
#>             phytoplankton zooplankton macroinvertebrate fish amphibian
#> continuous             13           0                 0   17        19
#> binary                 32           3                 0    1         3
#> categorical            17          11                 0    8         0
#> fuzzy                   2          12                19    1        10
lt[lt$trait %in% c("cell_biovolume_um3", "life_form", "trophi_type", "dispersal_strategy"),
   c("trait", "trait_type", "unit", "modalities")]
#>                 trait  trait_type       unit
#> 5  cell_biovolume_um3  continuous        um3
#> 30          life_form categorical proportion
#> 79        trophi_type categorical proportion
#> 93 dispersal_strategy       fuzzy   affinity
#>                                                                           modalities
#> 5                                                                               <NA>
#> 30                                                              cell;colony;filament
#> 79 cardate;forcipate;fulcrate;incudate;malleate;malleoramate;ramate;uncinate;virgate
#> 93                       aquatic_passive;aquatic_active;aerial_passive;aerial_active
```

Traits are of four types: continuous (in their unit), binary (0 or 1 for
a record, a probability for a taxon), categorical (one category per
record, the probability of each category for a taxon) and fuzzy-coded
(affinities of a record to each modality, divided by their sum so that
each profile sums to 1). Continuous traits are modelled on the log10
scale (their means are geometric), except ratios, counts and positions
that can be 0 and the trophic level, modelled on the linear scale
(column `mean`):

``` r

table(lt$trait_type, lt$mean, useNA = "ifany")
#>              
#>               arithmetic geometric <NA>
#>   binary               0         0   37
#>   categorical          0         0   36
#>   continuous          10        36    0
#>   fuzzy                0         0   34
list_traits("fish")[, c("trait", "unit", "mean", "label")]
#>                             trait       unit       mean                           label
#> 1              max_body_length_cm         cm  geometric             Maximum body length
#> 2                 body_elongation      ratio  geometric                 Body elongation
#> 3           vertical_eye_position      ratio arithmetic           Vertical eye position
#> 4               relative_eye_size      ratio arithmetic               Relative eye size
#> 5              oral_gape_position      ratio arithmetic              Oral gape position
#> 6       relative_maxillary_length      ratio arithmetic       Relative maxillary length
#> 7              body_lateral_shape      ratio arithmetic              Body lateral shape
#> 8  pectoral_fin_vertical_position      ratio arithmetic  Pectoral fin vertical position
#> 9               pectoral_fin_size      ratio arithmetic               Pectoral fin size
#> 10     caudal_peduncle_throttling      ratio arithmetic      Caudal peduncle throttling
#> 11               salinity_habitat   affinity       <NA>         Salinity of the habitat
#> 12               vertical_habitat proportion       <NA>    Position in the water column
#> 13                     body_shape proportion       <NA>                      Body shape
#> 14                  trophic_level      level arithmetic                   Trophic level
#> 15              feeding_type_fish proportion       <NA>                    Feeding type
#> 16             reproductive_guild proportion       <NA>              Reproductive guild
#> 17                 spawning_guild proportion       <NA>                  Spawning guild
#> 18         parental_care_provider proportion       <NA> Parent that cares for the young
#> 19                  fertilization proportion       <NA>                   Fertilization
#> 20                      migration proportion       <NA>                       Migration
#> 21          length_at_maturity_cm         cm  geometric        Length at first maturity
#> 22           growth_coefficient_k     1/year  geometric            Growth coefficient K
#> 23                fecundity_max_n      count  geometric      Maximum absolute fecundity
#> 24                body_mass_max_g          g  geometric         Maximum adult body mass
#> 25                longevity_max_y      years  geometric               Maximum longevity
#> 26              age_at_maturity_y      years  geometric                 Age at maturity
#> 27                  parental_care proportion       <NA>                   Parental care
```

Some traits are fed by more than one source, when their definitions
agree (`source_id` lists them): the records of both sources are pooled.

``` r

lt[grepl(";", lt$source_id), c("trait", "source_id")]
#>                        trait                                     source_id
#> 5         cell_biovolume_um3       rimet_druart_2018;laplace_treyture_2021
#> 10              trophic_mode       rimet_druart_2018;laplace_treyture_2021
#> 12  functional_group_padisak       rimet_druart_2018;laplace_treyture_2021
#> 15                flagellate       rimet_druart_2018;laplace_treyture_2021
#> 54                    lorica laplace_treyture_2021;obertegger_wallace_2023
#> 127          body_mass_max_g               oliveira_2017;froese_pauly_2026
#> 133          longevity_max_y               oliveira_2017;froese_pauly_2026
#> 143        age_at_maturity_y                trochet_2014;froese_pauly_2026
#> 150            parental_care                trochet_2014;froese_pauly_2026
```

## 3. Coverage before values

[`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
says, for each taxon and trait, from which level of the taxonomy the
value would come, without returning the values. By default
(`max_level = "root"`, as in *bmassa*), a value can come from any
relative: its uncertainty grows with the distance. A lower `max_level`
leaves the taxa with distant relatives without values:

``` r

check_coverage(example_taxa)
#> <btrets_coverage> 18 taxa, 597 combinations of taxon and trait; max_level = root
#>   phytoplankton      320 taxa x traits: species 188, genus 128, family 4
#>   bacterioplankton   no traits in the reference
#>   zooplankton        104 taxa x traits: species 6, genus 53, not estimable 45
#>   macroinvertebrate  114 taxa x traits: genus 63, family 38, order 10, not estimable 3
#>   fish               27 taxa x traits: species 24, genus 2, family 1
#>   amphibian          32 taxa x traits: species 30, genus 2
check_coverage(example_taxa, max_level = "genus")
#> <btrets_coverage> 18 taxa, 597 combinations of taxon and trait; max_level = genus
#>   phytoplankton      320 taxa x traits: species 188, genus 128, not estimable 4
#>   bacterioplankton   no traits in the reference
#>   zooplankton        104 taxa x traits: species 6, genus 53, not estimable 45
#>   macroinvertebrate  114 taxa x traits: genus 63, not estimable 51
#>   fish               27 taxa x traits: species 24, genus 2, not estimable 1
#>   amphibian          32 taxa x traits: species 30, genus 2
```

## 4. Means, standard deviations and where they come from

For each trait, and each category or modality of the categorical and
fuzzy-coded traits, the reference holds a hierarchical model fitted to
the records of the sources: the value of a record (its log10 for the
traits with geometric means) is the sum of an intercept and random
effects of its kingdom, phylum, class, order, family, genus and species,
plus the variation between records of a taxon. The variance components
show how the trait varies at each level:

``` r

cp <- get_reference()$components
cp[cp$trait == "cell_biovolume_um3", c("level", "role", "df", "variance")]
#>      level   role  df   variance
#> 33 kingdom   none   4 0.00000000
#> 34  phylum  fixed   5        Inf
#> 35   class random  11 0.12801308
#> 36   order random  49 0.08934871
#> 37  family random  71 0.08113106
#> 38   genus random 192 0.07023392
#> 39 species random 983 0.20952607
#> 40  within random 462 0.10847934
```

Only the levels that add at least ten taxa to the level above have
random effects (`role = "random"`); the level above them, when it holds
fewer taxa, has fixed intercepts (`"fixed"`: here the phyla of the
phytoplankton), and the variation between records of a taxon (`within`)
is estimated when 30 or more records repeat a taxon and they are at
least a tenth of the taxa of the lowest level.

``` r

tr <- get_traits(example_taxa)
#> Warning in get_traits(example_taxa): 48 of 597 combinations of taxon and trait could not
#> be estimated (no data up to the root, relatives too distant for the model, or a
#> classification that cannot be matched); see `status` and `reason`.
tr
#> <btrets_traits> 18 taxa, 153 traits; max_level = root, level = 0.95; reference 0.6.0 (COL26.10 XR)
#>   549 of 597 combinations of taxon and trait estimated (from species 248, genus 248, family 43, order 10)
#>   mean, sd and 95% prediction interval: from own records 363 (taken as known, sd = 0: 305), from relatives 186
#>   not estimable: 48
#>   not applicable (trait not defined for the broad group): 1
#> Use as.data.frame() for the table, pivot_traits() for one row per taxon and cite_sources() for the sources.
d <- as.data.frame(tr)
```

Each row carries a mean (`value`), a standard deviation (`sd`, on the
scale of the model given by `sd_scale`), a 95% prediction interval
(`lower`, `upper`), the components of the SD (`uncertainty`), the node
the value comes from (`match_level`, `match_name`), the records below it
(`n_records`) and the sources. *Microcystis aeruginosa* (`t02`) has
records of its own: its cell biovolume is the mean of its two records
(65.4 and 97 um3, geometric mean 79.7), and its SD is that of a new
record of the species: the variation between records of a taxon (between
sources, varieties or forms), which this trait estimates. *Staurastrum
gracile* (`t05`) has no record of its own: its value is the estimate of
the genus *Staurastrum*, and its SD adds the variation between species
of a genus:

``` r

d[d$taxon_id %in% c("t02", "t05") & d$trait == "cell_biovolume_um3",
  c("scientific_name", "value", "sd", "lower", "upper", "match_level", "n_records", "uncertainty")]
#>            scientific_name      value        sd     lower      upper match_level
#> 204 Microcystis aeruginosa   79.65812 0.4033844  12.90063   491.8686     species
#> 801    Staurastrum gracile 7156.72331 0.5729354 539.23928 94983.2303       genus
#>     n_records                         uncertainty
#> 204         2              parameter;within_taxon
#> 801        33 parameter;between_taxa;within_taxon
```

The further the relatives, the larger the SD. The maximum body length of
FishBase has one record per species, taken as known (`sd = 0`,
`uncertainty = "none"`); a species without data of a genus with data, a
new genus of the family and a new family of the order add, in turn, the
variation between species, genera and families:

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

Categorical and fuzzy-coded traits give one row per category or
modality, zeros included; the means of a taxon sum to 1, and each has
its own SD. *Centroptilum luteolum* (`t12`), with no data of its own nor
of its genus in the invertebrate traits, which are coded by genus
(`lowest_level = "genus"` in
[`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)),
takes the estimate of Baetidae, and its SDs add the variation between
genera of a family:

``` r

d[d$taxon_id == "t12" & d$trait == "max_body_size",
  c("modality", "value", "sd", "lower", "upper", "match_level", "match_name")]
#>      modality        value         sd     lower      upper match_level match_name
#> 1373     tiny 0.0003123125 0.02000424 0.0000000 0.03951991      family   Baetidae
#> 1374    small 0.8779614454 0.24794260 0.3920029 1.00000000      family   Baetidae
#> 1375   medium 0.1212544006 0.23046891 0.0000000 0.57296516      family   Baetidae
#> 1376    large 0.0004718415 0.05820976 0.0000000 0.11456087      family   Baetidae
```

The frog *Pelophylax perezi* (`t17`) has data of its own in two sources.
Its snout-to-vent length (Trochet et al. 2014) is the mean of two
records (*Pelophylax grafi*, a synonym of *P. perezi* in the COL XR,
counts as the same species), taken as known because that source gives
one record per species; its foraging strata (AmphiBIO), whose variation
between records of a species is estimated, have SDs:

``` r

d[d$taxon_id == "t17" & d$trait %in% c("foraging_stratum", "snout_vent_length_mm"),
  c("trait", "modality", "value", "sd", "n_records", "uncertainty", "sources")]
#>                     trait    modality    value sd n_records uncertainty       sources
#> 1708     foraging_stratum   fossorial  0.00000  0         1        none oliveira_2017
#> 1709     foraging_stratum terrestrial  0.50000  0         1        none oliveira_2017
#> 1710     foraging_stratum     aquatic  0.50000  0         1        none oliveira_2017
#> 1711     foraging_stratum    arboreal  0.00000  0         1        none oliveira_2017
#> 1742 snout_vent_length_mm        <NA> 71.94715  0         2        none  trochet_2014
```

The SDs of binary, categorical and fuzzy-coded traits scale with the
variance function of the node, *p*(1 − *p*) at its estimate: a taxon
whose relatives are all alike gets a small SD, one whose relatives are
split, the largest.
[`vignette("validation")`](https://stable-uv.github.io/btrets/articles/validation.md)
shows how well the SDs hold.

## 5. What cannot be estimated

A trait without data is never filled with zeros or with a substitute
value: it is a row with `value = NA`, a `status` and a `reason`. A value
also needs the variation of every level between the taxon and its
relatives: the crustacean *Daphnia magna* gets no traits of rotifers,
whose data hold a single phylum.
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
gives a single warning that summarizes them.

``` r

unique(d[d$status != "estimated", c("taxon_id", "scientific_name", "status", "reason")])
#>      taxon_id              scientific_name         status
#> 1026      t06                Daphnia magna  not_estimable
#> 1084      t07         Keratella cochlearis  not_estimable
#> 1167      t08      Acanthocyclops robustus  not_estimable
#> 1224      t09          Paramecium caudatum  not_estimable
#> 1225      t09          Paramecium caudatum  not_estimable
#> 1290      t10               Gammarus pulex  not_estimable
#> 1563      t14               Physella acuta  not_estimable
#> 1626      t15     Potamopyrgus antipodarum  not_estimable
#> 1781      t18 Polynucleobacter necessarius not_applicable
#>                                                                                                                     reason
#> 1026     its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla
#> 1084     its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla
#> 1167     its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla
#> 1224     its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla
#> 1225 its kingdom is not in the data of the trait, and the data of the trait cannot estimate the variation between kingdoms
#> 1290    its class is not in the data of the trait, and the data of the trait cannot estimate the variation between classes
#> 1563     its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla
#> 1626     its phylum is not in the data of the trait, and the data of the trait cannot estimate the variation between phyla
#> 1781                                                     no traits for the broad group 'bacterioplankton' in the reference
```

## 6. One row per taxon

[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
gives one row per taxon and one column per trait, or per modality of
categorical and fuzzy-coded traits, for analyses of functional
diversity: the means, or their SDs or the bounds of their intervals
(`what`). Values that could not be estimated stay `NA`.

``` r

tr2 <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "voltinism"))
pivot_traits(tr2)[example_taxa$taxon_id %in% c("t02", "t05", "t06", "t11", "t15"), -2]
#>    taxon_id cell_biovolume_um3 voltinism.semivoltine voltinism.univoltine
#> 2       t02           79.65812                    NA                   NA
#> 5       t05         7156.72331                    NA                   NA
#> 6       t06                 NA             0.0000000            0.0000000
#> 11      t11                 NA             0.0000000            0.3300000
#> 15      t15                 NA             0.3883633            0.5926184
#>    voltinism.multivoltine
#> 2                      NA
#> 5                      NA
#> 6              1.00000000
#> 11             0.67000000
#> 15             0.01901834
pivot_traits(tr2, what = "sd")[example_taxa$taxon_id %in% c("t02", "t05", "t06", "t11", "t15"), -2]
#>    taxon_id cell_biovolume_um3 voltinism.semivoltine voltinism.univoltine
#> 2       t02          0.4033844                    NA                   NA
#> 5       t05          0.5729354                    NA                   NA
#> 6       t06                 NA             0.0000000            0.0000000
#> 11      t11                 NA             0.0000000            0.0000000
#> 15      t15                 NA             0.4346146            0.3867521
#>    voltinism.multivoltine
#> 2                      NA
#> 5                      NA
#> 6               0.0000000
#> 11              0.0000000
#> 15              0.1491657
```

## 7. Uncertainty in an analysis

The values of taxa that share relatives rest on the estimates of the
same nodes, so their errors are correlated.
[`simulate()`](https://rdrr.io/r/stats/simulate.html) draws all the
values of a result at once, with the errors that the models share
between taxa: normal on the scale of the model for continuous traits
(lognormal values on the log10 scale), beta for binary traits and
Dirichlet for the categories and modalities of a taxon, which sum to 1
in every draw. Compute the quantity of interest in each draw, such as an
index of functional diversity, and summarise it over the draws;
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
gives one row per draw and taxon:

``` r

sim <- simulate(tr2, nsim = 200, seed = 1)
sim
#> <btrets_simulation> 200 joint draws of 56 values (35 estimated) of 18 taxa and 2 traits
#>   max_level = root; reference 0.6.0 (COL26.10 XR); seed 1
#> as.data.frame() gives one row per value and draw, pivot_traits() one row per draw and taxon; x$values holds the draws
w <- pivot_traits(sim)
w[w$taxon_id == "t15", -3][1:3, ]
#>    draw taxon_id cell_biovolume_um3 voltinism.semivoltine voltinism.univoltine
#> 15    1      t15                 NA             0.8226228           0.17737720
#> 33    2      t15                 NA             0.9480184           0.05198155
#> 51    3      t15                 NA             0.1546652           0.84533484
#>    voltinism.multivoltine
#> 15                      0
#> 33                      0
#> 51                      0
```

The draws have the means and the SDs of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md),
here those of the voltinism of *Potamopyrgus antipodarum* (`t15`), taken
from its order:

``` r

i <- sim$rows$taxon_id == "t15" & sim$rows$trait == "voltinism"
cbind(sim$rows[i, c("modality", "value", "sd")], mean_draws = rowMeans(sim$values[i, ]),
      sd_draws = apply(sim$values[i, ], 1, stats::sd))
#>        modality      value        sd mean_draws  sd_draws
#> 48  semivoltine 0.38836330 0.4346146 0.34685204 0.3812075
#> 49   univoltine 0.59261836 0.3867521 0.61936112 0.3930378
#> 50 multivoltine 0.01901834 0.1491657 0.03378684 0.1472042
```

[`vignette("azoxystrobin")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md)
does it for the functional diversity of a mesocosm experiment, with
tests pooled over the draws.

## 8. Sources

[`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)
lists the sources behind a result, with their licence and the number of
values (taxon by trait) each one contributed. The values that rest on
FishBase (licence CC BY-NC 4.0) may be used for non-commercial purposes
only, and FishBase asks that they be credited to the original references
of each record, given on its pages:

``` r

src <- cite_sources(tr)
src[, c("source_id", "doi", "licence", "n_values")]
#>                  source_id                        doi      licence n_values
#> 1     amador_invertebrates                       <NA>    CC BY 4.0      100
#> 2             beisner_2021     10.5281/zenodo.6209170    CC BY 4.0        6
#> 3              brosse_2021          10.1111/geb.13395    CC BY 4.0        9
#> 4        froese_pauly_2026                       <NA> CC BY-NC 4.0       18
#> 5    laplace_treyture_2021 10.1038/s41597-021-00814-0   etalab 2.0      245
#> 6  obertegger_wallace_2023          10.3390/w15081459    CC BY 4.0       13
#> 7            oliveira_2017     10.1038/sdata.2017.123    CC BY 4.0       17
#> 8        rimet_druart_2018       10.1051/limn/2018009    CC BY 4.0       95
#> 9         sarremejane_2020 10.1038/s41597-020-00732-7      CC0 1.0       51
#> 10            trochet_2014        10.3897/BDJ.2.e4123    CC BY 4.0       15
writeLines(src$citation)
#> Amador Crespo P (2026). Fuzzy-coded biological traits of freshwater invertebrate genera, compiled from Tachet et al. (2010), the PondFX database, Poff et al. (2006), other sources and expert consultation. Unpublished data set.
#> Beisner BE, Paquette C, Barnett A, Finlay K, Hebert M-P (2021). Zooplankton functional trait database for Canadian lakes (version 1). Zenodo.
#> Brosse S, Charpin N, Su G, Toussaint A, Herrera-R GA, Tedesco PA, Villeger S (2021). FISHMORPH: a global database on morphological traits of freshwater fishes. Global Ecology and Biogeography 30: 2330-2336.
#> Froese R, Pauly D (eds) (2026). FishBase. World Wide Web electronic publication, www.fishbase.org, version 06/2026.
#> Laplace-Treyture C, Derot J, Prevost E, Le Mat A, Jamoneau A (2021). Phytoplankton morpho-functional trait dataset from French water-bodies. Scientific Data 8: 40.
#> Obertegger U, Wallace RL (2023). Trait-based research on Rotifera: the holy grail or just messy? Water 15: 1459.
#> Oliveira BF, Sao-Pedro VA, Santos-Barrera G, Penone C, Costa GC (2017). AmphiBIO, a global database for amphibian ecological traits. Scientific Data 4: 170123.
#> Rimet F, Druart J-C (2018). A trait database for Phytoplankton of temperate lakes. Annales de Limnologie - International Journal of Limnology 54: 18.
#> Sarremejane R, Cid N, Stubbington R, Datry T, Alp M, Canedo-Arguelles M, Cordero-Rivera A, Csabai Z, Gutierrez-Canovas C, Heino J, Forcellini M, Millan A, Paillex A, Paril P, Polasek M, Tierno de Figueroa JM, Usseglio-Polatera P, Zamora-Munoz C, Bonada N (2020). DISPERSE, a trait database to assess the dispersal potential of European aquatic macroinvertebrates. Scientific Data 7: 386.
#> Trochet A, Moulherat S, Calvez O, Stevens V, Clobert J, Schmeller D (2014). A database of life-history traits of European amphibians. Biodiversity Data Journal 2: e4123.
```

## How the reference is built

The reference is built once from the original files of the sources
(scripts in `data-raw/` of the source repository). Rows of the sources
that are not taxa (cysts, single cells of colonial taxa, size groups,
copepodids) are left out. Each name is matched with the COL XR by
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md);
names that the COL XR does not accept as species, and records compared
with a species (“cf.”), count as species of their genus without being
matched by name. Varieties and forms are records of their species, and
records coded at the level of a subfamily or tribe (in DISPERSE) records
of their family. Every record has a path from the kingdom to the
species: a rank missing in the middle of a classification is a node of
its own, and a record identified above the species (“Genus sp.”, or a
genus coded as a whole) is a species of its own, unknown, of its taxon.

The variance components of each model are fitted by REML, computing the
restricted likelihood exactly on the tree of the taxa; the fits are
those of *lme4* (Bates et al. 2015), which cannot fit the many
categories whose records of a taxon never differ. The estimate of each
node and its conditional variance (the BLUP of the path from the root
and Henderson’s prediction error variance) are also computed exactly on
the tree; a node of the lowest level resolved by a trait keeps the mean
of its own records. The categories and modalities of a trait are
estimated with the same weights (those of their variances summed), so
that they sum to 1 at every node.

For a taxon matched to a node, the variance of the prediction is the
conditional variance of the node, plus the variances of the levels below
the node (its own genus and species, when they have no data), plus the
variation between records of a taxon, when it is estimated. For binary,
categorical and fuzzy-coded traits these last two scale with the
variance function of the node, *p*(1 − *p*) at its estimate, over its
mean in the data (version 0.6.0). Leaving out taxa one at a time, about
95% of their values fell inside the 95% intervals predicted from their
relatives, at every probability
([`vignette("validation")`](https://stable-uv.github.io/btrets/articles/validation.md)).
The joint draws of [`simulate()`](https://rdrr.io/r/stats/simulate.html)
use the weight of each node in the estimate of its children, from the
same calculation on the tree.

## References

- Bates D, Mächler M, Bolker B, Walker S (2015). Fitting linear
  mixed-effects models using *lme4*. *Journal of Statistical Software*
  67(1), 1-48. <https://doi.org/10.18637/jss.v067.i01>

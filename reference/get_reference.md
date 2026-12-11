# Reference tables of the traits

`get_reference()` returns the tables from which
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
takes its values: the vocabulary of traits and modalities, the nodes of
the taxonomy with the estimates of the models of the traits, the
variance components of those models, the harmonized records of the
sources to which they were fitted, and the sources. Use it to inspect
what a value rests on.

## Usage

``` r
get_reference()
```

## Value

A list of class `btrets_reference` with these data frames (and a list):

- `traits`: one row per trait: `trait`, `trait_type` (`"continuous"`,
  `"binary"`, `"categorical"` or `"fuzzy"`), `unit`, `mean` (continuous
  traits: `"geometric"` or `"arithmetic"`), `broad_groups` (the broad
  groups the trait is defined for, separated by `;`), `source_id` (the
  sources that feed the trait, separated by `;`), `label`, `definition`,
  `scale` of the model (`"log10"` for the continuous traits with
  geometric means, `"linear"` for the others), `lowest_level` (the
  lowest level with random intercepts in the model: the data do not
  resolve the levels below it), `within_taxon` (whether the variation
  between records of a taxon is estimated), and the number of records,
  species and genera with data (`n_records`, `n_species`, `n_genera`).

- `modalities`: the categories of the categorical traits and the
  modalities of the fuzzy-coded traits: `trait`, `modality`, `label` and
  `position` (order within the trait).

- `nodes`: one row per trait and node of the taxonomy with data, from
  the kingdom down to `lowest_level`, and a root per trait: `node_id`,
  `trait`, `level` (`"species"`, `"genus"`, `"family"`, `"order"`,
  `"class"`, `"phylum"`, `"kingdom"` or `"root"`), `name` (`"all"` for
  the root), `kingdom`, `path` (names from the kingdom down to the node,
  separated by `|`), `value` (the estimate of the model for the node, or
  the mean of its own records for the nodes of `lowest_level`, on the
  scale of the trait: \\10^\eta\\ on the log10 scale, the geometric
  mean; the arithmetic mean or the probability of a binary trait on the
  linear scale; `NA` for categorical and fuzzy-coded traits, whose
  estimates are in `node_values`), `pev` (its conditional variance, on
  the scale of the model), `b` (the weight of the estimate of its parent
  in its own, for the joint draws of
  [simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md):
  given the parent, the node has mean `value` + `b` (parent - its
  `value`) and variance `pev` - `b`^2 `pev` of the parent; 0 at the
  level with fixed intercepts and for the nodes that keep the mean of
  their own records; `NA` at the root), `vfun` (binary traits: the
  variance function of the node, \\p(1-p)\\ at its estimate, at least
  \\10^{-6}\\, which scales the variances of the levels below it; see
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)),
  `estimable` (`FALSE` above the level with fixed intercepts, where the
  model gives no estimate), `n_records` (records below the node),
  `resolution` (taxonomic levels at which the sources resolved the data
  below the node, separated by `;`; `"tribe"` and `"subfamily"` for data
  coded at those levels, records of their family; `"unknown"` for data
  from expert consultation) and `sources` (`source_id`, separated by
  `;`).

- `node_values`: the estimates (`value`, between 0 and 1), conditional
  variances (`pev`) and variance functions (`vfun`) of the categories
  and modalities of the categorical and fuzzy-coded traits by node
  (`node_id`) and `modality`; modalities without a row have estimate 0
  and variance 0 (an observed 0 taken as known).

- `components`: the variance components of the models: one row per
  `trait`, `modality` (`NA` for continuous and binary traits) and
  `level` (`"kingdom"` to `"species"`, and `"within"`, the variation
  between records of a taxon), with `role` (`"random"`, `"fixed"`,
  `"none"`: a level whose variation cannot be estimated, or `"finer"`:
  below the lowest random level), `df` (nodes that the level adds to the
  level above; for `"within"`, records minus nodes of the lowest random
  level), `variance` (on the scale of the model; `Inf` for the fixed
  level) and, for the random levels of binary, categorical and
  fuzzy-coded traits, `vmean`: the mean of the variance function over
  the parents of the nodes of the level (for `"within"`, over the taxa
  of the records), by which the variance function of a node is divided
  to scale the variance of the level below it (see
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)).

- `records`: the harmonized records: `record_id`, `trait`, `modality`
  and `value` (continuous traits in their unit; binary traits 0 or 1;
  categorical traits 1 for the category of the record; fuzzy-coded
  traits the affinities of the source divided by their sum).

- `record_taxa`: one row per record: `record_id`, `source_id`,
  `broad_group`, `original_name` (as in the source), `query` (the name
  looked up), `col_id`, `col_name`, `level` and the classification
  (`kingdom` to `species`) in the Catalogue of Life eXtended Release,
  `resolution`, `match_type` and `note` (of
  [`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)).

- `sources`: `source_id`, `citation`, `doi`, `licence`.

- `info`: `data_version`, `built_on`, `col_release` (release of the
  Catalogue of Life eXtended Release used for the taxonomy) and
  `r_version`.

## Details

The tables were built outside the package (`data-raw/` in the source
repository): each source is read and harmonized to the vocabulary of the
package, and its names are matched with the Catalogue of Life eXtended
Release by
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md).
For each trait (and each category or modality), a hierarchical model
with random intercepts for the nested taxonomic levels (see
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md))
was fitted by REML (Patterson and Thompson 1971) to the records of all
its sources (a trait fed by several sources pools their records). The
restricted likelihood was computed exactly on the tree of the taxa, as
the likelihood with flat priors on the fixed intercepts (Harville 1974):
the fits are those of *lme4* (Bates et al. 2015), which cannot fit the
many categories and modalities whose records of a taxon never differ
(their variation between records is then 0). Every record has a path
from the kingdom to the species: a rank missing in the middle of a
classification is a node of its own, and a record identified above the
species (such as "Navicula sp.", or a genus coded as a whole) is a
species of its own, unknown, of its taxon. The estimate of every node
and its conditional variance were then computed exactly on the tree of
the taxa (the BLUPs of the model with the GLS estimates of the fixed
intercepts, and their prediction error variances, Henderson 1975).

## References

Patterson HD, Thompson R (1971). Recovery of inter-block information
when block sizes are unequal. *Biometrika* 58: 545-554.
[doi:10.1093/biomet/58.3.545](https://doi.org/10.1093/biomet/58.3.545)

Harville DA (1974). Bayesian inference for variance components using
only error contrasts. *Biometrika* 61: 383-385.
[doi:10.1093/biomet/61.2.383](https://doi.org/10.1093/biomet/61.2.383)

Henderson CR (1975). Best linear unbiased estimation and prediction
under a selection model. *Biometrics* 31: 423-447.
[doi:10.2307/2529430](https://doi.org/10.2307/2529430)

Bates D, Mächler M, Bolker B, Walker S (2015). Fitting linear
mixed-effects models using *lme4*. *Journal of Statistical Software*
67(1): 1-48.
[doi:10.18637/jss.v067.i01](https://doi.org/10.18637/jss.v067.i01)

## Examples

``` r
ref <- get_reference()
ref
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
ref$traits[, c("trait", "trait_type", "unit", "lowest_level", "n_species")]
#>                              trait  trait_type       unit lowest_level
#> 1                   cell_length_um  continuous         um      species
#> 2                    cell_width_um  continuous         um      species
#> 3                cell_thickness_um  continuous         um      species
#> 4                 cell_surface_um2  continuous        um2      species
#> 5               cell_biovolume_um3  continuous        um3      species
#> 6                 cells_per_colony  continuous      cells      species
#> 7          max_linear_dimension_um  continuous         um      species
#> 8                       cell_shape categorical proportion      species
#> 9                    size_fraction categorical proportion      species
#> 10                    trophic_mode categorical proportion      species
#> 11       functional_group_reynolds categorical proportion      species
#> 12        functional_group_padisak categorical proportion      species
#> 13                       mbfg_kruk categorical proportion      species
#> 14                          motile      binary proportion      species
#> 15                      flagellate      binary proportion      species
#> 16                           raphe      binary proportion      species
#> 17                        colonial      binary proportion      species
#> 18                     filamentous      binary proportion      species
#> 19      trophic_preference_brettum       fuzzy   affinity      species
#> 20                   max_body_size       fuzzy   affinity        genus
#> 21                     respiration       fuzzy   affinity        genus
#> 22             life_cycle_duration       fuzzy   affinity        genus
#> 23          temperature_preference       fuzzy   affinity        genus
#> 24                  sclerotization       fuzzy   affinity        genus
#> 25                       voltinism       fuzzy   affinity        genus
#> 26           adult_flying_strength       fuzzy   affinity        genus
#> 27                drift_occurrence       fuzzy   affinity        genus
#> 28               crawling_capacity       fuzzy   affinity        genus
#> 29                swimming_ability       fuzzy   affinity        genus
#> 30                       life_form categorical proportion      species
#> 31             life_form_secondary categorical proportion      species
#> 32               cell_form_phytobs categorical proportion      species
#> 33         individual_form_phytobs categorical proportion      species
#> 34               cell_width_min_um  continuous         um      species
#> 35               cell_width_max_um  continuous         um      species
#> 36              cell_length_min_um  continuous         um      species
#> 37              cell_length_max_um  continuous         um      species
#> 38        individual_biovolume_um3  continuous        um3      species
#> 39         size_class_min_sieburth categorical proportion      species
#> 40         size_class_max_sieburth categorical proportion      species
#> 41           size_class_ignatiades categorical proportion      species
#> 42               motile_or_buoyant      binary proportion      species
#> 43                 flagella_number  continuous      count      species
#> 44                       aerotopes      binary proportion      species
#> 45            contractile_vacuoles      binary proportion      species
#> 46                        mucilage      binary proportion      species
#> 47                        akinetes      binary proportion      species
#> 48                     heterocytes      binary proportion      species
#> 49                           cysts      binary proportion      species
#> 50                        plastids      binary proportion      species
#> 51                          sheath      binary proportion      species
#> 52                         tractus      binary proportion      species
#> 53              siliceous_skeleton      binary proportion      species
#> 54                          lorica      binary proportion      species
#> 55                 external_plates      binary proportion      species
#> 56                          scales      binary proportion      species
#> 57                   ornamentation      binary proportion      species
#> 58                   protuberances      binary proportion      species
#> 59                   chlorophyll_b      binary proportion      species
#> 60                   chlorophyll_c      binary proportion      species
#> 61                    xanthophylls      binary proportion      species
#> 62                     phycobilins      binary proportion      species
#> 63                 toxin_potential      binary proportion      species
#> 64           microcystin_potential      binary proportion      species
#> 65            anatoxin_a_potential      binary proportion      species
#> 66          anatoxin_a_s_potential      binary proportion      species
#> 67    cylindrospermopsin_potential      binary proportion      species
#> 68             saxitoxin_potential      binary proportion      species
#> 69                  bmaa_potential      binary proportion      species
#> 70               protuberance_type categorical proportion      species
#> 71               protuberance_size categorical proportion      species
#> 72               reproduction_mode       fuzzy   affinity      species
#> 73                      water_type categorical proportion      species
#> 74        trophic_state_preference categorical proportion      species
#> 75         feeding_type_crustacean categorical proportion      species
#> 76                       lake_zone categorical proportion      species
#> 77       trophic_group_zooplankton       fuzzy   affinity      species
#> 78                 habitat_rotifer categorical proportion        genus
#> 79                     trophi_type categorical proportion        genus
#> 80               predation_defence      binary proportion        genus
#> 81                            foot      binary proportion        genus
#> 82                     corona_type categorical proportion        genus
#> 83            feeding_mode_rotifer categorical proportion        genus
#> 84           trophic_group_karabin categorical proportion        genus
#> 85       feeding_mechanism_monakov categorical proportion        genus
#> 86      food_particle_size_monakov categorical proportion        genus
#> 87                    diet_monakov       fuzzy   affinity        genus
#> 88            feeding_type_palazzo categorical proportion        genus
#> 89           feeding_niche_gilbert categorical proportion        genus
#> 90          max_body_size_disperse       fuzzy   affinity        genus
#> 91    life_cycle_duration_disperse       fuzzy   affinity        genus
#> 92    reproductive_cycles_disperse       fuzzy   affinity        genus
#> 93              dispersal_strategy       fuzzy   affinity        genus
#> 94                 adult_life_span       fuzzy   affinity        genus
#> 95              female_wing_length       fuzzy   affinity        genus
#> 96                  wing_pair_type       fuzzy   affinity        genus
#> 97              lifelong_fecundity       fuzzy   affinity        genus
#> 98                drift_propensity       fuzzy   affinity        genus
#> 99              max_body_length_cm  continuous         cm      species
#> 100                body_elongation  continuous      ratio      species
#> 101          vertical_eye_position  continuous      ratio      species
#> 102              relative_eye_size  continuous      ratio      species
#> 103             oral_gape_position  continuous      ratio      species
#> 104      relative_maxillary_length  continuous      ratio      species
#> 105             body_lateral_shape  continuous      ratio      species
#> 106 pectoral_fin_vertical_position  continuous      ratio      species
#> 107              pectoral_fin_size  continuous      ratio      species
#> 108     caudal_peduncle_throttling  continuous      ratio      species
#> 109               salinity_habitat       fuzzy   affinity      species
#> 110               vertical_habitat categorical proportion      species
#> 111                     body_shape categorical proportion      species
#> 112                  trophic_level  continuous      level      species
#> 113              feeding_type_fish categorical proportion      species
#> 114             reproductive_guild categorical proportion      species
#> 115                 spawning_guild categorical proportion      species
#> 116         parental_care_provider categorical proportion      species
#> 117                  fertilization categorical proportion      species
#> 118                      migration categorical proportion      species
#> 119          length_at_maturity_cm  continuous         cm      species
#> 120           growth_coefficient_k  continuous     1/year      species
#> 121                fecundity_max_n  continuous      count      species
#> 122               foraging_stratum       fuzzy   affinity      species
#> 123                     diet_items       fuzzy   affinity      species
#> 124                  diel_activity       fuzzy   affinity      species
#> 125              seasonal_activity       fuzzy   affinity      species
#> 126             developmental_mode       fuzzy   affinity      species
#> 127                body_mass_max_g  continuous          g      species
#> 128               body_size_max_mm  continuous         mm      species
#> 129          age_at_maturity_min_y  continuous      years      species
#> 130          age_at_maturity_max_y  continuous      years      species
#> 131        size_at_maturity_min_mm  continuous         mm      species
#> 132        size_at_maturity_max_mm  continuous         mm      species
#> 133                longevity_max_y  continuous      years      species
#> 134              litter_size_min_n  continuous      count      species
#> 135              litter_size_max_n  continuous      count      species
#> 136   reproductive_output_per_year  continuous      count      species
#> 137          offspring_size_min_mm  continuous         mm      species
#> 138          offspring_size_max_mm  continuous         mm      species
#> 139              sexual_dimorphism      binary proportion      species
#> 140                    body_mass_g  continuous          g      species
#> 141           snout_vent_length_mm  continuous         mm      species
#> 142                total_length_mm  continuous         mm      species
#> 143              age_at_maturity_y  continuous      years      species
#> 144                  clutch_size_n  continuous      count      species
#> 145                egg_diameter_mm  continuous         mm      species
#> 146       size_at_metamorphosis_mm  continuous         mm      species
#> 147                egg_laying_mode       fuzzy   affinity      species
#> 148               oviposition_site       fuzzy   affinity      species
#> 149             explosive_breeding      binary proportion      species
#> 150                  parental_care      binary proportion      species
#> 151                  diet_juvenile       fuzzy   affinity      species
#> 152                     diet_adult       fuzzy   affinity      species
#> 153                locomotion_mode       fuzzy   affinity      species
#>     n_species
#> 1         857
#> 2         857
#> 3         857
#> 4         856
#> 5        1032
#> 6         857
#> 7         857
#> 8         857
#> 9         857
#> 10       1032
#> 11        311
#> 12        839
#> 13        798
#> 14        857
#> 15       1032
#> 16        857
#> 17        857
#> 18        857
#> 19        124
#> 20          0
#> 21          0
#> 22          0
#> 23          0
#> 24          0
#> 25          0
#> 26          0
#> 27          0
#> 28          0
#> 29          0
#> 30        469
#> 31        469
#> 32        462
#> 33        329
#> 34        469
#> 35        469
#> 36        469
#> 37        469
#> 38        373
#> 39        469
#> 40        469
#> 41        469
#> 42        469
#> 43        469
#> 44        469
#> 45        469
#> 46        469
#> 47        469
#> 48        469
#> 49        469
#> 50        469
#> 51        469
#> 52        469
#> 53        469
#> 54        469
#> 55        469
#> 56        469
#> 57        469
#> 58        469
#> 59        469
#> 60        469
#> 61        469
#> 62        469
#> 63        469
#> 64        469
#> 65        469
#> 66        469
#> 67        469
#> 68        469
#> 69        469
#> 70        469
#> 71        469
#> 72        469
#> 73        469
#> 74        358
#> 75        107
#> 76        107
#> 77        107
#> 78          0
#> 79          0
#> 80          0
#> 81          0
#> 82          0
#> 83          0
#> 84          0
#> 85          0
#> 86          0
#> 87          0
#> 88          0
#> 89          0
#> 90          0
#> 91          0
#> 92          0
#> 93          0
#> 94          0
#> 95          0
#> 96          0
#> 97          0
#> 98          0
#> 99      18557
#> 100      8290
#> 101      8259
#> 102      8264
#> 103      8265
#> 104      7511
#> 105      8283
#> 106      8231
#> 107      7727
#> 108      7859
#> 109     20123
#> 110     20123
#> 111     20122
#> 112      3900
#> 113      3222
#> 114      5449
#> 115      4715
#> 116       563
#> 117      5519
#> 118      2817
#> 119      1046
#> 120      1250
#> 121      1177
#> 122      6101
#> 123      1230
#> 124      2206
#> 125       999
#> 126      5537
#> 127      2612
#> 128      5102
#> 129       378
#> 130       378
#> 131       246
#> 132       247
#> 133      1245
#> 134      1605
#> 135      1605
#> 136      4357
#> 137      1322
#> 138      1322
#> 139        64
#> 140        56
#> 141        72
#> 142        76
#> 143       759
#> 144        77
#> 145        62
#> 146        65
#> 147        65
#> 148        67
#> 149        66
#> 150      3128
#> 151        64
#> 152        63
#> 153        56
head(ref$nodes[ref$nodes$level == "family", c("trait", "name", "value", "pev", "n_records")])
#>               trait                   name    value         pev n_records
#> 1143 cell_length_um         Chroococcaceae 5.379093 0.013393754        11
#> 1144 cell_length_um       Cyanothrichaceae 5.410280 0.022201045         1
#> 1145 cell_length_um     Gomphosphaeriaceae 4.786096 0.017426309         4
#> 1146 cell_length_um         Microcystaceae 2.880675 0.003415729        60
#> 1147 cell_length_um Chroococcidiopsidaceae 3.910601 0.019089731         2
#> 1148 cell_length_um          Wilmottiaceae 4.327962 0.024752132         1
ref$components[ref$components$trait == "cell_biovolume_um3", c("level", "role", "df", "variance")]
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

# Traits available in the reference

`list_traits()` describes the traits of the reference: their type, unit,
mean, the broad groups they are defined for, their modalities, their
sources and how their model resolves the taxa.

## Usage

``` r
list_traits(broad_group = NULL, reference = get_reference())
```

## Arguments

- broad_group:

  `NULL` (default: all traits) or one broad group (`"phytoplankton"`,
  `"bacterioplankton"`, `"zooplankton"`, `"macroinvertebrate"`, `"fish"`
  or `"amphibian"`): only the traits defined for it.

- reference:

  Reference tables, from
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  (default).

## Value

A data frame with one row per trait, in the order of the reference:
`trait`, `trait_type` (`"continuous"`, `"binary"`, `"categorical"` or
`"fuzzy"`), `unit` of the values that
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
returns, `mean` (continuous traits: `"geometric"`, modelled on the log10
scale, or `"arithmetic"`, on the linear scale, for ratios, counts and
positions that can be 0; `NA` for the other traits, whose values are
proportions or affinities on the linear scale), `broad_groups`
(separated by `;`), `modalities` (categories or fuzzy modalities,
separated by `;`; `NA` for continuous and binary traits), `label`,
`definition`, `source_id` (the sources that feed the trait, separated by
`;`), `lowest_level` (the lowest taxonomic level that the data of the
trait resolve: below it, a taxon takes the value of its node at that
level, as the species of a trait coded by genus), `within_taxon`
(whether the variation between records of a taxon is estimated, or the
records of a taxon are taken as known), and the number of records,
species and genera with data (`n_records`, `n_species`, `n_genera`).
Zero rows if no trait is defined for `broad_group`.

## Examples

``` r
list_traits("phytoplankton")[, c("trait", "trait_type", "unit", "n_species")]
#>                           trait  trait_type       unit n_species
#> 1                cell_length_um  continuous         um       857
#> 2                 cell_width_um  continuous         um       857
#> 3             cell_thickness_um  continuous         um       857
#> 4              cell_surface_um2  continuous        um2       856
#> 5            cell_biovolume_um3  continuous        um3      1032
#> 6              cells_per_colony  continuous      cells       857
#> 7       max_linear_dimension_um  continuous         um       857
#> 8                    cell_shape categorical proportion       857
#> 9                 size_fraction categorical proportion       857
#> 10                 trophic_mode categorical proportion      1032
#> 11    functional_group_reynolds categorical proportion       311
#> 12     functional_group_padisak categorical proportion       839
#> 13                    mbfg_kruk categorical proportion       798
#> 14                       motile      binary proportion       857
#> 15                   flagellate      binary proportion      1032
#> 16                        raphe      binary proportion       857
#> 17                     colonial      binary proportion       857
#> 18                  filamentous      binary proportion       857
#> 19   trophic_preference_brettum       fuzzy   affinity       124
#> 20                    life_form categorical proportion       469
#> 21          life_form_secondary categorical proportion       469
#> 22            cell_form_phytobs categorical proportion       462
#> 23      individual_form_phytobs categorical proportion       329
#> 24            cell_width_min_um  continuous         um       469
#> 25            cell_width_max_um  continuous         um       469
#> 26           cell_length_min_um  continuous         um       469
#> 27           cell_length_max_um  continuous         um       469
#> 28     individual_biovolume_um3  continuous        um3       373
#> 29      size_class_min_sieburth categorical proportion       469
#> 30      size_class_max_sieburth categorical proportion       469
#> 31        size_class_ignatiades categorical proportion       469
#> 32            motile_or_buoyant      binary proportion       469
#> 33              flagella_number  continuous      count       469
#> 34                    aerotopes      binary proportion       469
#> 35         contractile_vacuoles      binary proportion       469
#> 36                     mucilage      binary proportion       469
#> 37                     akinetes      binary proportion       469
#> 38                  heterocytes      binary proportion       469
#> 39                        cysts      binary proportion       469
#> 40                     plastids      binary proportion       469
#> 41                       sheath      binary proportion       469
#> 42                      tractus      binary proportion       469
#> 43           siliceous_skeleton      binary proportion       469
#> 44                       lorica      binary proportion       469
#> 45              external_plates      binary proportion       469
#> 46                       scales      binary proportion       469
#> 47                ornamentation      binary proportion       469
#> 48                protuberances      binary proportion       469
#> 49                chlorophyll_b      binary proportion       469
#> 50                chlorophyll_c      binary proportion       469
#> 51                 xanthophylls      binary proportion       469
#> 52                  phycobilins      binary proportion       469
#> 53              toxin_potential      binary proportion       469
#> 54        microcystin_potential      binary proportion       469
#> 55         anatoxin_a_potential      binary proportion       469
#> 56       anatoxin_a_s_potential      binary proportion       469
#> 57 cylindrospermopsin_potential      binary proportion       469
#> 58          saxitoxin_potential      binary proportion       469
#> 59               bmaa_potential      binary proportion       469
#> 60            protuberance_type categorical proportion       469
#> 61            protuberance_size categorical proportion       469
#> 62            reproduction_mode       fuzzy   affinity       469
#> 63                   water_type categorical proportion       469
#> 64     trophic_state_preference categorical proportion       358
list_traits("macroinvertebrate")[, c("trait", "lowest_level", "modalities")]
#>                           trait lowest_level
#> 1                 max_body_size        genus
#> 2                   respiration        genus
#> 3           life_cycle_duration        genus
#> 4        temperature_preference        genus
#> 5                sclerotization        genus
#> 6                     voltinism        genus
#> 7         adult_flying_strength        genus
#> 8              drift_occurrence        genus
#> 9             crawling_capacity        genus
#> 10             swimming_ability        genus
#> 11       max_body_size_disperse        genus
#> 12 life_cycle_duration_disperse        genus
#> 13 reproductive_cycles_disperse        genus
#> 14           dispersal_strategy        genus
#> 15              adult_life_span        genus
#> 16           female_wing_length        genus
#> 17               wing_pair_type        genus
#> 18           lifelong_fecundity        genus
#> 19             drift_propensity        genus
#>                                                                                modalities
#> 1                                                                 tiny;small;medium;large
#> 2                                                                   tegument;gills;aerial
#> 3                                                                              short;long
#> 4                                                                 cold;warm;no_preference
#> 5                                                                        none;medium;good
#> 6                                                     semivoltine;univoltine;multivoltine
#> 7                                                                        none;weak;strong
#> 8                                                                    rare;common;abundant
#> 9                                                                         low;medium;high
#> 10                                                                       none;weak;strong
#> 11                                                lt_0.25;0.25_0.5;0.5_1;1_2;2_4;4_8;ge_8
#> 12                                                                            le_1y;gt_1y
#> 13                                                                            lt_1;1;gt_1
#> 14                            aquatic_passive;aquatic_active;aerial_passive;aerial_active
#> 15                                                                lt_1w;1w_1m;1m_1y;ge_1y
#> 16                                          lt_5;5_10;10_15;15_20;20_30;30_40;40_50;ge_50
#> 17 no_wings;one_pair_halteres;one_pair_small_hind_wings;one_pair_elytra;two_similar_pairs
#> 18                                                      lt_100;100_1000;1000_3000;ge_3000
#> 19                                                               rare;occasional;frequent
```

# Coverage of the prediction intervals: taxa left out one at a time

Run on 2026-12-11 by `dev/validation/coverage_model.R` (seed 20261210; up to 100 taxa per trait, 30 for categorical and fuzzy-coded traits).

## Continuous traits

Taxa left out: 4408, of which 13 not estimable from their relatives (a level crossed without variance).
All the estimable ones: 95.1% inside the 95% interval; z mean 0.01, SD 0.96.

By level of the node used:

| Level | Taxa | Inside the 95% interval | Mean z | SD of z |
|---|---|---|---|---|
| genus | 3687 | 94.9% | -0.00 | 0.96 |
| family | 591 | 96.3% | 0.02 | 0.96 |
| order | 89 | 95.5% | 0.17 | 0.92 |
| class | 22 | 95.5% | 0.36 | 0.88 |
| phylum | 6 | 100.0% | 0.23 | 0.90 |

By trait:

| Trait | Scale | Taxa | Inside the 95% interval | Mean z | SD of z | Median SD of the prediction |
|---|---|---|---|---|---|---|
| cell_length_um | log10 | 100 | 97.0% | 0.02 | 0.99 | 0.254 |
| cell_width_um | log10 | 100 | 96.0% | -0.18 | 0.97 | 0.225 |
| cell_thickness_um | log10 | 100 | 93.0% | -0.05 | 1.01 | 0.222 |
| cell_surface_um2 | log10 | 100 | 94.0% | 0.02 | 1.04 | 0.446 |
| cell_biovolume_um3 | log10 | 100 | 90.0% | 0.22 | 1.12 | 0.591 |
| cells_per_colony | log10 | 100 | 98.0% | -0.02 | 0.52 | 0.269 |
| max_linear_dimension_um | log10 | 100 | 98.0% | -0.03 | 0.86 | 0.294 |
| cell_width_min_um | log10 | 100 | 97.0% | 0.17 | 0.89 | 0.228 |
| cell_width_max_um | log10 | 99 | 97.0% | -0.23 | 0.89 | 0.248 |
| cell_length_min_um | log10 | 100 | 95.0% | 0.17 | 1.02 | 0.276 |
| cell_length_max_um | log10 | 100 | 96.0% | -0.23 | 0.91 | 0.297 |
| individual_biovolume_um3 | log10 | 100 | 96.0% | -0.17 | 1.01 | 0.564 |
| flagella_number | linear | 100 | 100.0% | -0.00 | 0.06 | 0.107 |
| max_body_length_cm | log10 | 100 | 94.0% | -0.16 | 1.03 | 0.19 |
| body_elongation | log10 | 100 | 97.0% | 0.08 | 0.99 | 0.0575 |
| vertical_eye_position | linear | 100 | 98.0% | 0.06 | 0.82 | 0.0749 |
| relative_eye_size | linear | 100 | 91.0% | 0.11 | 1.08 | 0.076 |
| oral_gape_position | linear | 100 | 98.0% | 0.01 | 0.97 | 0.0918 |
| relative_maxillary_length | linear | 100 | 95.0% | -0.18 | 1.04 | 0.123 |
| body_lateral_shape | linear | 100 | 97.0% | 0.13 | 0.98 | 0.071 |
| pectoral_fin_vertical_position | linear | 100 | 96.0% | -0.02 | 1.10 | 0.0605 |
| pectoral_fin_size | linear | 100 | 95.0% | -0.09 | 1.01 | 0.0313 |
| caudal_peduncle_throttling | linear | 100 | 97.0% | 0.06 | 0.89 | 0.603 |
| trophic_level | linear | 100 | 98.0% | -0.23 | 0.77 | 0.452 |
| length_at_maturity_cm | log10 | 100 | 96.0% | -0.01 | 1.01 | 0.221 |
| growth_coefficient_k | log10 | 100 | 94.0% | 0.02 | 1.00 | 0.285 |
| fecundity_max_n | log10 | 100 | 97.0% | -0.06 | 0.95 | 0.713 |
| body_mass_max_g | log10 | 100 | 93.0% | 0.24 | 1.04 | 0.559 |
| body_size_max_mm | log10 | 100 | 89.0% | 0.17 | 1.14 | 0.136 |
| age_at_maturity_min_y | log10 | 100 | 94.0% | -0.04 | 0.96 | 0.185 |
| age_at_maturity_max_y | log10 | 100 | 94.0% | 0.08 | 0.94 | 0.192 |
| size_at_maturity_min_mm | log10 | 100 | 91.0% | 0.03 | 1.04 | 0.18 |
| size_at_maturity_max_mm | log10 | 100 | 95.0% | -0.08 | 0.99 | 0.185 |
| longevity_max_y | log10 | 100 | 95.0% | 0.07 | 0.96 | 0.25 |
| litter_size_min_n | log10 | 100 | 94.0% | 0.03 | 1.05 | 0.545 |
| litter_size_max_n | log10 | 100 | 94.0% | 0.09 | 1.00 | 0.517 |
| reproductive_output_per_year | log10 | 100 | 97.0% | 0.02 | 0.75 | 0.0598 |
| offspring_size_min_mm | log10 | 100 | 94.0% | 0.09 | 0.99 | 0.161 |
| offspring_size_max_mm | log10 | 100 | 97.0% | 0.03 | 0.89 | 0.155 |
| body_mass_g | log10 | 54 | 90.7% | 0.01 | 1.01 | 0.26 |
| snout_vent_length_mm | log10 | 70 | 91.4% | 0.01 | 1.00 | 0.078 |
| total_length_mm | log10 | 74 | 93.2% | 0.02 | 1.02 | 0.0718 |
| age_at_maturity_y | log10 | 100 | 94.0% | 0.06 | 0.95 | 0.209 |
| clutch_size_n | log10 | 75 | 96.0% | 0.02 | 0.97 | 0.301 |
| egg_diameter_mm | log10 | 60 | 96.7% | 0.02 | 1.00 | 0.173 |
| size_at_metamorphosis_mm | log10 | 63 | 93.7% | 0.03 | 1.03 | 0.0748 |

## Binary, categorical and fuzzy-coded traits

Brier score of the predicted probabilities or affinities of the taxa left out (summed over the categories or modalities), against that of the mean of all the other records: skill = 1 - model / mean.

| Type | Traits | Taxa | Brier (model) | Brier (mean of the records) | Skill |
|---|---|---|---|---|---|
| binary | 37 | 3617 | 0.024 | 0.122 | 0.80 |
| categorical | 36 | 1079 | 0.209 | 0.615 | 0.66 |
| fuzzy | 34 | 1009 | 0.129 | 0.396 | 0.67 |

Values with an SD (11684; 3527 with an SD of 0, traits that vary only between higher levels, left out), by predicted probability or affinity: share inside the 95% interval and SD of z, with the variances scaled by the variance function of the node (version 0.6.0) and with the same variances at every probability (up to 0.5.0).

| Predicted | Values | Inside (scaled) | SD of z (scaled) | Inside (same variances) | SD of z (same variances) |
|---|---|---|---|---|---|
| < 0.05 | 7117 | 98.7% | 2.00 | 99.0% | 0.67 |
| 0.05-0.2 | 1147 | 90.7% | 1.06 | 89.4% | 1.26 |
| 0.2-0.4 | 863 | 96.3% | 0.95 | 84.4% | 1.62 |
| 0.4-0.6 | 568 | 98.8% | 0.95 | 84.0% | 1.75 |
| 0.6-0.8 | 416 | 97.4% | 0.97 | 82.5% | 1.61 |
| 0.8-0.95 | 450 | 89.6% | 1.02 | 88.4% | 1.37 |
| > 0.95 | 1123 | 96.9% | 1.53 | 97.4% | 1.06 |

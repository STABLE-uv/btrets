# Coverage of the prediction intervals: taxa left out one at a time

Run on 2026-12-10 by `dev/validation/coverage_model.R` (seed 20261210; up to 100 taxa per trait, 30 for categorical and fuzzy-coded traits).

## Continuous traits

Taxa left out: 3970, of which 15 not estimable from their relatives (a level crossed without variance).
All the estimable ones: 95.1% inside the 95% interval; z mean -0.00, SD 0.95.

By level of the node used:

| Level | Taxa | Inside the 95% interval | Mean z | SD of z |
|---|---|---|---|---|
| genus | 3446 | 95.0% | -0.02 | 0.95 |
| family | 440 | 95.2% | 0.08 | 0.96 |
| order | 46 | 97.8% | 0.21 | 0.89 |
| class | 17 | 94.1% | 0.35 | 1.01 |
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
| max_body_length_cm | log10 | 100 | 92.0% | 0.02 | 1.14 | 0.192 |
| body_elongation | log10 | 100 | 97.0% | -0.14 | 0.98 | 0.0585 |
| vertical_eye_position | linear | 100 | 94.0% | 0.11 | 1.03 | 0.0749 |
| relative_eye_size | linear | 100 | 91.0% | 0.05 | 1.06 | 0.0754 |
| oral_gape_position | linear | 100 | 96.0% | 0.05 | 0.93 | 0.0918 |
| relative_maxillary_length | linear | 100 | 91.0% | 0.07 | 1.03 | 0.123 |
| body_lateral_shape | linear | 100 | 98.0% | 0.05 | 0.89 | 0.0717 |
| pectoral_fin_vertical_position | linear | 100 | 93.0% | -0.07 | 0.94 | 0.0605 |
| pectoral_fin_size | linear | 100 | 96.0% | 0.05 | 0.90 | 0.0309 |
| caudal_peduncle_throttling | linear | 100 | 96.0% | 0.06 | 0.88 | 0.618 |
| body_mass_max_g | log10 | 100 | 95.0% | -0.02 | 0.95 | 0.447 |
| body_size_max_mm | log10 | 100 | 97.0% | -0.16 | 0.88 | 0.137 |
| age_at_maturity_min_y | log10 | 100 | 97.0% | 0.06 | 1.00 | 0.185 |
| age_at_maturity_max_y | log10 | 100 | 95.0% | 0.16 | 0.96 | 0.196 |
| size_at_maturity_min_mm | log10 | 100 | 92.0% | -0.03 | 1.04 | 0.18 |
| size_at_maturity_max_mm | log10 | 100 | 97.0% | 0.02 | 0.89 | 0.188 |
| longevity_max_y | log10 | 100 | 93.0% | 0.18 | 1.01 | 0.246 |
| litter_size_min_n | log10 | 100 | 91.0% | -0.18 | 1.15 | 0.54 |
| litter_size_max_n | log10 | 100 | 97.0% | -0.00 | 0.91 | 0.507 |
| reproductive_output_per_year | log10 | 100 | 98.0% | -0.07 | 0.60 | 0.0601 |
| offspring_size_min_mm | log10 | 100 | 96.0% | 0.05 | 0.86 | 0.158 |
| offspring_size_max_mm | log10 | 100 | 94.0% | -0.09 | 0.95 | 0.154 |
| body_mass_g | log10 | 54 | 90.7% | 0.01 | 1.01 | 0.26 |
| snout_vent_length_mm | log10 | 70 | 91.4% | 0.01 | 1.00 | 0.078 |
| total_length_mm | log10 | 74 | 93.2% | 0.02 | 1.02 | 0.0718 |
| age_at_maturity_y | log10 | 60 | 95.0% | -0.00 | 1.00 | 0.147 |
| clutch_size_n | log10 | 75 | 96.0% | 0.02 | 0.97 | 0.301 |
| egg_diameter_mm | log10 | 60 | 96.7% | 0.02 | 1.00 | 0.173 |
| size_at_metamorphosis_mm | log10 | 63 | 93.7% | 0.03 | 1.03 | 0.0748 |

## Binary, categorical and fuzzy-coded traits

Brier score of the predicted probabilities or affinities of the taxa left out (summed over the categories or modalities), against that of the mean of all the other records: skill = 1 - model / mean.

| Type | Traits | Taxa | Brier (model) | Brier (mean of the records) | Skill |
|---|---|---|---|---|---|
| binary | 37 | 3569 | 0.025 | 0.122 | 0.80 |
| categorical | 28 | 839 | 0.210 | 0.628 | 0.67 |
| fuzzy | 33 | 979 | 0.124 | 0.402 | 0.69 |

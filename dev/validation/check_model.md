# Checks of the hierarchical models against lme4

Run on 2026-12-11 with R version 4.3.3 (2024-02-29), lme4 1.1.35.1, by `dev/validation/check_model.R`.

## 1. Variance components: tree REML against lme4

Models compared (lme4 fits without warnings; the models with records or nodes that never differ, whose variance is 0 in the tree, are left out, as lme4 cannot fit them): 357.
- Largest difference between the variances, relative to their sum: median 9.5e-08, 99th percentile 0.058, maximum 0.91 (vertical_habitat bathypelagic).
- REML criterion of lme4 at the variances of the tree minus that at its own fit: median 1.8e-13, minimum -1.9e+02, maximum 1.4e-08 (negative: the tree found a better optimum).

Largest differences:

| Trait | Modality | Records | Parameters | Max. difference (relative) | REML tree - lme4 |
|---|---|---|---|---|---|
| vertical_habitat | bathypelagic | 20124 | 4 | 0.91 | -190 |
| trophic_group_zooplankton | carnivore | 130 | 3 | 0.28 | -0.0656 |
| trophic_mode | heterotrophic | 1778 | 6 | 0.16 | -1.74 |
| sheath |  | 607 | 5 | 0.068 | -1.8 |
| protuberance_type | ribs | 607 | 5 | 0.049 | -0.577 |
| flagellate |  | 1778 | 6 | 3.5e-05 | -7.62e-09 |
| flagella_number |  | 607 | 5 | 3e-05 | -5.34e-09 |
| vertical_habitat | bathydemersal | 20124 | 4 | 1.9e-05 | -3.14e-08 |
| body_shape | other | 20123 | 4 | 1.8e-05 | -7.9e-09 |
| vertical_habitat | pelagic_oceanic | 20124 | 4 | 1.3e-05 | 1.37e-08 |

## 2. Estimates and conditional variances of the nodes

tree_posterior() against lme4 with the same variances: the estimates of the paths (fixed effects plus the random effects of the node and its ancestors) and the prediction error variances of Henderson's mixed model equations (from the Cholesky factors of lme4). Nodes of the fixed and random levels.

| Trait | Nodes | Max. difference of the estimates | Max. relative difference of the variances |
|---|---|---|---|
| cell_biovolume_um3 | 1891 | 1.9e-11 | 1.6e-11 |
| cell_length_um | 1497 | 7.8e-13 | 2.1e-12 |
| max_body_length_cm | 3323 | 1.8e-10 | 7.9e-11 |
| body_size_max_mm | 641 | 2.6e-12 | 5.2e-12 |
| oral_gape_position | 2150 | 5.7e-12 | 1.8e-11 |
| colonial | 1497 | 1.9e-12 | 1.5e-12 |
| flagellate | 1891 | 2.3e-11 | 6.4e-10 |
| clutch_size_n | 39 | 2.3e-12 | 1.5e-11 |
| litter_size_max_n | 467 | 1.8e-12 | 3.3e-12 |

## 3. Dense calculation

tree_posterior() against the conditional normal distribution of the nodes given the observations, computed with dense matrices and a Cholesky factor (fixed level and root with a prior variance 10^4 times that of the data, close to a flat prior), with the variances of `model_components.csv`. Nodes of the fixed and random levels above the lowest one; `b` (version 0.6.0, for the joint draws of simulate()), the covariance of a node of a random level with its parent over the variance of the parent, both given the observations.

| Trait | Modality | Observations | Nodes | Max. difference of the estimates | Max. relative difference of the variances | Max. difference of b |
|---|---|---|---|---|---|---|
| clutch_size_n |  | 77 | 39 | 7.3e-05 | 4.5e-05 | 1.1e-10 |
| egg_diameter_mm |  | 62 | 37 | 4.5e-05 | 0.00011 | 1.1e-10 |
| explosive_breeding |  | 66 | 37 | 3.8e-05 | 7.6e-05 | 2.2e-10 |
| trophic_group_karabin | microfilter_sedimentator | 114 | 38 | 1.1e-05 | 6.7e-05 | 5.1e-10 |
| trophic_group_karabin | macrofilter_raptor | 114 | 38 | 1e-05 | 6.6e-05 | 4.8e-10 |


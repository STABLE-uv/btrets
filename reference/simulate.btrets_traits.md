# Joint draws of the traits of the taxa

[`simulate()`](https://rdrr.io/r/stats/simulate.html) draws the traits
of every row of the result of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md),
with the errors that the models share between taxa: taxa estimated from
the same node take the same draw of it, the nodes of a branch of the
taxonomy are drawn together from the root down, and taxa of a genus or
species without data share its deviation. The draws are meant for
analyses that use the traits of several taxa at once, such as the
functional diversity of a community: compute the quantity of interest in
each draw and summarise it over the draws, so that the correlations
between taxa are kept (see
[`vignette("azoxystrobin", package = "btrets")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md)).

## Usage

``` r
# S3 method for class 'btrets_traits'
simulate(object, nsim = 100, seed = NULL, ..., reference = get_reference())

# S3 method for class 'btrets_simulation'
as.data.frame(x, row.names = NULL, optional = FALSE, ..., draws = NULL)
```

## Arguments

- object:

  The result of
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md).

- nsim:

  Number of draws (default 100).

- seed:

  `NULL` (default: the current random state is used) or a number: the
  draws are then made with that seed and the random state of the session
  is restored afterwards.

- ...:

  Not used; an error if anything is given.

- reference:

  The reference tables used by
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
  (default: those of the package,
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)).

- x:

  A `btrets_simulation` object, from
  [`simulate()`](https://rdrr.io/r/stats/simulate.html).

- row.names, optional:

  Not used (for compatibility with
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)).

- draws:

  `NULL` (default: all) or the numbers of the draws to return.

## Value

[`simulate()`](https://rdrr.io/r/stats/simulate.html) returns an object
of class `btrets_simulation`, a list with:

- `rows`: a data frame with one row per row of `object`, in the same
  order, with its columns `taxon_id`, `broad_group`, `scientific_name`
  (if given), `trait`, `trait_type`, `modality`, `value`, `unit`, `sd`,
  `sd_scale`, `match_level`, `match_name`, `status` and `reason`.

- `values`: a numeric matrix with one row per row of `rows` and one
  column per draw, in `unit` (probabilities for binary traits,
  proportions for the categories and modalities); `NA` for the rows
  without an estimate.

- `settings`: `nsim`, `seed` and the settings of `object` (`max_level`,
  `level`, `data_version` and `col_release`).

[`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html) returns
the long table: one row per row and draw (draw after draw, the rows in
their order) with `draw`, the columns of `rows` except `sd`, `sd_scale`
and `reason`, and `value`, the draw. Zero rows give zero rows.
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
gives one row per draw and taxon, with one column per trait or modality.

## Details

**The draws of a value.** The draws of each row have the mean and the SD
of the prediction of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
(`value` and `sd`), on the scale of its model:

- Continuous traits: normal; on the log10 scale (`sd_scale`), the draws
  are lognormal, with median `value`. On the linear scale, draws below 0
  are set to 0, the lower limit of the intervals of
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md).

- Binary traits: beta, between 0 and 1.

- Categorical and fuzzy-coded traits: Dirichlet, so that the categories
  or modalities of a taxon sum to 1 in every draw. A Dirichlet
  distribution has one parameter of spread: the draws have the variance
  of the profile (the sum of the variances of its categories), and each
  category its mean and, roughly, its SD.

Where the SD of a probability or a proportion is larger than a variable
between 0 and 1 with that mean can have, the draws take the largest
spread possible: values near 0 and 1 (each category in turn near 1, for
a profile).

**The errors shared.** In the model of a trait, the value of a taxon is
the estimate of its node, plus the deviations of the levels below the
node (its genus and species, when they have no data) and, when the
records of a taxon vary, that of a new record (see
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)).
The draws keep that structure:

- The estimates of the nodes are drawn from the root down, each given
  that of its parent, with the means, variances and covariances of the
  model (the conditional distribution of the random effects given the
  data, Henderson 1975): the nodes of a branch move together, as much as
  the data leave them uncertain. Taxa matched to the same node take the
  same draw of it. The nodes with records of their own at the lowest
  level of the model (`lowest_level` in
  [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)),
  and those at the level with fixed intercepts, are drawn apart from
  their ancestors.

- The deviation of a level without data is drawn once per taxon of that
  level: two species of a genus without data, matched to their family,
  share the deviation of the genus and have one each of their own. A
  level with a missing name in the classification of a taxon is drawn
  for that taxon alone.

- The deviation of a new record is drawn once per taxon (`taxon_id`).

For binary, categorical and fuzzy-coded traits each step is a beta or
Dirichlet draw around the mean that the step above gives it, with the
concentration that gives it the variance of the model: the draws of a
taxon have the variance of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
and covary with its relatives as in the model, within the limits above.

**Use.** Compute the quantity of interest (an index of functional
diversity, a community-weighted mean) in each draw; the mean and the SD
of its draws are its estimate and standard error from the uncertainty of
the traits, and its quantiles a prediction interval. With a statistical
test in each draw, pool the draws with Rubin's rules (Rubin 1987), as in
[`vignette("azoxystrobin", package = "btrets")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md).
A hundred draws suffice for means, SDs and pooled tests; quantiles near
the tails need more.

**Size.** The long table has `nsim` times as many rows as `object`: use
`draws` to take a subset, or work with `values` directly.

## Reproducibility

With the same `seed`, the draws are the same on the same platform; the
same taxa and traits in a different order, or other rows, give different
draws.

## References

Henderson CR (1975). Best linear unbiased estimation and prediction
under a selection model. *Biometrics* 31: 423-447.
[doi:10.2307/2529430](https://doi.org/10.2307/2529430)

Rubin DB (1987). *Multiple Imputation for Nonresponse in Surveys*.
Wiley, New York.
[doi:10.1002/9780470316696](https://doi.org/10.1002/9780470316696)

## See also

[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
for the values and their SDs,
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
for one row per draw and taxon.

## Examples

``` r
tr <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode"))
sim <- simulate(tr, nsim = 50, seed = 1)
sim
#> <btrets_simulation> 50 joint draws of 64 values (25 estimated) of 18 taxa and 3 traits
#>   max_level = root; reference 0.6.0 (COL26.10 XR); seed 1
#> as.data.frame() gives one row per value and draw, pivot_traits() one row per draw and taxon; x$values holds the draws
d <- as.data.frame(sim, draws = 1:2)
head(d[, c("draw", "taxon_id", "trait", "modality", "value")])
#>   draw taxon_id              trait      modality    value
#> 1    1      t01 cell_biovolume_um3          <NA> 71.84901
#> 2    1      t01       trophic_mode   autotrophic  1.00000
#> 3    1      t01       trophic_mode   mixotrophic  0.00000
#> 4    1      t01       trophic_mode heterotrophic  0.00000
#> 5    1      t01           colonial          <NA>  1.00000
#> 6    1      t02 cell_biovolume_um3          <NA> 36.41221
# One row per draw and taxon, for an index computed in each draw:
w <- pivot_traits(sim)
head(w[w$taxon_id == "t02", 1:6], 3)
#>    draw taxon_id        scientific_name cell_biovolume_um3
#> 2     1      t02 Microcystis aeruginosa           36.41221
#> 20    2      t02 Microcystis aeruginosa           17.00782
#> 38    3      t02 Microcystis aeruginosa           89.83963
#>    trophic_mode.autotrophic trophic_mode.mixotrophic
#> 2                         1                        0
#> 20                        1                        0
#> 38                        1                        0
# Mean and SD of the draws of a value, against get_traits():
i <- which(sim$rows$taxon_id == "t02" & sim$rows$trait == "colonial")
c(mean = mean(sim$values[i, ]), sd = stats::sd(sim$values[i, ]))
#> mean   sd 
#>    1    0 
sim$rows[i, c("value", "sd")]
#>    value         sd
#> 10     1 0.06454054
```

# One row per taxon and one column per trait or modality

`pivot_traits()` turns the result of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
into a wide table, the usual input of analyses of functional diversity:
one row per taxon, one column per continuous or binary trait, and one
per modality of the categorical and fuzzy-coded traits (named
`trait.modality`). With the draws of
[simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md),
one such table per draw, stacked.

## Usage

``` r
pivot_traits(x, what = "value", draws = NULL)
```

## Arguments

- x:

  The result of
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md),
  or the draws of
  [simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md)
  on it.

- what:

  The column of `x` to spread: `"value"` (default, the means), `"sd"`
  (their standard deviations, on the scale in `sd_scale` of `x`),
  `"lower"` or `"upper"` (the bounds of the prediction intervals). Only
  `"value"` for draws.

- draws:

  For draws: `NULL` (default: all) or the numbers of the draws to
  return. Not used otherwise.

## Value

A data frame with one row per taxon, in the order of `x`: `taxon_id`,
`scientific_name` (if in `x`) and the traits, in the order of the
reference (only the traits present in `x`). Values not estimated are
`NA`; the levels they come from are in `x` (`match_level`). For draws,
one row per draw and taxon (the taxa of the first draw, then those of
the next one), with the number of the draw in a first column, `draw`.

## Examples

``` r
tr <- get_traits(example_taxa, traits = c("cell_biovolume_um3", "colonial", "trophic_mode"))
pivot_traits(tr)
#>    taxon_id              scientific_name cell_biovolume_um3
#> 1       t01         Asterionella formosa          260.00000
#> 2       t02       Microcystis aeruginosa           79.65812
#> 3       t03               Cyclotella sp.          918.97378
#> 4       t04        Ceratium hirundinella        39623.22551
#> 5       t05          Staurastrum gracile         7156.72331
#> 6       t06                Daphnia magna                 NA
#> 7       t07         Keratella cochlearis                 NA
#> 8       t08      Acanthocyclops robustus                 NA
#> 9       t09          Paramecium caudatum                 NA
#> 10      t10               Gammarus pulex                 NA
#> 11      t11          Chironomus plumosus                 NA
#> 12      t12        Centroptilum luteolum                 NA
#> 13      t13                 Chironomidae                 NA
#> 14      t14               Physella acuta                 NA
#> 15      t15     Potamopyrgus antipodarum                 NA
#> 16      t16          Squalius pyrenaicus                 NA
#> 17      t17            Pelophylax perezi                 NA
#> 18      t18 Polynucleobacter necessarius                 NA
#>    trophic_mode.autotrophic trophic_mode.mixotrophic trophic_mode.heterotrophic
#> 1                 0.5000000                0.5000000                          0
#> 2                 1.0000000                0.0000000                          0
#> 3                 0.3111958                0.6888042                          0
#> 4                 0.0000000                1.0000000                          0
#> 5                 1.0000000                0.0000000                          0
#> 6                        NA                       NA                         NA
#> 7                        NA                       NA                         NA
#> 8                        NA                       NA                         NA
#> 9                        NA                       NA                         NA
#> 10                       NA                       NA                         NA
#> 11                       NA                       NA                         NA
#> 12                       NA                       NA                         NA
#> 13                       NA                       NA                         NA
#> 14                       NA                       NA                         NA
#> 15                       NA                       NA                         NA
#> 16                       NA                       NA                         NA
#> 17                       NA                       NA                         NA
#> 18                       NA                       NA                         NA
#>        colonial
#> 1  1.0000000000
#> 2  1.0000000000
#> 3  0.0007827746
#> 4  0.0000000000
#> 5  0.0034936623
#> 6            NA
#> 7            NA
#> 8            NA
#> 9            NA
#> 10           NA
#> 11           NA
#> 12           NA
#> 13           NA
#> 14           NA
#> 15           NA
#> 16           NA
#> 17           NA
#> 18           NA
pivot_traits(tr, what = "sd")
#>    taxon_id              scientific_name cell_biovolume_um3
#> 1       t01         Asterionella formosa          0.4033844
#> 2       t02       Microcystis aeruginosa          0.4033844
#> 3       t03               Cyclotella sp.          0.5740996
#> 4       t04        Ceratium hirundinella          0.4033844
#> 5       t05          Staurastrum gracile          0.5729354
#> 6       t06                Daphnia magna                 NA
#> 7       t07         Keratella cochlearis                 NA
#> 8       t08      Acanthocyclops robustus                 NA
#> 9       t09          Paramecium caudatum                 NA
#> 10      t10               Gammarus pulex                 NA
#> 11      t11          Chironomus plumosus                 NA
#> 12      t12        Centroptilum luteolum                 NA
#> 13      t13                 Chironomidae                 NA
#> 14      t14               Physella acuta                 NA
#> 15      t15     Potamopyrgus antipodarum                 NA
#> 16      t16          Squalius pyrenaicus                 NA
#> 17      t17            Pelophylax perezi                 NA
#> 18      t18 Polynucleobacter necessarius                 NA
#>    trophic_mode.autotrophic trophic_mode.mixotrophic trophic_mode.heterotrophic
#> 1               0.574550169              0.574164592                0.001207383
#> 2               0.001201438              0.001200632                0.001207383
#> 3               0.455785818              0.455546218                0.003745840
#> 4               0.001201438              0.232777079                0.234085910
#> 5               0.038616757              0.039380392                0.005633422
#> 6                        NA                       NA                         NA
#> 7                        NA                       NA                         NA
#> 8                        NA                       NA                         NA
#> 9                        NA                       NA                         NA
#> 10                       NA                       NA                         NA
#> 11                       NA                       NA                         NA
#> 12                       NA                       NA                         NA
#> 13                       NA                       NA                         NA
#> 14                       NA                       NA                         NA
#> 15                       NA                       NA                         NA
#> 16                       NA                       NA                         NA
#> 17                       NA                       NA                         NA
#> 18                       NA                       NA                         NA
#>       colonial
#> 1  0.180918003
#> 2  0.064540540
#> 3  0.038401782
#> 4  0.001228072
#> 5  0.063696670
#> 6           NA
#> 7           NA
#> 8           NA
#> 9           NA
#> 10          NA
#> 11          NA
#> 12          NA
#> 13          NA
#> 14          NA
#> 15          NA
#> 16          NA
#> 17          NA
#> 18          NA
# Two draws, one table each:
sim <- simulate(tr, nsim = 2, seed = 1)
pivot_traits(sim)
#>    draw taxon_id              scientific_name cell_biovolume_um3
#> 1     1      t01         Asterionella formosa          1015.8383
#> 2     1      t02       Microcystis aeruginosa           174.9600
#> 3     1      t03               Cyclotella sp.           267.7375
#> 4     1      t04        Ceratium hirundinella         30580.9826
#> 5     1      t05          Staurastrum gracile         12690.2664
#> 6     1      t06                Daphnia magna                 NA
#> 7     1      t07         Keratella cochlearis                 NA
#> 8     1      t08      Acanthocyclops robustus                 NA
#> 9     1      t09          Paramecium caudatum                 NA
#> 10    1      t10               Gammarus pulex                 NA
#> 11    1      t11          Chironomus plumosus                 NA
#> 12    1      t12        Centroptilum luteolum                 NA
#> 13    1      t13                 Chironomidae                 NA
#> 14    1      t14               Physella acuta                 NA
#> 15    1      t15     Potamopyrgus antipodarum                 NA
#> 16    1      t16          Squalius pyrenaicus                 NA
#> 17    1      t17            Pelophylax perezi                 NA
#> 18    1      t18 Polynucleobacter necessarius                 NA
#> 19    2      t01         Asterionella formosa           233.3710
#> 20    2      t02       Microcystis aeruginosa           116.3225
#> 21    2      t03               Cyclotella sp.           158.1841
#> 22    2      t04        Ceratium hirundinella         13034.8469
#> 23    2      t05          Staurastrum gracile         22911.7178
#> 24    2      t06                Daphnia magna                 NA
#> 25    2      t07         Keratella cochlearis                 NA
#> 26    2      t08      Acanthocyclops robustus                 NA
#> 27    2      t09          Paramecium caudatum                 NA
#> 28    2      t10               Gammarus pulex                 NA
#> 29    2      t11          Chironomus plumosus                 NA
#> 30    2      t12        Centroptilum luteolum                 NA
#> 31    2      t13                 Chironomidae                 NA
#> 32    2      t14               Physella acuta                 NA
#> 33    2      t15     Potamopyrgus antipodarum                 NA
#> 34    2      t16          Squalius pyrenaicus                 NA
#> 35    2      t17            Pelophylax perezi                 NA
#> 36    2      t18 Polynucleobacter necessarius                 NA
#>    trophic_mode.autotrophic trophic_mode.mixotrophic trophic_mode.heterotrophic
#> 1               0.00000e+00                        1                          0
#> 2               1.00000e+00                        0                          0
#> 3               8.83241e-55                        1                          0
#> 4               0.00000e+00                        1                          0
#> 5               1.00000e+00                        0                          0
#> 6                        NA                       NA                         NA
#> 7                        NA                       NA                         NA
#> 8                        NA                       NA                         NA
#> 9                        NA                       NA                         NA
#> 10                       NA                       NA                         NA
#> 11                       NA                       NA                         NA
#> 12                       NA                       NA                         NA
#> 13                       NA                       NA                         NA
#> 14                       NA                       NA                         NA
#> 15                       NA                       NA                         NA
#> 16                       NA                       NA                         NA
#> 17                       NA                       NA                         NA
#> 18                       NA                       NA                         NA
#> 19              1.00000e+00                        0                          0
#> 20              1.00000e+00                        0                          0
#> 21              2.45181e-08                        1                          0
#> 22              0.00000e+00                        1                          0
#> 23              1.00000e+00                        0                          0
#> 24                       NA                       NA                         NA
#> 25                       NA                       NA                         NA
#> 26                       NA                       NA                         NA
#> 27                       NA                       NA                         NA
#> 28                       NA                       NA                         NA
#> 29                       NA                       NA                         NA
#> 30                       NA                       NA                         NA
#> 31                       NA                       NA                         NA
#> 32                       NA                       NA                         NA
#> 33                       NA                       NA                         NA
#> 34                       NA                       NA                         NA
#> 35                       NA                       NA                         NA
#> 36                       NA                       NA                         NA
#>    colonial
#> 1         1
#> 2         1
#> 3         0
#> 4         0
#> 5         0
#> 6        NA
#> 7        NA
#> 8        NA
#> 9        NA
#> 10       NA
#> 11       NA
#> 12       NA
#> 13       NA
#> 14       NA
#> 15       NA
#> 16       NA
#> 17       NA
#> 18       NA
#> 19        1
#> 20        1
#> 21        0
#> 22        0
#> 23        0
#> 24       NA
#> 25       NA
#> 26       NA
#> 27       NA
#> 28       NA
#> 29       NA
#> 30       NA
#> 31       NA
#> 32       NA
#> 33       NA
#> 34       NA
#> 35       NA
#> 36       NA
```

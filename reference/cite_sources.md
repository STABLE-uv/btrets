# Sources to cite for the traits

`cite_sources()` lists the data sets behind the reference: those under
the nodes used by the values of a result of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md),
or all of them. Cite them together with the package.

## Usage

``` r
cite_sources(x = NULL, reference = get_reference())
```

## Arguments

- x:

  `NULL` (default: all the sources of the reference) or the result of
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md).

- reference:

  Reference tables, from
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  (default); used when `x` is `NULL`.

## Value

A data frame with one row per source, sorted by `source_id`:
`source_id`, `citation`, `doi`, `licence` (of the data of the source)
and `n_values` (combinations of taxon and trait of `x` whose values rest
on data of the source; `NA` when `x` is `NULL`).

## Details

Some sources are compilations: the invertebrate traits compile the
database of Tachet et al. (2010), the PondFX database and Poff et al.
(2006), with expert revision; cite them as well when these traits matter
to a study. The phytoplankton traits of Rimet and Druart (2018) assign
the functional groups of Reynolds et al. (2002), Padisák et al. (2009)
and Kruk et al. (2010) and the Brettum index weights modified after
Dokulil et al. (2005); see
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
for the references. DISPERSE (Sarremejane et al. 2020), AmphiBIO
(Oliveira et al. 2017), the European amphibians of Trochet et al. (2014)
and the zooplankton of LakePulse (Beisner et al. 2021) compile the
literature; the rotifer genera of Obertegger and Wallace (2023) give the
feeding classifications of several authors, named in the definitions of
the traits (see
[`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)).
FishBase (Froese and Pauly 2026) compiles the literature as well, and
asks that its values be credited to the original references of each
record, given on www.fishbase.org; its data are under the licence CC
BY-NC 4.0, so the values that rest on it may be used for non-commercial
purposes only.

## Examples

``` r
cite_sources()[, c("source_id", "licence")]
#>                  source_id      licence
#> 1     amador_invertebrates    CC BY 4.0
#> 2             beisner_2021    CC BY 4.0
#> 3              brosse_2021    CC BY 4.0
#> 4        froese_pauly_2026 CC BY-NC 4.0
#> 5    laplace_treyture_2021   etalab 2.0
#> 6  obertegger_wallace_2023    CC BY 4.0
#> 7            oliveira_2017    CC BY 4.0
#> 8        rimet_druart_2018    CC BY 4.0
#> 9         sarremejane_2020      CC0 1.0
#> 10            trochet_2014    CC BY 4.0
tr <- get_traits(example_taxa[example_taxa$broad_group == "phytoplankton", ])
cite_sources(tr)[, c("source_id", "n_values")]
#>               source_id n_values
#> 1 laplace_treyture_2021      245
#> 2     rimet_druart_2018       95
```

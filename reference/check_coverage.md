# From which taxonomic level the traits of each taxon will come

`check_coverage()` goes through the taxa and says, for each trait, from
which node of the reference its values would be taken by
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md):
the taxon itself, or its genus, family... Use it to see which taxa rest
on their own data and which on relatives, and how far `max_level`
matters.

## Usage

``` r
check_coverage(
  taxa,
  traits = NULL,
  max_level = "root",
  reference = get_reference()
)
```

## Arguments

- taxa:

  A data frame with one row per taxon: `taxon_id` (unique; text or
  numbers), `broad_group` (`"phytoplankton"`, `"bacterioplankton"`,
  `"zooplankton"`, `"macroinvertebrate"`, `"fish"` or `"amphibian"`) and
  the classification in columns `kingdom`, `phylum`, `class`, `order`,
  `family`, `genus` and `species` (the binomial, "Genus epithet"), as
  returned by
  [`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md);
  missing columns are taken as unknown. The rank of a taxon is its
  lowest rank with a name. Other columns are ignored, except
  `scientific_name`, which is copied to the result.

- traits:

  `NULL` (default: for each taxon, the traits defined for its broad
  group) or a character vector of traits (see
  [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)).

- max_level:

  Highest taxonomic level from which values may be taken: `"species"`,
  `"genus"`, `"family"`, `"order"`, `"class"`, `"phylum"`, `"kingdom"`
  or `"root"` (default: no limit, as in *bmassa*; the root is all the
  taxa with data for the trait). The standard deviation already grows
  with the levels taken from relatives; a lower `max_level` leaves the
  taxa with distant relatives without values.

- reference:

  Reference tables, from
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  (default).

## Value

A data frame of class `btrets_coverage` with one row per taxon and trait
(as the pairs of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)):
`taxon_id`, `broad_group`, `scientific_name` (if in `taxa`), `trait`,
`trait_type`, `match_level`, `match_name`, `n_records`, `status` and
`reason` (as in
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)).
Its [`print()`](https://rdrr.io/r/base/print.html) method summarizes the
levels by broad group.

## Examples

``` r
cov <- check_coverage(example_taxa)
cov
#> <btrets_coverage> 18 taxa, 597 combinations of taxon and trait; max_level = root
#>   phytoplankton      320 taxa x traits: species 188, genus 128, family 4
#>   bacterioplankton   no traits in the reference
#>   zooplankton        104 taxa x traits: species 6, genus 53, not estimable 45
#>   macroinvertebrate  114 taxa x traits: genus 63, family 38, order 10, not estimable 3
#>   fish               27 taxa x traits: species 24, genus 2, family 1
#>   amphibian          32 taxa x traits: species 30, genus 2
as.data.frame(cov)[cov$trait == "cell_biovolume_um3",
                   c("taxon_id", "scientific_name", "match_level", "n_records")]
#>     taxon_id        scientific_name match_level n_records
#> 5        t01   Asterionella formosa     species         2
#> 69       t02 Microcystis aeruginosa     species         2
#> 133      t03         Cyclotella sp.       genus        35
#> 197      t04  Ceratium hirundinella     species         2
#> 261      t05    Staurastrum gracile       genus        33
#> NA      <NA>                   <NA>        <NA>        NA
```

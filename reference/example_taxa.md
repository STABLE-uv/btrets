# Example list of taxa

A constructed list of 18 aquatic taxa (not field data) with their
classification in the Catalogue of Life eXtended Release, as returned by
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md).
It shows the cases of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md):
species with data of their own, species that take the values of their
genus or family, a genus (*Cyclotella* sp.) and a family (Chironomidae)
as identified, a ciliate, a snail with data for some traits only
(*Potamopyrgus antipodarum*), a fish, an amphibian and a bacterium,
whose broad group has no traits in this version.

## Usage

``` r
example_taxa
```

## Format

A data frame with 18 rows and 18 columns:

- taxon_id:

  Identifier of the taxon (text).

- broad_group:

  `"phytoplankton"`, `"zooplankton"`, `"macroinvertebrate"`, `"fish"`,
  `"amphibian"` or `"bacterioplankton"`.

- scientific_name:

  Name as identified.

- kingdom, phylum, class, order, family, genus, species:

  Classification in the COL XR; `NA` below the rank of the taxon or
  where the COL XR has no name at that rank.

- col_id, col_name, col_rank, col_status:

  Identifier, accepted name, rank and status of the name given in the
  COL XR.

- match_type, match_confidence:

  How the name was matched, and the confidence of the matching service
  (0-100).

- col_release:

  Release of the COL XR.

- note:

  Notes of
  [`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md).

## Source

Built by `data-raw/examples.R` with
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
(COL26.10 XR).

## Examples

``` r
example_taxa[, c("taxon_id", "broad_group", "scientific_name", "family")]
#>    taxon_id       broad_group              scientific_name            family
#> 1       t01     phytoplankton         Asterionella formosa    Fragilariaceae
#> 2       t02     phytoplankton       Microcystis aeruginosa    Microcystaceae
#> 3       t03     phytoplankton               Cyclotella sp. Stephanodiscaceae
#> 4       t04     phytoplankton        Ceratium hirundinella       Ceratiaceae
#> 5       t05     phytoplankton          Staurastrum gracile      Desmidiaceae
#> 6       t06       zooplankton                Daphnia magna        Daphniidae
#> 7       t07       zooplankton         Keratella cochlearis      Brachionidae
#> 8       t08       zooplankton      Acanthocyclops robustus        Cyclopidae
#> 9       t09       zooplankton          Paramecium caudatum      Parameciidae
#> 10      t10 macroinvertebrate               Gammarus pulex        Gammaridae
#> 11      t11 macroinvertebrate          Chironomus plumosus      Chironomidae
#> 12      t12 macroinvertebrate        Centroptilum luteolum          Baetidae
#> 13      t13 macroinvertebrate                 Chironomidae      Chironomidae
#> 14      t14 macroinvertebrate               Physella acuta          Physidae
#> 15      t15 macroinvertebrate     Potamopyrgus antipodarum          Tateidae
#> 16      t16              fish          Squalius pyrenaicus        Cyprinidae
#> 17      t17         amphibian            Pelophylax perezi           Ranidae
#> 18      t18  bacterioplankton Polynucleobacter necessarius  Burkholderiaceae
```

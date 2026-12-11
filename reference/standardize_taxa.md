# Classification of a list of taxa in the Catalogue of Life

`standardize_taxa()` looks up each name of `taxa` in the Catalogue of
Life eXtended Release (COL XR) through the name-matching service of
GBIF, and returns the table with the accepted name, the identifier of
the COL (`col_id`) and the classification by main ranks that
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
and
[`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
use. It needs internet; check the result before using it, in particular
the rows with a `note`. It is the function of the same name of the
package *bmassa*, so a table of taxa standardized by either package can
be used by both.

## Usage

``` r
standardize_taxa(taxa, quiet = FALSE)
```

## Arguments

- taxa:

  A data frame with one row per taxon: `taxon_id` (unique),
  `broad_group` (`"phytoplankton"`, `"bacterioplankton"`,
  `"zooplankton"`, `"macroinvertebrate"`, `"fish"` or `"amphibian"`) and
  `scientific_name` (the name as identified: a species, a genus,
  `"Genus sp."`, a family...). Optional columns `kingdom`, `phylum`,
  `class`, `order` and `family` are sent as hints that tell homonyms
  apart. Other columns are kept.

- quiet:

  If `FALSE` (default), a message says how many names are queried.

## Value

`taxa` (as a data frame, same rows and order) with `scientific_name`
unchanged and these columns set (replacing columns of the same name):

- `kingdom`, `phylum`, `class`, `order`, `family`, `genus`, `species`:
  the classification of the accepted taxon in the COL XR, `NA` below its
  rank; for names not found, the values given in `taxa` (if any). The
  domains of prokaryotes, `"Bacteria"` and `"Archaea"`, a rank above the
  kingdom in the COL XR, are given as the kingdom of a name of that rank
  (the counts of all the bacteria of a sample); the taxa below them have
  the kingdoms of the COL XR (*Pseudomonadati*, *Bacillati*...).

- `col_id`, `col_name`, `col_rank`: identifier, accepted name and rank
  of the taxon in the COL XR.

- `col_status`: status of the name given, e.g. `"accepted"` or
  `"synonym"` (then `col_name` is the accepted name).

- `match_type`: `"exact"`, `"variant"` (the epithet differs only in its
  ending, e.g. *plumosa* and *plumosus*), `"higher_rank"` (the name was
  not accepted and the taxon is placed in its genus) or `"none"`.

- `match_confidence`: confidence of the matching service (0-100).

- `col_release`: version of the COL XR (e.g. `"COL26.6 XR"`).

- `note`: what was changed or should be checked (qualifiers removed, a
  rank given in `taxa` that differs from the COL XR, the closest name to
  one that was not accepted...).

## Details

The name sent is the name given without subgenus, without the words of
life stages ("larvae", "males"...) and, for infraspecific names, reduced
to the species (the reference of *btrets* stops at species). "Genus
sp.", "Genus spp." and names with "cf." or "aff." are looked up as the
genus: the identification is uncertain beyond it. The broad group gives
hints (Animalia for animals; Chordata for fish and amphibians; Amphibia
for amphibians) and the answer must agree with it (phytoplankton outside
Animalia, bacterioplankton among the bacteria and archaea, zooplankton
among the animals or, for ciliates and other protozooplankton, the
protists of the kingdoms Chromista and Protozoa). Among homonyms, the
taxa expected in the broad group come first: in the zooplankton,
rotifers, branchiopods, copepods and ostracods, then other arthropods
(the cladoceran *Latona*, not the bivalve), other animals and last the
protists; in the macroinvertebrates, the phyla of freshwater
invertebrates. The other taxa with the same name are listed in `note`.

An answer is accepted when it carries the same name (or the same epithet
with another ending, a matter of grammatical gender, or with the
genitive ending -i written -ii) at the rank the name implies. Among
homonyms of the same preference, the one whose classification agrees
with more of the ranks given in `taxa` comes first. A nominotypical
subgenus returned without its genus is given the genus of the same name.
Synonyms are replaced by the accepted name. Ambiguous synonyms and
misapplied names are followed only when they lead to the same species. A
name that is not accepted is retried with the rank it implies and with
fewer hints; a species still not accepted is placed in its genus
(`match_type = "higher_rank"`), and the note gives the closest name
found, if any: a misspelt name is not corrected automatically. Names
that match nothing keep the classification given in `taxa`, and a
warning says how many there are.

## Internet

The names are sent to the GBIF API (<https://api.gbif.org>), four at a
time, with up to two retries. If the service cannot be reached, the
function stops with an error of class `btrets_error_network`; answers
already received are kept for the rest of the session and are not asked
again.

## Reproducibility

The COL XR is updated about monthly: a new release may change accepted
names and classifications, and `col_release` records the one used. Keep
the result with your data rather than querying again.

## References

Catalogue of Life eXtended Release, through the GBIF species matching
API (version 2), <https://techdocs.gbif.org/en/openapi/v1/species>.

## See also

[`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
to see from which level of the reference the traits of each taxon would
then come.

## Examples

``` r
taxa <- data.frame(taxon_id = c("a", "b", "c"), broad_group = "macroinvertebrate",
                   scientific_name = c("Baetis rhodani", "Ephemerella ignita",
                                       "Chironomus sp."))
# If the GBIF service cannot be reached, the error says so (class
# "btrets_error_network"); here it becomes a message.
std <- tryCatch(standardize_taxa(taxa), btrets_error_network = function(e) {
  message(conditionMessage(e))
  NULL
})
#> Querying the Catalogue of Life (COL XR) through the GBIF API for 3 names...
if (!is.null(std)) std[, c("scientific_name", "col_name", "family", "match_type", "note")]
#>      scientific_name          col_name         family match_type
#> 1     Baetis rhodani    Baetis rhodani       Baetidae      exact
#> 2 Ephemerella ignita Serratella ignita Ephemerellidae      exact
#> 3     Chironomus sp.        Chironomus   Chironomidae      exact
#>                                                   note
#> 1                                                 <NA>
#> 2 Ephemerella ignita is a synonym of Serratella ignita
#> 3                                                 <NA>
```

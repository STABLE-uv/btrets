# Traits of a list of taxa

`get_traits()` gives the traits of each taxon of `taxa` from the
hierarchical models of the reference: for each trait, a mean and a
standard deviation, and a prediction interval, from the taxon's own
records or, when it has none, from its closest relatives with data (its
genus, then its family...). The further the relatives, the larger the
standard deviation. Every value comes with the level and name of the
node it was taken from and the sources behind it.

## Usage

``` r
get_traits(
  taxa,
  traits = NULL,
  max_level = "root",
  level = 0.95,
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

- level:

  Level of the prediction intervals (default 0.95).

- reference:

  Reference tables, from
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  (default).

## Value

A data frame of class `btrets_traits` with one row per taxon, trait and
modality (one row per taxon and trait for continuous and binary traits,
and for the traits that could not be given), in the order of `taxa`,
then of the traits and modalities of the reference. Columns:

- `taxon_id`, `broad_group` and `scientific_name` (if in `taxa`).

- `trait`, `trait_type` (`"continuous"`, `"binary"`, `"categorical"` or
  `"fuzzy"`) and `modality` (category or fuzzy modality; `NA` for
  continuous and binary traits).

- `value`: the mean predicted for the taxon. For continuous traits, in
  `unit`: the geometric mean (`sd_scale = "log10"`: \\10^\eta\\) or the
  arithmetic mean, as given by `mean` in
  [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md);
  for binary traits, the probability that the taxon has the trait; for
  categorical traits, the probability of each category; for fuzzy-coded
  traits, the affinity for each modality (the categories and modalities
  of a taxon sum to 1).

- `unit`: the unit of the trait (see
  [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)):
  a unit of measure (such as `"um3"`, `"mm"`, `"g"` or `"years"`),
  `"count"` or `"ratio"` for continuous traits; `"proportion"` for
  binary and categorical traits; `"affinity"` for fuzzy-coded traits.

- `sd`, `sd_scale`: the standard deviation of the prediction, on the
  scale of the model: `"log10"` (the SD of the log10 of the value) for
  the continuous traits averaged with geometric means, `"linear"` (in
  `unit`, or as a proportion or affinity) for the others.

- `lower`, `upper`, `level`: the prediction interval at `level`, in
  `unit` (cut at 0 for continuous traits on the linear scale, and at 0
  and 1 for proportions and affinities).

- `interval` (`"prediction"`) and `uncertainty`: the components in `sd`,
  separated by `;`: `"parameter"` (the estimate of the node, smaller the
  more records below it), `"between_taxa"` (the variation of the levels
  below the node: the taxon's own genus, species... when they have no
  data), `"within_taxon"` (the variation between records of a taxon:
  varieties, subspecies, sources); `"none"` when the value of the
  sources is taken as known (see Details).

- `match_level`, `match_name`: level and name of the node the value
  comes from (`match_level` above the rank of the taxon: the value of
  its relatives; `"root"`, `"all"`: all the taxa with data for the
  trait).

- `n_records`: records of the sources below the node.

- `resolution`: taxonomic levels at which the sources resolved the data
  below the node (separated by `;`; `"tribe"` and `"subfamily"` for data
  coded at those levels, which are records of their family; `"unknown"`
  for data from expert consultation).

- `sources`: `source_id` of the sources below the node (see
  [`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)).

- `status`: `"estimated"`, `"not_estimable"` (no data for the taxon or
  its relatives up to `max_level`, a classification that cannot be
  matched, or relatives too distant for the model: see Details) or
  `"not_applicable"` (trait not defined for the broad group of the
  taxon); `reason` says why a value is missing.

The settings (`max_level`, `level`, version of the reference) are in the
attribute `"settings"`, and the classification of the taxa and the node
of each value, for
[simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md),
in the attribute `"matching"`. Zero rows of `taxa` give zero rows with
these columns.

## Details

**Model.** For each trait, and each category or modality of the
categorical and fuzzy-coded traits, the reference holds a hierarchical
model fitted to the records of the sources, as the models of typical
masses of *bmassa*: \$\$y = \mu + a\_{kingdom} + a\_{phylum} + \dots +
a\_{species} + e\$\$ with \\y\\ the log10 of the value (traits averaged
with geometric means), the value (those averaged with arithmetic means),
0 or 1 (binary traits), the indicator of a category, or the affinity of
a record divided by its sum (fuzzy-coded traits); random intercepts
\\a\_\ell \sim N(0, \sigma^2\_\ell)\\ for the levels with at least ten
taxa more than the level above; fixed intercepts for the lowest level
above them that holds fewer (such as the three orders of amphibians);
and \\e \sim N(0, \sigma^2\_{within})\\, the variation between records
of a taxon, when thirty or more records repeat a taxon and they are at
least a tenth of the taxa of the lowest level (otherwise the records of
a taxon are averaged and taken as known). The variances were fitted by
REML (see
[`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)).
For a taxon matched to node \\j\\, the trait is predicted as \$\$y \sim
N(\eta_j,\\ \tau^2), \quad \tau^2 = V_j + \sum\_{\ell\\
\mathrm{missing}} \sigma^2\_\ell + \sigma^2\_{within}\$\$ where
\\\eta_j\\ is the estimate of the node (the path from the root: the
fixed intercepts plus the random effects of the node and its ancestors;
for a taxon with records of its own, see below), \\V_j\\ its conditional
variance and the sum runs over the random levels below the node (the
taxon's own genus and species, when they have no data).

**Binary, categorical and fuzzy-coded traits** (version 0.6.0). A
probability or an affinity near 0 or 1 varies less between taxa than one
near 0.5, as the variance \\p(1-p)\\ of a binomial variable: the
variances of the levels below the node, and between records, scale with
the variance function of the node at its estimate, \\v_j = \eta_j (1 -
\eta_j)\\ (at least \\10^{-6}\\): \$\$\tau^2 = V_j + v_j \sum\_{\ell\\
\mathrm{missing}} \frac{\sigma^2\_\ell}{\bar v\_\ell} + v_j
\frac{\sigma^2\_{within}}{\bar v\_{within}}\$\$ with \\\bar v\_\ell\\
the mean of \\v\\ over the parents of the nodes of level \\\ell\\ in the
data (for the records, over their taxa; `vmean` in the `components` of
[`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)),
so that \\\sigma^2\_\ell\\ is the variance of the level for a typical
node. A taxon of a node near 0 or 1 gets a small SD, one of a node near
0.5 the largest. The variances are fitted as for the other traits;
scaled in this way, the intervals of the taxa left out one at a time
hold about 95 \\ them whatever the probability
([`vignette("validation", package = "btrets")`](https://stable-uv.github.io/btrets/articles/validation.md)).
`value` is \\\eta_j\\ (\\10^{\eta_j}\\ on the log10 scale), `sd` is
\\\tau\\ and the interval \\\eta_j \pm z\tau\\ (back-transformed on the
log10 scale). The categories and modalities have models of their own:
their means, kept between 0 and 1, are divided by their sum (a change of
a few hundredths at most), and their SDs are those of each model.

A taxon with records of its own, at the lowest level resolved by the
data of the trait (`lowest_level` in
[`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md):
the species, or the genus of a trait coded by genus), keeps the mean of
its \\n\\ records, with \\V_j = \sigma^2\_{within}/n\\ (times \\v_j/\bar
v\_{within}\\ for binary, categorical and fuzzy-coded traits, with
\\v_j\\ at the estimate of the model for the taxon): its SD is that of a
new record of the taxon. Where the variation between records of a taxon
is not estimated (most sources give one record per taxon), the records
are taken as known: `sd = 0` and `uncertainty = "none"`. The model gives
the values of the other taxa, from their relatives. The levels below
`lowest_level` add nothing: a species of a genus coded as a whole takes
the value of its genus.

**Matching.** For a taxon, `get_traits()` takes, for each trait, the
first node with data from its own rank up to `max_level`. Nodes are
matched by level, name and kingdom; without a kingdom, a name present in
several kingdoms is not matched (`"not_estimable"`). A missing value in
the classification of a taxon only skips that level (it is then one of
the missing levels of the sum). A value needs the variances of the
levels it crosses: a taxon whose node at the level with fixed intercepts
is not in the data (a fish of a class without data), or that crosses a
level with too few taxa to estimate its variance, is `"not_estimable"`.

**Simulation.** The values of taxa that share relatives are correlated:
they rest on the estimates of the same nodes. To carry the uncertainty
of the traits to an analysis of several taxa, use
[simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md):
joint draws of all the values, with the errors that the models share
between taxa (normal on the scale of the model for continuous traits,
beta for binary traits, Dirichlet for the categories and modalities of a
taxon).

## Missing values and zeros

A value of 0 (a binary trait absent, a category or modality without
affinity) is a datum, not a missing value. Traits without data are never
filled with zeros: they are rows with `value = NA`, `status` and
`reason`.

## References

Henderson CR (1975). Best linear unbiased estimation and prediction
under a selection model. *Biometrics* 31: 423-447.
[doi:10.2307/2529430](https://doi.org/10.2307/2529430)

Rimet F, Druart J-C (2018). A trait database for Phytoplankton of
temperate lakes. *Annales de Limnologie - International Journal of
Limnology* 54: 18.
[doi:10.1051/limn/2018009](https://doi.org/10.1051/limn/2018009)

Reynolds CS, Huszar V, Kruk C, Naselli-Flores L, Melo S (2002). Towards
a functional classification of the freshwater phytoplankton. *Journal of
Plankton Research* 24: 417-428.
[doi:10.1093/plankt/24.5.417](https://doi.org/10.1093/plankt/24.5.417)

Padisák J, Crossetti LO, Naselli-Flores L (2009). Use and misuse in the
application of the phytoplankton functional classification: a critical
review with updates. *Hydrobiologia* 621: 1-19.
[doi:10.1007/s10750-008-9645-0](https://doi.org/10.1007/s10750-008-9645-0)

Kruk C, Huszar VLM, Peeters ETHM, Bonilla S, Costa L, Lürling M,
Reynolds CS, Scheffer M (2010). A morphological classification capturing
functional variation in phytoplankton. *Freshwater Biology* 55: 614-627.
[doi:10.1111/j.1365-2427.2009.02298.x](https://doi.org/10.1111/j.1365-2427.2009.02298.x)

Poff NL, Olden JD, Vieira NKM, Finn DS, Simmons MP, Kondratieff BC
(2006). Functional trait niches of North American lotic insects:
traits-based ecological applications in light of phylogenetic
relationships. *Journal of the North American Benthological Society* 25:
730-755.
[doi:10.1899/0887-3593(2006)025\[0730:FTNONA\]2.0.CO;2](https://doi.org/10.1899/0887-3593%282006%29025%5B0730%3AFTNONA%5D2.0.CO%3B2)

## See also

[`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
for the level each trait would come from,
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
for a table with one row per taxon,
[simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md)
for joint draws of the values,
[`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)
for the sources to cite.

## Examples

``` r
tr <- get_traits(example_taxa)
#> Warning: 48 of 597 combinations of taxon and trait could not be estimated (no data up to the root, relatives too distant for the model, or a classification that cannot be matched); see `status` and `reason`.
tr
#> <btrets_traits> 18 taxa, 153 traits; max_level = root, level = 0.95; reference 0.6.0 (COL26.10 XR)
#>   549 of 597 combinations of taxon and trait estimated (from species 248, genus 248, family 43, order 10)
#>   mean, sd and 95% prediction interval: from own records 363 (taken as known, sd = 0: 305), from relatives 186
#>   not estimable: 48
#>   not applicable (trait not defined for the broad group): 1
#> Use as.data.frame() for the table, pivot_traits() for one row per taxon and cite_sources() for the sources.
d <- as.data.frame(tr)
d[d$taxon_id == "t02" & d$trait %in% c("cell_biovolume_um3", "colonial"),
  c("trait", "value", "sd", "sd_scale", "lower", "upper", "match_level")]
#>                  trait    value         sd sd_scale      lower    upper
#> 204 cell_biovolume_um3 79.65812 0.40338445    log10 12.9006348 491.8686
#> 290           colonial  1.00000 0.06454054   linear  0.8735029   1.0000
#>     match_level
#> 204     species
#> 290     species
# The SD grows when the value comes from relatives:
d[d$trait == "max_body_length_cm" & d$status == "estimated",
  c("scientific_name", "value", "sd", "match_level", "uncertainty")]
#>          scientific_name value sd match_level uncertainty
#> 1639 Squalius pyrenaicus    26  0     species        none
# Only from the taxa themselves or their genus:
tr_genus <- get_traits(example_taxa, traits = "max_body_size", max_level = "genus")
#> Warning: 3 of 10 combinations of taxon and trait could not be estimated (no data up to the genus, relatives too distant for the model, or a classification that cannot be matched); see `status` and `reason`.
unique(as.data.frame(tr_genus)[, c("taxon_id", "match_level", "status")])
#>    taxon_id match_level         status
#> 1       t01        <NA> not_applicable
#> 2       t02        <NA> not_applicable
#> 3       t03        <NA> not_applicable
#> 4       t04        <NA> not_applicable
#> 5       t05        <NA> not_applicable
#> 6       t06       genus      estimated
#> 10      t07       genus      estimated
#> 14      t08       genus      estimated
#> 18      t09       genus      estimated
#> 22      t10       genus      estimated
#> 26      t11       genus      estimated
#> 30      t12        <NA>  not_estimable
#> 31      t13        <NA>  not_estimable
#> 32      t14       genus      estimated
#> 36      t15        <NA>  not_estimable
#> 37      t16        <NA> not_applicable
#> 38      t17        <NA> not_applicable
#> 39      t18        <NA> not_applicable
```

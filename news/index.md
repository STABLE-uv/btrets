# Changelog

## btrets 0.6.0

- New [`simulate()`](https://rdrr.io/r/stats/simulate.html) method for
  the results of
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md):
  joint draws of all the values, with the errors that the models share
  between taxa. The estimates of the nodes are drawn from the root down,
  each given that of its parent, with the means, variances and
  covariances of the model (the weight of the parent in each node, `b`,
  is a new column of the nodes of the reference); taxa matched to the
  same node take the same draw, and taxa of a genus or species without
  data share its deviation. Continuous traits are normal on the scale of
  their model, binary traits beta, and the categories and modalities of
  a taxon Dirichlet, so that every draw stays between 0 and 1 and the
  profiles sum to 1. The result, of class `btrets_simulation`, has
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`as.data.frame()`](https://rdrr.io/r/base/as.data.frame.html)
  methods, as the [`simulate()`](https://rdrr.io/r/stats/simulate.html)
  of *bmassa*.
- [`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
  takes the draws of
  [`simulate()`](https://rdrr.io/r/stats/simulate.html) and gives one
  row per draw and taxon (argument `draws`).
- [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
  keeps, in an attribute `"matching"`, the classification of the taxa
  and the node of each value, for
  [`simulate()`](https://rdrr.io/r/stats/simulate.html).
- Website of the package, built with *pkgdown* and published with GitHub
  Pages: <https://stable-uv.github.io/btrets/>.
- [`vignette("btrets")`](https://stable-uv.github.io/btrets/articles/btrets.md)
  has a section on the uncertainty in an analysis, and
  [`vignette("azoxystrobin")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md)
  carries it with [`simulate()`](https://rdrr.io/r/stats/simulate.html).

### Changes that alter results

- Binary, categorical and fuzzy-coded traits: the variances of the
  levels below a node, and between records of a taxon, now scale with
  the variance function of the node, *p*(1 - *p*) at its estimate (at
  least 10^-6), over its mean over the nodes of the data (`vmean`, a new
  column of the components of the reference; `vfun`, new columns of the
  nodes and the values of the nodes), as the variance of a binomial
  variable. A taxon of a node near 0 or 1 gets a smaller SD, one of a
  node near 0.5 a larger one. Leaving out taxa one at a time, the share
  inside the 95% intervals between probabilities of 0.2 and 0.8 rose
  from 82-84% to 96-99%, and that near 0 and 1 stays at 97-99%
  ([`vignette("validation")`](https://stable-uv.github.io/btrets/articles/validation.md)).
  The estimates do not change: scaling the variances inside the fit drew
  the estimates of sparse branches towards their parents and predicted
  the taxa left out worse (`dev/decisiones.md`).
- The SD of a taxon with records of its own of these traits scales
  likewise with the variance function at the estimate of the model for
  the taxon.
- [`vignette("azoxystrobin")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md):
  with the joint draws, the rotifers keep the tiny profile of their
  order in every draw, and the functional diversity of the zooplankton
  no longer rises with the draws; the difference between the effects of
  the fungicide on the size of the macroinvertebrates in the two
  habitats becomes uncertain (p = 0.066).

## btrets 0.5.0

- New vignette
  [`vignette("azoxystrobin")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md):
  from the raw files of a mesocosm experiment with the fungicide
  azoxystrobin (Amador et al. 2024) to the functional diversity of its
  phytoplankton, zooplankton and macroinvertebrates (community-weighted
  mean of size, Rao’s Q and FDis on Gower dissimilarities) and the
  effects of the habitat and of the fungicide, with the uncertainty of
  the traits carried into the tests by draws pooled with Rubin’s rules.
- New vignette
  [`vignette("validation")`](https://stable-uv.github.io/btrets/articles/validation.md):
  the values against the sources, the calibration of the prediction
  intervals with taxa left out one at a time, and an independent check
  with the cell biovolumes measured in Tuesday Lake (Michigan; Cohen et
  al. 2003, Jonsson et al. 2005), as distributed by the R package
  *cheddar* (Hudson et al. 2013).
- Data for the vignettes in `inst/extdata/`: the raw counts and the
  design of the experiment (CC BY 4.0) with the classification of its
  taxa (`data-raw/azoxystrobin.R`), the nodes of Tuesday Lake (BSD
  2-Clause) with the classification of its phytoplankton
  (`data-raw/tuesday_lake.R`), and the results of the taxa left out one
  at a time, which `dev/validation/coverage_model.R` now saves.
- The package has a logo.
- Known limitation, shown by both vignettes: the SDs of the categories
  and modalities of binary, categorical and fuzzy-coded traits come from
  models with the same variances whatever the probability and throughout
  the tree. They are too wide near 0 and 1 and in groups more uniform
  than the bulk of the data (such as the rotifers in the traits of the
  invertebrates), and too narrow in between. The SDs of the continuous
  traits are calibrated.

## btrets 0.4.0

- New source: FishBase (Froese and Pauly 2026, release 06/2026), the
  tables species, ecology, reproduc, maturity, popgrowth and fecundity
  read with *rfishbase* (`data-raw/download_fishbase.R`,
  `data-raw/fishbase.R`). It covers the 20 175 species of fresh or
  brackish waters (marine-only species are left out) and only values
  observed for each species: those FishBase estimates from relatives or
  from empirical equations, marks as doubtful or presumes, and growth
  parameters derived from Lmax, tmax or Lm, are left out. Licence CC
  BY-NC 4.0: the values that rest on FishBase may be used for
  non-commercial purposes only
  ([`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md),
  `inst/COPYRIGHTS`).
- 13 new traits of fish: salinity of the habitat (fresh, brackish,
  marine), position in the water column, migration, body shape, trophic
  level, feeding type, reproductive guild, spawning guild, parent that
  cares for the young, fertilization and, with one record per study,
  length at first maturity, growth coefficient K of von Bertalanffy and
  maximum absolute fecundity. The studies repeat species, so the
  variation between them is estimated.
- Four traits of amphibians now include fish: maximum adult body mass,
  maximum longevity, age at maturity (one record per study in FishBase,
  so its variation between records is now estimated) and parental care.
- `list_traits("fish")` gives 27 traits (10 before).
- Leaving out taxa one at a time, 95.1% of 4 395 values of 46 continuous
  traits fell inside their 95% intervals, and the variances fitted on
  the tree agree with *lme4* in 357 models (`dev/validation/`).

### Changes that alter results

- The maximum body length of fish comes from FishBase 2026 instead of
  FISHMORPH, which had taken it from FishBase 2020 (with both, a species
  would count twice): 18 594 records instead of 8 342; disc widths and
  other measures are left out; standard, total and fork lengths are
  pooled, as in FISHMORPH. FISHMORPH gives the other nine traits.
- The variation between records of a taxon is now estimated only when
  the records that repeat a taxon are at least 30 and at least a tenth
  of the taxa of the lowest level. In sources with one record per
  species, the only repeated taxa are a few species that the COL XR
  merges as synonyms (37 of 18 557 in the table of species of FishBase,
  up to 187 of 6 104 in AmphiBIO), and their differences were taken as
  the variation within every species: the maximum length of a fish with
  a record of its own would have had a 95% interval from a third to
  three times its value. These traits now take their records as known
  (`sd = 0` for a taxon with records): in AmphiBIO, the maximum body
  size, developmental mode, diel activity, foraging stratum and
  reproductive output per year.
- *Aphanius chantrei*, which the COL XR gives as a synonym of a mullet,
  is placed in its genus (`data-raw/taxa_manual.csv`).

## btrets 0.3.0

- Every value now comes with its uncertainty, as in *bmassa*: for each
  taxon and trait (and each category or modality),
  [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
  gives a mean (`value`), a standard deviation (`sd`, on the scale given
  by `sd_scale`: `"log10"` for the continuous traits averaged with
  geometric means, `"linear"` for the others), a prediction interval
  (`lower`, `upper`, `level`, `interval = "prediction"`) and the
  components of the SD (`uncertainty`: `"parameter"`, `"between_taxa"`,
  `"within_taxon"`, or `"none"` when the records are taken as known).
  New argument `level` (default 0.95).
- The values come from hierarchical models fitted to the records of the
  sources, one per trait and one per category or modality of the
  categorical and fuzzy-coded traits: random intercepts for the nested
  taxonomic levels that add at least ten taxa to the level above, fixed
  intercepts for the level above them when it holds fewer (the classes
  of fish, the orders of amphibians), and the variation between records
  of a taxon (varieties, subspecies, sources) when at least 30 records
  repeat a taxon; otherwise the records of a taxon are taken as known.
  The variances are fitted by REML, with the restricted likelihood
  computed exactly on the tree of the taxa (the fits are those of
  *lme4*, which cannot fit the many categories whose records of a taxon
  never differ), and the estimates and conditional variances of the
  nodes are the BLUPs and Henderson’s prediction error variances, also
  computed exactly on the tree (`data-raw/model_helpers.R`,
  `data-raw/fit_models.R`; checks against *lme4* and against a dense
  calculation in `dev/validation/check_model.md`).
- The SD of a value taken from relatives grows with each level between
  the taxon and the node it comes from (a new species of the genus, a
  new genus of the family…). Leaving out taxa one at a time, 95.1% of 3
  955 values of 42 continuous traits fell inside their 95% intervals
  (`dev/validation/coverage_model.md`).
- `max_level` is `"root"` by default (no limit, as in *bmassa*) and can
  also be `"kingdom"`; the reference has kingdom nodes and a root per
  trait. A taxon whose relatives lie across a level whose variation the
  data cannot estimate (a fish of a class without data, a crustacean for
  a trait of rotifers) is `"not_estimable"`, with the reason.
- [`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
  has an argument `what`: `"value"`, `"sd"`, `"lower"` or `"upper"`.
- [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)
  has new columns `lowest_level` (the lowest level resolved by the data
  of the trait), `within_taxon` and `n_records`.
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  has a new table `components` (the variance components by trait,
  modality and level); its `traits` table has `scale`, `lowest_level`,
  `within_taxon` and `n_records`; its `nodes` table has `pev` (the
  conditional variance), `estimable` and `n_records`, and its
  `node_values` table `pev`.
- [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
  and
  [`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
  give `n_records` (records below the node) instead of `n_values`.

### Changes that alter results

- A value taken from relatives is the estimate of the model for their
  node, which weighs each child by the records below it and pulls the
  nodes with few records towards their parent, instead of the mean of
  the children of the node, each with the same weight. Records
  identified at the rank of a node (“Genus sp.”, genera coded as a
  whole) count with the other data of the node, as an unknown species or
  genus of their own.
- A taxon with records of its own keeps their mean, as before, but a
  trait coded by genus (`lowest_level = "genus"`) has no species nodes:
  a species takes the value of its genus.
- The categories and modalities of a node use the same weights (those of
  the variances summed over the modalities of the trait), so that they
  sum to 1; their SDs are those of the model of each modality.
- Taxa without data up to the family now get values from more distant
  relatives, with larger SDs: in the example, the invertebrate traits of
  *Potamopyrgus antipodarum* come from its order.
- The body elongation of FISHMORPH is now averaged with geometric means
  and modelled on the log10 scale (a ratio of 1 or more, skewed: from
  1.03 to 44).
- `sd_log10` is gone: `sd` with `sd_scale = "log10"` takes its place,
  with another meaning (the SD of a prediction, not the spread of the
  values averaged in a node).

## btrets 0.2.0

- Seven new sources in the reference
  ([`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)),
  111 new traits (140 in all) and two new broad groups with traits:
  - phytoplankton: the French water bodies of Laplace-Treyture et
    al. (2021), 636 taxa (life form, geometric forms, cell dimensions
    and biovolumes, size classes, flagella, aerotopes and other
    structures, pigments, potential toxins, reproduction, water type,
    trophic state, functional groups);
  - zooplankton: crustaceans of Canadian lakes (LakePulse, Beisner et
    al. 2021: feeding type, lake zone, trophic group) and the 138
    rotifer genera of Obertegger and Wallace (2023) (habitat, trophi,
    lorica, defence, foot, corona and six feeding classifications);
  - macroinvertebrates: dispersal traits of DISPERSE (Sarremejane et al.
    2020), 480 European taxa;
  - fish: FISHMORPH (Brosse et al. 2021), maximum body length and nine
    morphological ratios of 8 342 freshwater species;
  - amphibians: AmphiBIO (Oliveira et al. 2017), 6 776 species, and the
    86 European species of Trochet et al. (2014).
- Continuous traits can be averaged with arithmetic means (ratios,
  counts and positions that can be 0, such as the FISHMORPH ratios or
  the number of flagella):
  [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)
  and the `traits` table of
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  have a new column `mean` (`"geometric"` or `"arithmetic"`); `sd_log10`
  is `NA` for the traits with arithmetic means.
- A trait can be fed by several sources (`source_id` separated by `;`):
  their records are pooled.
- The `record_taxa` table of
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  has a new column `broad_group`; `resolution` can be `"tribe"` or
  `"subfamily"` (records of DISPERSE coded at those levels, which are
  records of their family).
- `example_taxa` has two more taxa: an amphibian (*Pelophylax perezi*)
  and a bacterium (*Polynucleobacter necessarius*), whose broad group
  has no traits.
- [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md),
  [`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
  and
  [`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
  are faster: the keys of the nodes are computed once per session and
  the tables are built without loops over taxa or columns (2 000 taxa:
  0.4 s instead of 4 s with the new reference).

### Changes that alter results

- The cell biovolume, the presence of flagella, the trophic mode and the
  functional groups of Padisák et al. (2009) pool the records of Rimet
  and Druart (2018) and Laplace-Treyture et al. (2021): taxa in both
  sources, and the genera and families above them, change. For instance,
  the cell biovolume of *Microcystis aeruginosa* is the geometric mean
  of 65.4 and 97 um3 (79.7 um3; 65.4 in 0.1.0). The functional groups
  gain the code Q.
- [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md)
  has the column `mean` after `unit`: code that selects its columns by
  position must be checked.
- The fish of `example_taxa` (`t16`) now has traits.

## btrets 0.1.0

First version.

- [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
  gives the traits of a list of taxa from their own node of the taxonomy
  or from their closest relatives with data, up to `max_level` (default
  `"family"`);
  [`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
  says from which level each trait would come;
  [`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
  gives one row per taxon;
  [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md),
  [`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)
  and
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md)
  describe the reference.
- The vignette
  [`vignette("btrets")`](https://stable-uv.github.io/btrets/articles/btrets.md)
  goes through the workflow and the methodological decisions with the
  example list of the package.
- Reference: 19 phytoplankton traits of Rimet and Druart (2018) and 10
  fuzzy-coded traits of invertebrate genera (compilation of Tachet,
  PondFX and Poff et al. 2006), with the taxonomy of the COL26.10 XR.
- [`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
  comes from *bmassa* 0.7.0, with these changes:
  - the zooplankton accepts protists (kingdoms Chromista and Protozoa),
    for ciliates;
  - among homonyms of the same preference, the one whose classification
    agrees with more of the ranks given comes first (the oligochaete
    genus *Branchiura*, given with its phylum, before the crustacean
    class);
  - an epithet ending in -i and the same epithet ending in -ii are the
    same name;
  - a nominotypical subgenus returned without its genus gets the genus
    of the same name, and a one-word name is never taken as a species.

### Changes that alter results

None (first version).

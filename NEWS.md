# btrets 0.1.0

First version.

* `get_traits()` gives the traits of a list of taxa from their own node of
  the taxonomy or from their closest relatives with data, up to `max_level`
  (default `"family"`); `check_coverage()` says from which level each trait
  would come; `pivot_traits()` gives one row per taxon; `list_traits()`,
  `cite_sources()` and `get_reference()` describe the reference.
* The vignette `vignette("btrets")` goes through the workflow and the
  methodological decisions with the example list of the package.
* Reference: 19 phytoplankton traits of Rimet and Druart (2018) and 10
  fuzzy-coded traits of invertebrate genera (compilation of Tachet, PondFX and
  Poff et al. 2006), with the taxonomy of the COL26.10 XR.
* `standardize_taxa()` comes from *bmassa* 0.7.0, with these changes:
  * the zooplankton accepts protists (kingdoms Chromista and Protozoa), for
    ciliates;
  * among homonyms of the same preference, the one whose classification
    agrees with more of the ranks given comes first (the oligochaete genus
    *Branchiura*, given with its phylum, before the crustacean class);
  * an epithet ending in -i and the same epithet ending in -ii are the same
    name;
  * a nominotypical subgenus returned without its genus gets the genus of
    the same name, and a one-word name is never taken as a species.

## Changes that alter results

None (first version).

# *btrets*: Functional Traits of Aquatic Taxa from Harmonized Databases

Gives the functional traits of aquatic taxa from harmonized reference
databases: the values of each taxon or, when it has none, the mean of
its closest relatives with data in the taxonomy of the Catalogue of
Life, up to a chosen level. Its architecture (taxonomy, sources,
coverage) is that of the package *bmassa*, and a table of taxa
standardized by either package can be used by both.

## Details

Workflow:

- [`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md):
  classification and identifier of each taxon in the Catalogue of Life
  (needs internet).

- [`list_traits()`](https://stable-uv.github.io/btrets/reference/list_traits.md):
  the traits of the reference, by broad group.

- [`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md):
  from which taxonomic level each trait of each taxon would come.

- [`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md):
  the traits of each taxon, with the level, the name and the sources of
  the node they come from.

- [simulate()](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md):
  joint draws of the values, with the errors that the models share
  between taxa, to carry their uncertainty to an analysis.

- [`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md):
  one row per taxon (and draw) and one column per trait or modality.

- [`cite_sources()`](https://stable-uv.github.io/btrets/reference/cite_sources.md)
  and
  [`get_reference()`](https://stable-uv.github.io/btrets/reference/get_reference.md):
  the sources to cite and the reference tables.

## See also

Useful links:

- <https://stable-uv.github.io/btrets/>

- <https://github.com/STABLE-uv/btrets>

- Report bugs at <https://github.com/STABLE-uv/btrets/issues>

## Author

**Maintainer**: Pablo Amador Crespo <pamadorc@gmail.com>
([ORCID](https://orcid.org/0000-0002-3793-8794)) \[copyright holder\]

Authors:

- Andreu Rico ([ORCID](https://orcid.org/0000-0002-1820-4218))

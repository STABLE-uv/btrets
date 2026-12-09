# data-raw

Scripts and tables that build the reference of *btrets* (`R/sysdata.rda`,
object `ref_tables`) and the example data (`data/example_taxa.rda`). This
folder is excluded from the package tarball (`.Rbuildignore`). The public
repository holds only the scripts and this file; the tables (source registry,
vocabulary, manual corrections and `derived/`) are in the development
repository.

The original files are not kept in the repository: the scripts read them
from the folder given by the environment variable `BTRETS_DATABASES`
(default `data-raw/databases`), with one subfolder per source as in the
`files` column of `sources.csv`, and check their MD5 checksums:

```r
Sys.setenv(BTRETS_DATABASES = "path/to/databases")
```

Run the scripts from the package root, in a UTF-8 locale (for instance
`LANG=C.UTF-8`), in this order:

| Script | Builds | Notes |
|---|---|---|
| `rimet_druart.R` | `derived/records_rimet_druart_2018.csv`, `derived/names_rimet_druart_2018.csv`, `derived/rimet_druart_log.md` | Records of the phytoplankton database of Rimet and Druart (2018); rows that are not taxa (cysts, single cells of colonial taxa, empty loricae, size groups, composites) are left out and listed in the log. Package *readxl*. |
| `invertebrate_traits.R` | `derived/records_amador_invertebrates.csv`, `derived/names_amador_invertebrates.csv`, `derived/invertebrate_traits_log.md` | Fuzzy-coded traits of invertebrate genera (`traits.xlsx`); the resolution of each record is the finest level at which the Tachet, PondFX and Poff et al. (2006) data were used. Package *readxl*. |
| `taxonomy_colxr.R` | `derived/taxa_colxr.csv`, `derived/taxa_colxr_log.md` | Names matched with the COL XR by `standardize_taxa()` of this package, with the corrections of `taxa_manual.csv`; `taxa_colxr.csv` is also the cache (`BTRETS_COLXR_REFRESH = "true"` sends all the queries again). Internet; packages *pkgload*, *curl*, *jsonlite*. |
| `build_reference.R` | `R/sysdata.rda`, `derived/build_reference_log.md` | Nodes of the taxonomy and their values (see the header of the script). Sources whose records cannot be redistributed are left out unless `BTRETS_INCLUDE_PENDING = "true"` (a build that is not distributed). |
| `examples.R` | `data/example_taxa.rda` | Internet; packages *pkgload*, *usethis*. |
| `check_permissions.R` | report | With `--release`, an error if `R/sysdata.rda` holds records of a source that cannot be redistributed. |

## Tables

| File | Content |
|---|---|
| `sources.csv` | Source registry: citation, DOI, data URL, licence, `status` (`included`, `planned`, `excluded`), `permission` (`not_needed`, `pending`, `unverified`, `granted`, `refused`, `not_requested`; see `sources.R`), original files and MD5 checksums, note. |
| `vocabulary.csv` | One row per trait: identifier, type (`continuous`, `binary`, `categorical`, `fuzzy`), unit, broad groups, source, label and definition. |
| `modalities.csv` | Categories and fuzzy modalities of each trait, with the name or code of the column or value in the source. |
| `taxa_manual.csv` | Names corrected by hand before the query to the COL XR, with the reason. |

## Adding a source

1. Add a row to `sources.csv` (with its licence and permission) and put the
   original file in `BTRETS_DATABASES/<source_id>/`.
2. Add its traits to `vocabulary.csv` and `modalities.csv` (reuse the traits
   that already exist when the definition is the same).
3. Write `data-raw/<source>.R`, which writes `derived/records_<source_id>.csv`
   (`record_id`, `trait`, `modality`, `value`) and
   `derived/names_<source_id>.csv` (`record_id`, `source_id`,
   `original_name`, `query`, `level`, `broad_group`, `hint_phylum`,
   `hint_class`, `hint_order`, `hint_family`, `resolution`,
   `species_unplaced`).
4. Run `taxonomy_colxr.R` and `build_reference.R`, and check the logs.

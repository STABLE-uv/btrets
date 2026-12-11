# data-raw

Scripts and tables that build the reference of *btrets* (`R/sysdata.rda`,
object `ref_tables`), the example data (`data/example_taxa.rda`) and the data
of the vignettes (`inst/extdata/`). This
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

`download_sources.R` downloads the original files that can be downloaded
with a script and checks their SHA-256 checksums; the supplement of
Obertegger and Wallace (2023) must be saved by hand from the page of the
article (`water-15-01459-s001.zip`, in `obertegger_wallace_2023/`).
`download_fishbase.R` writes the tables of FishBase used by the package
(release v26.06, read with *rfishbase* >= 5.0.4) as CSV files in
`froese_pauly_2026/`, with `download_info.csv` (rows, columns and MD5 of
each file).
`source_helpers.R` holds the functions shared by the scripts of the sources
added since version 0.2.0, and `model_helpers.R` those of the models of the
traits (version 0.3.0), used by `fit_models.R`, `build_reference.R` and the
checks of `dev/validation/`.

Run the scripts from the package root, in a UTF-8 locale (for instance
`LANG=C.UTF-8`), in this order:

| Script | Builds | Notes |
|---|---|---|
| `rimet_druart.R` | `derived/records_rimet_druart_2018.csv`, `derived/names_rimet_druart_2018.csv`, `derived/rimet_druart_log.md` | Records of the phytoplankton database of Rimet and Druart (2018); rows that are not taxa (cysts, single cells of colonial taxa, empty loricae, size groups, composites) are left out and listed in the log. Package *readxl*. |
| `invertebrate_traits.R` | `derived/records_amador_invertebrates.csv`, `derived/names_amador_invertebrates.csv`, `derived/invertebrate_traits_log.md` | Fuzzy-coded traits of invertebrate genera (`traits.xlsx`); the resolution of each record is the finest level at which the Tachet, PondFX and Poff et al. (2006) data were used. Package *readxl*. |
| `laplace_treyture.R` | `derived/records_laplace_treyture_2021.csv`, `derived/names_laplace_treyture_2021.csv`, `derived/laplace_treyture_log.md` | Phytoplankton of French water bodies (Laplace-Treyture et al. 2021). |
| `lakepulse_zooplankton.R` | `derived/*_beisner_2021.csv`, `derived/lakepulse_zooplankton_log.md` | Crustacean zooplankton of LakePulse (Beisner et al. 2021); one record per taxon, without the mean length and the copepodids. |
| `rotifer_traits.R` | `derived/*_obertegger_wallace_2023.csv`, `derived/rotifer_traits_log.md` | Rotifer genera (Obertegger and Wallace 2023, Table S2). Package *readxl*. |
| `disperse.R` | `derived/*_sarremejane_2020.csv`, `derived/disperse_log.md` | DISPERSE (Sarremejane et al. 2020); subfamilies and tribes are records of their family. Package *readxl*. |
| `fishmorph.R` | `derived/*_brosse_2021.csv`, `derived/fishmorph_log.md` | FISHMORPH (Brosse et al. 2021), without the maximum body length (taken from FishBase). |
| `fishbase.R` | `derived/*_froese_pauly_2026.csv`, `derived/fishbase_log.md` | FishBase (Froese and Pauly 2026, release v26.06): species of fresh or brackish waters, values observed for each species (one record per species, stock or study, depending on the table). Licence CC BY-NC 4.0. |
| `amphibio.R` | `derived/*_oliveira_2017.csv`, `derived/amphibio_log.md` | AmphiBIO (Oliveira et al. 2017). |
| `trochet_amphibians.R` | `derived/*_trochet_2014.csv`, `derived/trochet_amphibians_log.md` | European amphibians (Trochet et al. 2014). Package *readxl*. |
| `taxonomy_colxr.R` | `derived/taxa_colxr.csv`, `derived/taxa_colxr_log.md` | Names matched with the COL XR by `standardize_taxa()` of this package, with the corrections of `taxa_manual.csv`; `taxa_colxr.csv` is also the cache (`BTRETS_COLXR_REFRESH = "true"` sends all the queries again). Internet; packages *pkgload*, *curl*, *jsonlite*. |
| `fit_models.R` | `derived/model_components.csv`, `derived/model_fits.csv`, `derived/model_fit_log.md` | Variance components of the hierarchical model of each trait and of each category or modality, fitted by REML on the tree of the taxa (`model_helpers.R`, where the model is described). Packages *minqa* and *parallel* (`BTRETS_CORES` cores, default 2); about five minutes on two cores. |
| `build_reference.R` | `R/sysdata.rda`, `derived/build_reference_log.md` | Nodes of the taxonomy with the estimates of the models, their conditional variances, the weights of their parents for the joint draws of `simulate()` and, for binary, categorical and fuzzy-coded traits, their variance function and its means by level (version 0.6.0), and the components (see the header of the script); it stops if the components are not those of the data (run `fit_models.R` again). Sources whose records cannot be redistributed are left out unless `BTRETS_INCLUDE_PENDING = "true"` (a build that is not distributed). |
| `examples.R` | `data/example_taxa.rda` | Internet; packages *pkgload*, *usethis*. |
| `azoxystrobin.R` | `inst/extdata/azoxystrobin/` | Raw counts and design of the mesocosm experiment of Amador et al. (2024), from its workbook (`BTRETS_AZOXY_XLSX`, package *readxl*) or copied from *bmassa*, with their MD5; with `BTRETS_AZOXY_TAXA = "true"`, the classification of the taxon units of the vignette (`taxa.csv`; internet). |
| `tuesday_lake.R` | `inst/extdata/tuesday_lake/` | Nodes of Tuesday Lake 1984 and 1986 (Jonsson et al. 2005), from *cheddar* or copied from *bmassa*, with their MD5, and the classification of its phytoplankton (`taxa.csv`; internet). |
| `check_permissions.R` | report | With `--release`, an error if `R/sysdata.rda` holds records of a source that cannot be redistributed. |

## Tables

| File | Content |
|---|---|
| `sources.csv` | Source registry: citation, DOI, data URL, licence, `status` (`included`, `planned`, `excluded`), `permission` (`not_needed`, `pending`, `unverified`, `granted`, `refused`, `not_requested`; see `sources.R`), original files and MD5 checksums, note. |
| `vocabulary.csv` | One row per trait: identifier, type (`continuous`, `binary`, `categorical`, `fuzzy`), unit, mean of the continuous traits (`geometric` or `arithmetic`), broad groups, sources (separated by `;` when several sources feed the trait), label and definition. |
| `modalities.csv` | Categories and fuzzy modalities of each trait, with the name or code of the column or value in the source. |
| `taxa_manual.csv` | Names corrected by hand before the query to the COL XR, with the reason. |

## Adding a source

1. Add a row to `sources.csv` (with its licence and permission) and put the
   original file in `BTRETS_DATABASES/<source_id>/`.
2. Add its traits to `vocabulary.csv` and `modalities.csv` (reuse the traits
   that already exist when the definition is the same).
3. Write `data-raw/<source>.R` (with the functions of `source_helpers.R`),
   which writes `derived/records_<source_id>.csv`
   (`record_id`, `trait`, `modality`, `value`) and
   `derived/names_<source_id>.csv` (`record_id`, `source_id`,
   `original_name`, `query`, `level`, `broad_group`, `hint_phylum`,
   `hint_class`, `hint_order`, `hint_family`, `resolution`,
   `species_unplaced`).
4. Run `taxonomy_colxr.R`, `fit_models.R` and `build_reference.R`, and check the logs.

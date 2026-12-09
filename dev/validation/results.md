# Independent check against the Excel files

Run on 2026-12-09 with R version 4.3.3 (2024-02-29) (script: dev/validation/check_values.R).

| Case | Expected (Excel file, by hand) | get_traits() | Equal |
|---|---|---|---|
| M. aeruginosa: cell biovolume (row of the Excel file) | 65.4167 | 65.4167 | yes |
| M. aeruginosa: cells per colony | 80 | 80 | yes |
| M. aeruginosa: colonial | 1 | 1 | yes |
| A. formosa: biovolume, geometric mean of 1 rows | 260 | 260 | yes |
| A. formosa: colonial, mean of the rows | 1 | 1 | yes |
| Baetidae: maximum body size, mean of 4 genera (Baetis, Callibaetis, Cloeon, Procloeon) | 0, 0.9375, 0.0625, 0 | 0, 0.9375, 0.0625, 0 | yes |
| Chironomidae: voltinism, mean of 14 genera | 0, 0.33, 0.67 | 0, 0.33, 0.67 | yes |
| Staurastrum: biovolume, geometric mean of 16 species (rows of the Excel file) | 8379.71 | 8379.71 | yes |
| Staurastrum: n_values = number of species | 16 | 16 | yes |

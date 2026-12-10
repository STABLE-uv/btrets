# Independent check against the original files

Run on 2026-12-09 with R version 4.3.3 (2024-02-29) (script: dev/validation/check_values.R).

| Case | Expected (original file, by hand) | get_traits() | Equal |
|---|---|---|---|
| M. aeruginosa: cell biovolume, geometric mean of the rows of both sources | 79.6581 | 79.6581 | yes |
| M. aeruginosa: cells per colony | 80 | 80 | yes |
| M. aeruginosa: colonial | 1 | 1 | yes |
| M. aeruginosa: potential microcystin production (French file) | 1 | 1 | yes |
| M. aeruginosa: aerotopes (French file) | 1 | 1 | yes |
| A. formosa: biovolume, geometric mean of 1 rows (Rimet and Druart) and 1 (French file) | 260 | 260 | yes |
| A. formosa: colonial, mean of the rows | 1 | 1 | yes |
| Baetidae: maximum body size, mean of 4 genera (Baetis, Callibaetis, Cloeon, Procloeon) | 0, 0.9375, 0.0625, 0 | 0, 0.9375, 0.0625, 0 | yes |
| Chironomidae: voltinism, mean of 14 genera | 0, 0.33, 0.67 | 0, 0.33, 0.67 | yes |
| Staurastrum: biovolume, geometric mean of 23 species (rows of both files) | 8479.76 | 8479.76 | yes |
| Staurastrum: n_values = number of species | 23 | 23 | yes |
| Planktothrix: aerotopes, mean of 2 species (French file) | 1 | 1 | yes |
| Daphnia: share of D-filtration among 14 species (LakePulse) | 1 | 1 | yes |
| Keratella: trophi type malleate (share 1) | 1 | 1 | yes |
| Keratella: foot (no = 0) | 0 | 0 | yes |
| Gammarus: dispersal strategy, codes divided by their sum (DISPERSE) | 0.6, 0.4, 0, 0 | 0.6, 0.4, 0, 0 | yes |
| Squalius pyrenaicus: maximum body length (FISHMORPH row) | 26 | 26 | yes |
| Squalius pyrenaicus: oral gape position (FISHMORPH row) | 0.495101 | 0.495101 | yes |
| Squalius sp.: oral gape position, arithmetic mean of 10 species | 0.497252 | 0.497252 | yes |
| Pelophylax perezi: maximum body size (AmphiBIO row) | 86 | 86 | yes |
| Pelophylax perezi: foraging strata recorded, each with the same weight (AmphiBIO) | 0, 0.5, 0.5, 0 | 0, 0.5, 0.5, 0 | yes |
| Pelophylax perezi: snout-to-vent length, geometric mean of 2 rows (Pelophylax grafi, Pelophylax perezi; Trochet et al.) | 71.9472 | 71.9472 | yes |

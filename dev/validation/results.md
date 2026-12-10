# Independent check against the original files

Run on 2026-12-10 with R version 4.3.3 (2024-02-29) (script: dev/validation/check_values.R).

| Case | Expected (original file, by hand) | get_traits() | Equal |
|---|---|---|---|
| M. aeruginosa: cell biovolume, geometric mean of the rows of both sources | 79.6581 | 79.6581 | yes |
| M. aeruginosa: cells per colony | 80 | 80 | yes |
| M. aeruginosa: colonial | 1 | 1 | yes |
| M. aeruginosa: potential microcystin production (French file) | 1 | 1 | yes |
| M. aeruginosa: aerotopes (French file) | 1 | 1 | yes |
| A. formosa: biovolume, geometric mean of 1 rows (Rimet and Druart) and 1 (French file) | 260 | 260 | yes |
| A. formosa: colonial, mean of the rows | 1 | 1 | yes |
| Baetis: maximum body size, codes of its row divided by their sum | 0, 0.75, 0.25, 0 | 0, 0.75, 0.25, 0 | yes |
| Chironomidae: voltinism, records = genera with codes | 14 | 14 | yes |
| Chironomidae: voltinism, modalities sum to 1 | 1 | 1 | yes |
| Staurastrum sebaldi: biovolume, geometric mean of its 3 rows (both files) | 16804.5 | 16804.5 | yes |
| Staurastrum: records = rows of the genus with a biovolume (both files) | 33 | 33 | yes |
| Planktothrix agardhii: aerotopes, mean of its 1 rows (French file) | 1 | 1 | yes |
| Daphnia: share of D-filtration among 14 species (LakePulse) | 1 | 1 | yes |
| Keratella: trophi type malleate (share 1) | 1 | 1 | yes |
| Keratella: foot (no = 0) | 0 | 0 | yes |
| Gammarus: dispersal strategy, codes divided by their sum (DISPERSE) | 0.6, 0.4, 0, 0 | 0.6, 0.4, 0, 0 | yes |
| Squalius pyrenaicus: oral gape position (FISHMORPH row) | 0.495101 | 0.495101 | yes |
| Squalius: oral gape position, records = rows of the genus with a value (FISHMORPH) | 10 | 10 | yes |
| Pelophylax perezi: maximum body size (AmphiBIO row) | 86 | 86 | yes |
| Pelophylax perezi: foraging strata recorded, each with the same weight (AmphiBIO) | 0, 0.5, 0.5, 0 | 0, 0.5, 0.5, 0 | yes |
| Pelophylax perezi: snout-to-vent length, geometric mean of 2 rows (Pelophylax grafi, Pelophylax perezi; Trochet et al.) | 71.9472 | 71.9472 | yes |
| Squalius pyrenaicus: maximum length, geometric mean of 1 FishBase row(s) | 26 | 26 | yes |
| Anguilla anguilla: salinity of the habitat, flags of FishBase divided by their sum | 0.333333, 0.333333, 0.333333 | 0.333333, 0.333333, 0.333333 | yes |
| Barbus barbus: trophic level, mean of 1 stock(s) (diet, or else food items) | 3.1 | 3.1 | yes |
| Gadus morhua: length at first maturity, geometric mean of 80 studies | 56.0686 | 56.0686 | yes |
| Gadus morhua: length at first maturity, records = studies | 80 | 80 | yes |
| Abactochromis labrosus: parental care, share of 1 stock(s) with a caring parent | 1 | 1 | yes |
| Abactochromis labrosus: parent that cares, share of the female | 1 | 1 | yes |

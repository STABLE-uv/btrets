# Functional diversity in a mesocosm experiment with a fungicide

``` r

library(btrets)
```

This vignette goes through a real data set, from the files of an
experiment to a statistical test: it gives the taxa of the experiment
their traits, computes the functional diversity of every sample, tests
whether the habitat and a fungicide changed it, and carries the
uncertainty of the traits into the tests.

The data are those of Amador et al. (2024): 24 outdoor mesocosms of 1230
L (140 cm in diameter, 80 cm of water) with the communities of two
habitats of the Albufera Natural Park (Valencia, Spain), a eutrophic
lake and a water spring, exposed to the fungicide azoxystrobin (controls
and 2, 20 and 200 µg/L, applied twice 14 days apart; three mesocosms
each). Phytoplankton, zooplankton and macroinvertebrates were sampled 7
days before the first application and 7, 21, 35 and 56 days after it.
The package ships the raw files, the same as the R package *bmassa*
(Amador & Rico 2026), under a CC BY 4.0 licence: please cite the article
when you use them.

## The raw files

Four files: the design of the experiment and one table per community, as
the counts were entered, one row per sample and one column per taxon.
The phytoplankton are cells per millilitre, the zooplankton individuals
per litre and the macroinvertebrates the individuals caught in the two
traps (30 × 10 cm each) of each mesocosm and date. The treatment is `W`
for the eutrophic lake and `S` for the water spring.

``` r

path <- function(file) system.file("extdata", "azoxystrobin", file, package = "btrets")
design <- read.csv(path("design.csv"))
phyto <- read.csv(path("phytoplankton.csv"), check.names = FALSE)
zoo <- read.csv(path("zooplankton.csv"), check.names = FALSE)
macro <- read.csv(path("macroinvertebrates.csv"), check.names = FALSE)
head(design, 4)
#>    tank treatment        habitat concentration_ug_L replicate volume_L depth_m area_m2
#> 1 W-0-1         W eutrophic_lake                  0         1     1230     0.8    1.54
#> 2 W-0-2         W eutrophic_lake                  0         2     1230     0.8    1.54
#> 3 W-0-3         W eutrophic_lake                  0         3     1230     0.8    1.54
#> 4 W-2-1         W eutrophic_lake                  2         1     1230     0.8    1.54
phyto[1:3, 1:6]
#>   Day Treatment Concentration Rhodomonas sp Cryptomonas sp Desmodesmus spp.
#> 1  -7         W             0          28.0              0             22.0
#> 2  -7         W             0           0.0              0              0.8
#> 3  -7         W             0          15.3              0              1.6
```

## Taxon units

Each column of taxa is a taxon unit. Its label is turned into a
scientific name: qualifiers such as “sp”, “spp.” and “(lineal)” go, and
so do the life stages, since the traits are those of the taxon (the
larvae and the adults of a beetle are two units with the same traits);
misspellings are corrected. The nauplii are copepods, the water mites
(Hydracarina) belong to the order Trombidiformes, and the small coccal
algae are taken as green algae (Chlorophyta).

``` r

units <- rbind(
  data.frame(broad_group = "phytoplankton", raw_name = names(phyto)[-(1:3)]),
  data.frame(broad_group = "zooplankton", raw_name = names(zoo)[-(1:3)]),
  data.frame(broad_group = "macroinvertebrate", raw_name = names(macro)[-(1:3)]))
units$taxon_id <- gsub("^_+|_+$", "", gsub("[^a-z0-9]+", "_", tolower(units$raw_name)))
nm <- sub(" \\(adult\\)$| larvae$| \\(small larva\\)$| pupa$| \\(lineal\\)$", "", units$raw_name)
nm <- sub("(_| )spp?\\.?( [0-9]+)?( \\(small\\))?$", "", nm)
fixes <- c(Dyctiosphaerium = "Dictyosphaerium", Ankystrodesmus = "Ankistrodesmus",
           Chroccoccus = "Chroococcus", Pseudonitzschia = "Pseudo-nitzschia",
           "Coccal < 5 um" = "Chlorophyta", Chidorus = "Chydorus", Leidigia = "Leydigia",
           Ciclopoida = "Cyclopoida", Nauplii = "Copepoda",
           "Brachionus havanensis" = "Brachionus havanaensis",
           Orthocladineae = "Orthocladiinae", "Physella Acuta" = "Physella acuta",
           Hydracarina = "Trombidiformes")
fix <- nm %in% names(fixes)
nm[fix] <- fixes[nm[fix]]
units$scientific_name <- nm
units[units$scientific_name != units$raw_name, c("raw_name", "scientific_name")][1:8, ]
#>            raw_name scientific_name
#> 1     Rhodomonas sp      Rhodomonas
#> 2    Cryptomonas sp     Cryptomonas
#> 3  Desmodesmus spp.     Desmodesmus
#> 6         Ankyra sp          Ankyra
#> 7   Pediastrum spp.      Pediastrum
#> 11    Coccal < 5 um     Chlorophyta
#> 13   Ankystrodesmus  Ankistrodesmus
#> 14  Dyctiosphaerium Dictyosphaerium
```

Three labels are left out: *Vorticella*, a ciliate counted both in the
phytoplankton and in the zooplankton; “Coccal colony”, which names no
taxon; and *Pleurogyra*, which is not in the Catalogue of Life.

``` r

units <- units[!units$raw_name %in% c("Vorticella", "Coccal colony", "Pleurogyra"), ]
table(units$broad_group)
#> 
#> macroinvertebrate     phytoplankton       zooplankton 
#>                29                42                33
```

## Classification

[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
gives each name the classification of the Catalogue of Life (COL XR), on
which the models of the traits rest. The order of the dragonflies tells
*Anisoptera* apart from a genus of bush crickets of the same name, and
the classification given is kept for *Cyclopoida*, *Calanoida* and
*Hirudinea*, which are not found by name in the COL XR:

``` r

hints <- data.frame(
  raw_name = c("Zygoptera", "Anisoptera", "Ciclopoida", "Calanoida", "Hirudinea"),
  phylum = c("Arthropoda", "Arthropoda", "Arthropoda", "Arthropoda", "Annelida"),
  class = c("Insecta", "Insecta", "Copepoda", "Copepoda", "Clitellata"),
  order = c("Odonata", "Odonata", "Cyclopoida", "Calanoida", NA))
k <- match(units$raw_name, hints$raw_name)
for (col in c("phylum", "class", "order")) units[[col]] <- hints[[col]][k]
```

[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
needs internet, so the vignette reads its result, kept with the data:

``` r

taxa <- standardize_taxa(units[c("taxon_id", "broad_group", "scientific_name", "phylum",
                                 "class", "order")])
```

``` r

taxa <- read.csv(path("taxa.csv"), colClasses = "character")
unique(stats::na.omit(taxa$col_release))
#> [1] "COL26.10 XR"
```

Its notes (column `note`) are homonyms in other groups (*Cosmarium* is
also a genus of plants) and the names not found.

## Traits

The functional diversity of a community is that of the traits shared by
its units. For the phytoplankton, nine traits: the biovolume of the
cell; the forms that change how cells sink, are eaten and take up
nutrients (colonies, filaments, mucilage and a siliceous skeleton);
motility (flagella) and buoyancy (aerotopes); nitrogen fixation
(heterocytes); and the trophic mode (autotrophic, mixotrophic or
heterotrophic). For the zooplankton and the macroinvertebrates, nine
fuzzy-coded traits of the invertebrates: maximum body size, the duration
of the life cycle and the number of generations a year, respiration,
sclerotization, swimming, crawling, drift and the flight of the adults.

``` r

phyto_traits <- c("cell_biovolume_um3", "colonial", "filamentous", "mucilage",
                  "siliceous_skeleton", "flagellate", "aerotopes", "heterocytes", "trophic_mode")
invert_traits <- c("max_body_size", "life_cycle_duration", "voltinism", "respiration",
                   "sclerotization", "swimming_ability", "crawling_capacity", "drift_occurrence",
                   "adult_flying_strength")
community_traits <- list(phytoplankton = phyto_traits, zooplankton = invert_traits,
                         macroinvertebrate = invert_traits)
```

[`check_coverage()`](https://stable-uv.github.io/btrets/reference/check_coverage.md)
shows from which level of the taxonomy the values of each unit will
come:

``` r

check_coverage(taxa, traits = c(phyto_traits, invert_traits))
#> <btrets_coverage> 104 taxa, 936 combinations of taxon and trait; max_level = root
#>   phytoplankton      378 taxa x traits: species 18, genus 327, family 11, class 4, phylum 7, not estimable 11
#>   zooplankton        297 taxa x traits: genus 99, family 54, order 108, class 36
#>   macroinvertebrate  261 taxa x traits: genus 81, family 126, order 36, class 18
```

Most phytoplankton units take their traits from their own genus. The
traits of the invertebrates are coded by genus: the macroinvertebrates
identified to family, or whose genus has no data, take those of their
family, and the zooplankton those of their genus (most cladocerans),
their family, their order (twelve of the sixteen rotifers) or their
class (the copepods and the ostracods). Two units are left without some
values: the ciliates (*Ciliophora*) counted in the phytoplankton, whose
phylum is not in the data of its traits, get none, and the small coccal
algae, without a class, get no colonies or filaments.

``` r

tr <- get_traits(taxa, traits = c(phyto_traits, invert_traits))
#> Warning in get_traits(taxa, traits = c(phyto_traits, invert_traits)): 11 of 936
#> combinations of taxon and trait could not be estimated (no data up to the root, relatives
#> too distant for the model, or a classification that cannot be matched); see `status` and
#> `reason`.
d <- as.data.frame(tr)
ne <- d[d$status == "not_estimable", ]
tapply(ne$trait, ne$taxon_id, paste, collapse = ", ")
#>                                                                                                                  ciliophora 
#> "cell_biovolume_um3, trophic_mode, flagellate, colonial, filamentous, aerotopes, mucilage, heterocytes, siliceous_skeleton" 
#>                                                                                                                 coccal_5_um 
#>                                                                                                     "colonial, filamentous"
```

The further the relatives, the larger the SDs. *Daphnia* has data of its
own genus, taken as known (`sd = 0`). The rotifer *Synchaeta* takes the
profile of its order, Ploima: all tiny, like the three rotifer genera of
the data. Its SDs are those of the estimate of the order, from three
genera: the variation between the families of an order and between the
genera of a family, which the model estimates from all the invertebrates
of the data, mostly insects, crustaceans and molluscs, scales with *p*(1
− *p*) of the order for each size class, and is 0 for an order all tiny:

``` r

d[d$taxon_id %in% c("daphnia_sp", "synchaeta") & d$trait == "max_body_size",
  c("taxon_id", "modality", "value", "sd", "match_level", "match_name")]
#>        taxon_id modality value     sd match_level match_name
#> 844  daphnia_sp     tiny     1 0.0000       genus    Daphnia
#> 845  daphnia_sp    small     0 0.0000       genus    Daphnia
#> 846  daphnia_sp   medium     0 0.0000       genus    Daphnia
#> 847  daphnia_sp    large     0 0.0000       genus    Daphnia
#> 1780  synchaeta     tiny     1 0.0668       order     Ploima
#> 1781  synchaeta    small     0 0.2225       order     Ploima
#> 1782  synchaeta   medium     0 0.2723       order     Ploima
#> 1783  synchaeta    large     0 0.1776       order     Ploima
```

## Functional diversity

Three indices for each sample, which weight the units by their relative
abundances: the community-weighted mean (CWM) of body size, that is, of
the log10 of the cell biovolume for the phytoplankton and of the size
class (1, tiny, to 4, large, weighted by the affinities) for the
invertebrates; Rao’s quadratic entropy (Rao’s Q), the mean dissimilarity
of two individuals drawn at random (Botta-Dukát 2005); and the
functional dispersion (FDis), the mean distance of the units to the
weighted centroid of the community in the space of the traits (Laliberté
& Legendre 2010).

The dissimilarity of two units is that of Gower (1971), which takes
traits of every type (Pavoine et al. 2009): the mean, over the traits,
of a distance between 0 and 1. For a continuous trait, the difference of
the values on the scale of its model (the log10, for the cell biovolume)
divided by their range in the community; for a binary trait, the
difference of the probabilities; for a categorical or fuzzy-coded trait,
half the sum of the absolute differences between the two profiles. A
trait without a value in either unit is left out of the mean for that
pair. The positions of the units, for FDis, are the principal
coordinates of the square roots of the dissimilarities (Laliberté &
Legendre 2010).
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
gives the traits with one row per unit:

``` r

lt <- list_traits()
continuous <- lt$trait[lt$trait_type == "continuous"]
geometric <- lt$trait[lt$mean %in% "geometric"]

# One matrix per trait: the units as rows, the trait or its modalities as columns
trait_blocks <- function(wide, traits, ids) {
  w <- wide[match(ids, wide$taxon_id), ]
  lapply(stats::setNames(traits, traits), function(t) {
    x <- as.matrix(w[grep(paste0("^", t, "(\\.|$)"), names(w))])
    rownames(x) <- ids
    if (t %in% geometric) log10(x) else x
  })
}

# Gower dissimilarity: the mean over the traits of a distance between 0 and 1
gower <- function(blocks) {
  n <- nrow(blocks[[1]])
  total <- matrix(0, n, n)
  count <- matrix(0, n, n)
  for (t in names(blocks)) {
    x <- blocks[[t]]
    if (t %in% continuous) {
      dt <- abs(outer(x[, 1], x[, 1], "-")) / diff(range(x, na.rm = TRUE))
    } else if (ncol(x) == 1) {
      dt <- abs(outer(x[, 1], x[, 1], "-"))
    } else {
      dt <- as.matrix(stats::dist(x, method = "manhattan")) / 2
    }
    ok <- !is.na(dt)
    total[ok] <- total[ok] + dt[ok]
    count <- count + ok
  }
  structure(total / count, dimnames = list(rownames(blocks[[1]]), rownames(blocks[[1]])))
}

# Principal coordinates of the square roots of the dissimilarities
pcoa <- function(D) {
  J <- diag(nrow(D)) - 1 / nrow(D)
  e <- eigen(-0.5 * J %*% D %*% J, symmetric = TRUE)
  keep <- e$values > 1e-10 * e$values[1]
  e$vectors[, keep, drop = FALSE] %*% diag(sqrt(e$values[keep]), sum(keep))
}

# CWM of size, Rao's Q and FDis of a sample (w, the abundances of the units)
fd_indices <- function(w, D, coords, size) {
  k <- w > 0
  p <- w[k] / sum(w[k])
  centroid <- colSums(coords[k, , drop = FALSE] * p)
  c(cwm_size = sum(p * size[k]), rao = sum(outer(p, p) * D[k, k]),
    fdis = sum(p * sqrt(rowSums(sweep(coords[k, , drop = FALSE], 2, centroid)^2))))
}
```

Each table of counts is the matrix of abundances of its community, with
the samples as rows. The tables have no identifier of the mesocosm:
within a day, a treatment and a concentration, the three rows are the
three replicates, always in the same order, and the design gives the
mesocosm. Units without any trait (the ciliates of the phytoplankton)
are left out:

``` r

counts <- list(phytoplankton = phyto, zooplankton = zoo, macroinvertebrate = macro)
samples <- function(x) {
  replicate <- stats::ave(seq_len(nrow(x)), x$Day, x$Treatment, x$Concentration, FUN = seq_along)
  k <- match(paste(x$Treatment, x$Concentration, replicate),
             paste(design$treatment, design$concentration_ug_L, design$replicate))
  data.frame(tank = design$tank[k], habitat = design$habitat[k],
             concentration = x$Concentration, day = x$Day)
}
abundances <- function(g) {
  u <- units[units$broad_group == g, ]
  a <- as.matrix(counts[[g]][u$raw_name])
  colnames(a) <- u$taxon_id
  a
}
functional_diversity <- function(wide) {
  do.call(rbind, lapply(names(community_traits), function(g) {
    a <- abundances(g)
    b <- trait_blocks(wide, community_traits[[g]], colnames(a))
    has_traits <- Reduce(`|`, lapply(b, function(x) rowSums(!is.na(x)) > 0))
    b <- lapply(b, function(x) x[has_traits, , drop = FALSE])
    D <- gower(b)
    size <- if (g == "phytoplankton") b$cell_biovolume_um3[, 1] else drop(b$max_body_size %*% 1:4)
    fd <- t(apply(a[, has_traits], 1, fd_indices, D = D, coords = pcoa(D), size = size))
    cbind(community = g, samples(counts[[g]]), fd)
  }))
}
fd <- functional_diversity(pivot_traits(tr))
head(fd, 3)
#>       community  tank        habitat concentration day cwm_size    rao   fdis
#> 1 phytoplankton W-0-1 eutrophic_lake             0  -7     1.74 0.2124 0.3142
#> 2 phytoplankton W-0-2 eutrophic_lake             0  -7     2.21 0.0156 0.0371
#> 3 phytoplankton W-0-3 eutrophic_lake             0  -7     2.05 0.2438 0.3465
stats::aggregate(cbind(cwm_size, rao, fdis) ~ community + habitat, data = fd, FUN = mean)
#>           community        habitat cwm_size    rao   fdis
#> 1 macroinvertebrate eutrophic_lake     2.75 0.2352 0.2579
#> 2     phytoplankton eutrophic_lake     2.42 0.1175 0.1960
#> 3       zooplankton eutrophic_lake     1.01 0.0264 0.0798
#> 4 macroinvertebrate   water_spring     2.84 0.2731 0.2971
#> 5     phytoplankton   water_spring     2.26 0.1283 0.2017
#> 6       zooplankton   water_spring     1.01 0.0214 0.0652
```

Almost all the zooplankton units are tiny and share most of their
profiles, so their functional diversity is low; that of the
macroinvertebrates, with snails, insects and crustaceans, is the
highest.

## Effects of the habitat and of azoxystrobin

The habitat and the concentration were given to whole mesocosms, so the
mesocosm is the unit of replication. Each index is averaged over the
four samples of each mesocosm after the first application (days 7 to
56), and a linear model of the 24 means, with an intercept and a slope
of the log concentration, log10(C + 1), in each habitat, gives four
effects, with 95 % confidence intervals and p-values from Student’s t
with 20 degrees of freedom: the difference between the habitats in the
controls (`habitat (spring - lake)`), the slope in each habitat (the
change per tenfold increase of C + 1), and the difference between the
two slopes (`spring vs lake`), which tests whether the habitat changes
the effect of the fungicide.

``` r

tank_means <- function(fd) {
  m <- stats::aggregate(cbind(cwm_size, rao, fdis) ~ community + tank + habitat + concentration,
                        data = fd[fd$day > 0, ], FUN = mean)
  m$log_conc <- log10(m$concentration + 1)
  m
}
terms <- rbind(`habitat (spring - lake)` = c(0, 1, 0, 0), `azoxystrobin, lake` = c(0, 0, 1, 0),
               `azoxystrobin, spring` = c(0, 0, 0, 1), `spring vs lake` = c(0, 0, -1, 1))
colnames(terms) <- c("(Intercept)", "habitatwater_spring", "habitateutrophic_lake:log_conc",
                     "habitatwater_spring:log_conc")
contrasts <- function(y, m) {
  fit <- stats::lm(y ~ habitat + habitat:log_conc, data = m)
  L <- terms[, names(stats::coef(fit))]
  data.frame(term = rownames(terms), estimate = drop(L %*% stats::coef(fit)),
             variance = diag(L %*% stats::vcov(fit) %*% t(L)), df = fit$df.residual,
             row.names = NULL)
}
indices <- c("cwm_size", "rao", "fdis")
by_index <- function(f) {
  do.call(rbind, lapply(names(community_traits), function(g) {
    do.call(rbind, lapply(indices, function(i) cbind(community = g, index = i, f(g, i))))
  }))
}
with_ci <- function(x) {
  se <- sqrt(x$variance)
  q <- stats::qt(0.975, x$df)
  data.frame(x[c("community", "index", "term", "estimate")], lower = x$estimate - q * se,
             upper = x$estimate + q * se, p = 2 * stats::pt(-abs(x$estimate / se), x$df))
}
show <- function(x) {
  x[c("estimate", "lower", "upper")] <- lapply(x[c("estimate", "lower", "upper")], round, 4)
  x$p <- round(x$p, 3)
  print(x, row.names = FALSE)
}
tm <- tank_means(fd)
point <- with_ci(by_index(function(g, i) {
  m <- tm[tm$community == g, ]
  contrasts(m[[i]], m)
}))
show(point)
#>          community    index                    term estimate   lower   upper     p
#>      phytoplankton cwm_size habitat (spring - lake)  -0.1595 -0.3733  0.0543 0.135
#>      phytoplankton cwm_size      azoxystrobin, lake   0.0361 -0.0760  0.1481 0.510
#>      phytoplankton cwm_size    azoxystrobin, spring   0.0052 -0.1069  0.1173 0.924
#>      phytoplankton cwm_size          spring vs lake  -0.0309 -0.1893  0.1276 0.689
#>      phytoplankton      rao habitat (spring - lake)  -0.0084 -0.0482  0.0315 0.667
#>      phytoplankton      rao      azoxystrobin, lake  -0.0157 -0.0366  0.0052 0.134
#>      phytoplankton      rao    azoxystrobin, spring  -0.0002 -0.0211  0.0207 0.981
#>      phytoplankton      rao          spring vs lake   0.0154 -0.0141  0.0450 0.289
#>      phytoplankton     fdis habitat (spring - lake)  -0.0253 -0.0817  0.0310 0.360
#>      phytoplankton     fdis      azoxystrobin, lake  -0.0243 -0.0538  0.0053 0.102
#>      phytoplankton     fdis    azoxystrobin, spring  -0.0012 -0.0307  0.0284 0.936
#>      phytoplankton     fdis          spring vs lake   0.0231 -0.0187  0.0649 0.262
#>        zooplankton cwm_size habitat (spring - lake)   0.0018 -0.0036  0.0071 0.493
#>        zooplankton cwm_size      azoxystrobin, lake  -0.0023 -0.0051  0.0005 0.108
#>        zooplankton cwm_size    azoxystrobin, spring  -0.0027 -0.0055  0.0000 0.054
#>        zooplankton cwm_size          spring vs lake  -0.0005 -0.0044  0.0035 0.798
#>        zooplankton      rao habitat (spring - lake)  -0.0037 -0.0122  0.0048 0.371
#>        zooplankton      rao      azoxystrobin, lake  -0.0017 -0.0061  0.0028 0.441
#>        zooplankton      rao    azoxystrobin, spring  -0.0040 -0.0084  0.0005 0.076
#>        zooplankton      rao          spring vs lake  -0.0023 -0.0086  0.0040 0.453
#>        zooplankton     fdis habitat (spring - lake)  -0.0124 -0.0341  0.0092 0.246
#>        zooplankton     fdis      azoxystrobin, lake  -0.0004 -0.0118  0.0109 0.939
#>        zooplankton     fdis    azoxystrobin, spring  -0.0051 -0.0164  0.0063 0.363
#>        zooplankton     fdis          spring vs lake  -0.0046 -0.0207  0.0114 0.553
#>  macroinvertebrate cwm_size habitat (spring - lake)   0.1863  0.0745  0.2980 0.002
#>  macroinvertebrate cwm_size      azoxystrobin, lake   0.0546 -0.0040  0.1131 0.066
#>  macroinvertebrate cwm_size    azoxystrobin, spring  -0.0420 -0.1006  0.0165 0.150
#>  macroinvertebrate cwm_size          spring vs lake  -0.0966 -0.1794 -0.0138 0.024
#>  macroinvertebrate      rao habitat (spring - lake)   0.0086 -0.0643  0.0815 0.809
#>  macroinvertebrate      rao      azoxystrobin, lake  -0.0290 -0.0672  0.0092 0.129
#>  macroinvertebrate      rao    azoxystrobin, spring  -0.0012 -0.0394  0.0370 0.947
#>  macroinvertebrate      rao          spring vs lake   0.0277 -0.0263  0.0818 0.297
#>  macroinvertebrate     fdis habitat (spring - lake)   0.0065 -0.0663  0.0793 0.854
#>  macroinvertebrate     fdis      azoxystrobin, lake  -0.0302 -0.0683  0.0080 0.115
#>  macroinvertebrate     fdis    azoxystrobin, spring   0.0009 -0.0372  0.0391 0.960
#>  macroinvertebrate     fdis          spring vs lake   0.0311 -0.0229  0.0851 0.243
```

``` r

cols <- c(eutrophic_lake = "#0072B2", water_spring = "#D55E00")
pchs <- c(eutrophic_lake = 16, water_spring = 17)
size_label <- list(phytoplankton = expression(Cell ~ biovolume ~ (log[10] ~ mu * m^3)),
                   zooplankton = "Size class (1-4)", macroinvertebrate = "Size class (1-4)")
at <- log10(c(0, 2, 20, 200) + 1)
titles <- c(phytoplankton = "Phytoplankton", zooplankton = "Zooplankton",
            macroinvertebrate = "Macroinvertebrates")
op <- par(mfrow = c(2, 3), mar = c(2.2, 4, 1.6, 0.5), oma = c(1.8, 0, 1.6, 0),
          mgp = c(2.6, 0.6, 0), tcl = -0.3, las = 1)
par(cex = 0.75, cex.axis = 0.9, cex.main = 1, font.main = 1)
for (i in c("cwm_size", "rao")) {
  for (g in names(community_traits)) {
    m <- tm[tm$community == g, ]
    x <- m$log_conc + ifelse(m$habitat == "water_spring", 0.05, -0.05)
    plot(x, m[[i]], col = cols[m$habitat], pch = pchs[m$habitat], xaxt = "n", xlab = "",
         xlim = c(-0.15, 2.45), ylab = if (i == "rao") "Rao's Q" else size_label[[g]])
    if (i == "cwm_size") title(main = titles[[g]], adj = 0)
    axis(1, at = at, labels = if (i == "rao") c(0, 2, 20, 200) else FALSE)
    for (h in names(cols)) {
      mh <- m[m$habitat == h, ]
      f <- stats::coef(stats::lm(mh[[i]] ~ mh$log_conc))
      segments(0, f[1], max(at), f[1] + f[2] * max(at), col = cols[h], lwd = 1.5)
    }
  }
}
mtext("Azoxystrobin (µg/L)", side = 1, outer = TRUE, line = 0.5, cex = 0.75)
par(xpd = NA)
legend(grconvertX(0.5, "ndc"), grconvertY(1, "ndc"), xjust = 0.5, yjust = 1, horiz = TRUE,
       legend = c("Eutrophic lake", "Water spring"), col = cols, pch = pchs, lwd = 1.5,
       bty = "n")
```

![Six panels: community-weighted mean body size (top row) and Rao's Q
(bottom row) of the phytoplankton, the zooplankton and the
macroinvertebrates of each mesocosm against the azoxystrobin
concentration, in the eutrophic lake and the water spring, with a fitted
line per habitat. The size of the macroinvertebrates rises with the
concentration in the lake and falls in the
spring.](azoxystrobin_files/figure-html/plot-effects-1.png)

Body size (top) and Rao’s Q (bottom) of each mesocosm (mean of days 7 to
56) against the concentration of azoxystrobin, with the slopes fitted in
each habitat (12 mesocosms per habitat). Only the macroinvertebrates
show clear effects, on their size: larger in the water spring, and
changed by the fungicide in opposite directions in the two habitats.

``` r

par(op)
```

## The uncertainty of the traits

The indices above take the traits of each unit as known, but they are
the means of its relatives with data, with SDs.
[`simulate()`](https://rdrr.io/r/stats/simulate.html) draws plausible
sets of traits for all the units at once: each value with its mean and
SD, on the scale of its model (normal for the log10 of the cell
biovolume, beta for the probabilities, Dirichlet for the profiles of
categories and affinities, which sum to 1 in every draw), and with the
errors that the models share between units: units estimated from the
same node take the same draw of it, and the nodes of a branch of the
taxonomy move together (see
[`?simulate.btrets_traits`](https://stable-uv.github.io/btrets/reference/simulate.btrets_traits.md)).
[`pivot_traits()`](https://stable-uv.github.io/btrets/reference/pivot_traits.md)
gives each draw with one row per unit. Computing the indices and fitting
the models again with each of 30 draws, and pooling the fits with
Rubin’s rules (the variance of the pooled estimate adds the mean
variance within fits and the variance between them; Rubin 1987), with
the degrees of freedom of Barnard & Rubin (1999) for small samples,
carries that uncertainty into the effects.

``` r

pool <- function(fits) {
  m <- length(fits)
  df_com <- fits[[1]]$df
  q <- sapply(fits, `[[`, "estimate")
  w <- rowMeans(sapply(fits, `[[`, "variance"))
  b <- apply(q, 1, stats::var)
  total <- w + (1 + 1 / m) * b
  lambda <- (1 + 1 / m) * b / total
  df_obs <- (df_com + 1) / (df_com + 3) * df_com * (1 - lambda)
  data.frame(term = fits[[1]]$term, estimate = rowMeans(q), variance = total,
             df = 1 / (lambda^2 / (m - 1) + 1 / df_obs))
}
n_draws <- 30
sim <- simulate(tr, nsim = n_draws, seed = 1)
wide <- pivot_traits(sim)
fd_draws <- lapply(split(wide, wide$draw), functional_diversity)
tm_draws <- lapply(fd_draws, tank_means)
pooled <- with_ci(by_index(function(g, i) {
  pool(lapply(tm_draws, function(m) {
    m <- m[m$community == g, ]
    contrasts(m[[i]], m)
  }))
}))
show(pooled)
#>          community    index                    term estimate   lower  upper     p
#>      phytoplankton cwm_size habitat (spring - lake)  -0.1438 -0.5783 0.2907 0.479
#>      phytoplankton cwm_size      azoxystrobin, lake   0.0263 -0.2377 0.2904 0.824
#>      phytoplankton cwm_size    azoxystrobin, spring   0.0106 -0.2586 0.2798 0.930
#>      phytoplankton cwm_size          spring vs lake  -0.0158 -0.3464 0.3149 0.917
#>      phytoplankton      rao habitat (spring - lake)  -0.0082 -0.0653 0.0489 0.756
#>      phytoplankton      rao      azoxystrobin, lake  -0.0155 -0.0386 0.0077 0.177
#>      phytoplankton      rao    azoxystrobin, spring  -0.0001 -0.0228 0.0226 0.991
#>      phytoplankton      rao          spring vs lake   0.0153 -0.0172 0.0478 0.333
#>      phytoplankton     fdis habitat (spring - lake)  -0.0248 -0.0943 0.0446 0.453
#>      phytoplankton     fdis      azoxystrobin, lake  -0.0241 -0.0550 0.0069 0.119
#>      phytoplankton     fdis    azoxystrobin, spring  -0.0012 -0.0315 0.0291 0.935
#>      phytoplankton     fdis          spring vs lake   0.0229 -0.0205 0.0662 0.282
#>        zooplankton cwm_size habitat (spring - lake)   0.0020 -0.0040 0.0079 0.490
#>        zooplankton cwm_size      azoxystrobin, lake  -0.0022 -0.0056 0.0012 0.182
#>        zooplankton cwm_size    azoxystrobin, spring  -0.0029 -0.0059 0.0000 0.053
#>        zooplankton cwm_size          spring vs lake  -0.0007 -0.0052 0.0037 0.731
#>        zooplankton      rao habitat (spring - lake)  -0.0049 -0.0160 0.0063 0.365
#>        zooplankton      rao      azoxystrobin, lake  -0.0023 -0.0076 0.0030 0.376
#>        zooplankton      rao    azoxystrobin, spring  -0.0046 -0.0098 0.0007 0.084
#>        zooplankton      rao          spring vs lake  -0.0022 -0.0097 0.0052 0.535
#>        zooplankton     fdis habitat (spring - lake)  -0.0145 -0.0422 0.0133 0.283
#>        zooplankton     fdis      azoxystrobin, lake  -0.0034 -0.0170 0.0103 0.609
#>        zooplankton     fdis    azoxystrobin, spring  -0.0084 -0.0241 0.0074 0.270
#>        zooplankton     fdis          spring vs lake  -0.0050 -0.0238 0.0138 0.581
#>  macroinvertebrate cwm_size habitat (spring - lake)   0.1801  0.0352 0.3251 0.019
#>  macroinvertebrate cwm_size      azoxystrobin, lake   0.0550 -0.0075 0.1176 0.081
#>  macroinvertebrate cwm_size    azoxystrobin, spring  -0.0401 -0.1139 0.0337 0.261
#>  macroinvertebrate cwm_size          spring vs lake  -0.0951 -0.1974 0.0071 0.066
#>  macroinvertebrate      rao habitat (spring - lake)   0.0100 -0.0661 0.0861 0.785
#>  macroinvertebrate      rao      azoxystrobin, lake  -0.0292 -0.0681 0.0097 0.133
#>  macroinvertebrate      rao    azoxystrobin, spring  -0.0011 -0.0404 0.0382 0.953
#>  macroinvertebrate      rao          spring vs lake   0.0281 -0.0274 0.0835 0.302
#>  macroinvertebrate     fdis habitat (spring - lake)   0.0072 -0.0673 0.0817 0.840
#>  macroinvertebrate     fdis      azoxystrobin, lake  -0.0303 -0.0690 0.0083 0.116
#>  macroinvertebrate     fdis    azoxystrobin, spring   0.0010 -0.0378 0.0397 0.959
#>  macroinvertebrate     fdis          spring vs lake   0.0313 -0.0235 0.0861 0.246
```

The effects on the phytoplankton and the zooplankton barely change.
Those on the body size of the macroinvertebrates widen: the difference
between the slopes of the two habitats is no longer clear. The indices
themselves hardly move:

``` r

rbind(mean_traits = stats::aggregate(cbind(cwm_size, rao, fdis) ~ community, data = fd, FUN = mean),
      draws = stats::aggregate(cbind(cwm_size, rao, fdis) ~ community,
                               data = do.call(rbind, fd_draws), FUN = mean))
#>                       community cwm_size    rao   fdis
#> mean_traits.1 macroinvertebrate     2.80 0.2541 0.2775
#> mean_traits.2     phytoplankton     2.34 0.1229 0.1989
#> mean_traits.3       zooplankton     1.01 0.0239 0.0725
#> draws.1       macroinvertebrate     2.80 0.2550 0.2774
#> draws.2           phytoplankton     2.34 0.1269 0.2022
#> draws.3             zooplankton     1.01 0.0294 0.0764
```

The rotifers, which take the profiles of their order or class, stay as
they are: *Synchaeta* is tiny in every draw. The SD of the estimate of
Ploima is not 0, but a mean at the edge of the scale leaves a value
between 0 and 1 no room to move, and the variation of the levels below
it is 0:

``` r

i <- which(sim$rows$taxon_id == "synchaeta" & sim$rows$trait == "max_body_size")
syn <- sim$values[i, ]
rownames(syn) <- sim$rows$modality[i]
rowMeans(syn)
#>   tiny  small medium  large 
#>      1      0      0      0
```

## Discussion

What can be concluded about the effects of the habitat and of
azoxystrobin on the functional traits of the three communities?

**The fungicide.** Azoxystrobin did not change the functional diversity
of any community detectably. In the eutrophic lake, Rao’s Q and FDis of
the phytoplankton and of the macroinvertebrates tended to decrease with
the concentration (FDis of the macroinvertebrates, -0.03 \[-0.07, 0.01\]
per tenfold increase), but without clear evidence (p from 0.10 to 0.13).
What changed was the body size of the macroinvertebrates, in opposite
directions in each habitat: it tended to rise with the concentration in
the lake (0.05 \[-0.004, 0.11\] size classes per tenfold increase) and
to fall in the spring (-0.04 \[-0.10, 0.02\]), and the two slopes differ
clearly (-0.10 \[-0.18, -0.01\], p = 0.024). This agrees with the
populations that Amador et al. (2024) found affected: small insects in
the lake, such as the bug *Micronecta scholtzi* and the chironomids, and
in the spring the crustaceans *Echinogammarus* and *Dugastella
valentina*, larger, with more chironomids at the highest concentrations.
The fungicide shifted the mean size of the macroinvertebrates without
changing the dispersion of their traits detectably.

**The habitat.** The macroinvertebrates of the water spring were larger
than those of the lake (0.19 \[0.07, 0.30\] size classes in the
controls, p = 0.002), with more crustaceans and fewer small insects. The
habitat did not change the other indices detectably.

**How certain.** The traits are the means of relatives with data, not
measurements of these populations. With their uncertainty carried into
the models, the effects on the phytoplankton and on the zooplankton stay
as they were. Those on the body size of the macroinvertebrates widen:
the difference between the habitats holds (0.18 \[0.04, 0.33\], p =
0.019), but that between the slopes of the fungicide in the two habitats
is no longer clear (-0.10 \[-0.20, 0.01\], p = 0.066): many of the units
take the size classes of their family, uncertain where its genera differ
in size. The zooplankton keeps its low diversity in every draw: its
rotifers take the profiles of their order or class, all tiny in the
data, which leave their draws no room to vary. That is what the data of
the relatives say, not a measurement of these rotifers: before carrying
the uncertainty of the traits into an analysis, look at where the values
of each unit come from (`match_level`) and at their SDs; the zooplankton
of this experiment would need traits of its own genera to tell its
rotifers apart.

**Other assumptions.** The indices weight the units by their numbers,
not by their biomass; units with the same traits (larvae and adults of a
beetle, units estimated from the same node) count as the same; and the
effect of the concentration is taken as log-linear and constant from day
7 to day 56.

In short, the water spring had larger macroinvertebrates than the lake,
and azoxystrobin did not change the functional diversity of any
community detectably. With the traits taken as known, the fungicide
changed the body size of the macroinvertebrates in opposite directions
in the two habitats, through the loss of small insects in the lake and
of crustaceans in the spring; with the uncertainty of their traits, that
difference is no longer clear. The functional diversity of the
zooplankton cannot be judged from traits borrowed from orders and
classes.

## What to cite

The data: Amador et al. (2024). The sources of the traits used:

``` r

src <- cite_sources(tr)
src[, c("source_id", "n_values")]
#>               source_id n_values
#> 1  amador_invertebrates      558
#> 2 laplace_treyture_2021      284
#> 3     rimet_druart_2018      200
```

## References

- Amador P, Vega C, Navarro Pacheco NI, Moratalla-López J, Palacios J,
  Crettaz Minaglia MC, López I, Díaz M, Rico A (2024). Effects of the
  fungicide azoxystrobin in two habitats representative of Mediterranean
  coastal wetlands: a mesocosm experiment. *Aquatic Toxicology*
  267, 106828. <https://doi.org/10.1016/j.aquatox.2023.106828>
- Amador Crespo P, Rico A (2026). *bmassa*: Biomass of Aquatic Taxa from
  Abundances and Body Sizes. R package version 0.7.0.
  <https://github.com/STABLE-uv/bmassa>
- Barnard J, Rubin DB (1999). Small-sample degrees of freedom with
  multiple imputation. *Biometrika* 86(4), 948-955.
  <https://doi.org/10.1093/biomet/86.4.948>
- Botta-Dukát Z (2005). Rao’s quadratic entropy as a measure of
  functional diversity based on multiple traits. *Journal of Vegetation
  Science* 16(5), 533-540.
  <https://doi.org/10.1111/j.1654-1103.2005.tb02393.x>
- Gower JC (1971). A general coefficient of similarity and some of its
  properties. *Biometrics* 27(4), 857-871.
  <https://doi.org/10.2307/2528823>
- Laliberté E, Legendre P (2010). A distance-based framework for
  measuring functional diversity from multiple traits. *Ecology* 91(1),
  299-305. <https://doi.org/10.1890/08-2244.1>
- Pavoine S, Vallet J, Dufour A-B, Gachet S, Daniel H (2009). On the
  challenge of treating various types of variables: application for
  improving the measurement of functional diversity. *Oikos* 118(3),
  391-402. <https://doi.org/10.1111/j.1600-0706.2008.16668.x>
- Rubin DB (1987). *Multiple Imputation for Nonresponse in Surveys*.
  Wiley, New York.

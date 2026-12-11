# Validation of the values and their uncertainty

``` r

library(btrets)
```

How far can the values of *btrets* and their intervals be trusted? This
vignette gathers three checks: whether the values reproduce the sources;
whether the intervals of taxa predicted from their relatives cover the
values of those taxa, left out of the data one at a time; and whether
they cover measurements made elsewhere, in a lake whose data are not in
the reference.

## The values reproduce the sources

The values of
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
were compared with values computed by hand from the original files of
the sources, outside the package, for cases of every type of trait and
source (a species with records in two sources, a genus coded by its
fuzzy codes, a fish with several studies…): all agree. The fits of the
models agree with those of *lme4* (Bates et al. 2015), and the estimates
and variances of the nodes with Henderson’s equations and with a dense
calculation. The scripts and their reports are in `dev/validation/` of
the repository of the package.

## Taxa left out one at a time

For each trait, up to 100 taxa of the lowest level resolved by its data
(species, or genera for the traits coded by genus) with records of their
own were drawn at random (30 for the categorical and fuzzy-coded
traits); each in turn was left out of the data and predicted from its
relatives, as
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
does, with the variances of the levels of the full fit. If the SDs are
right, about 95 % of the means of the taxa left out (`y`) fall inside
the 95 % intervals of their predictions (`eta` ± 1.96 `tau`, on the
scale of the model), and z = (y - eta) / tau has a mean of 0 and an SD
of 1. The package ships the results (from
`dev/validation/coverage_model.R`), with, for the binary, categorical
and fuzzy-coded traits, the SD that the same variances at every
probability would give (`tau_constant`, as up to version 0.5.0):

``` r

loo <- read.csv(system.file("extdata", "validation", "leave_one_out.csv.gz", package = "btrets"))
loo <- loo[!loo$bad, ]
loo$z <- (loo$y - loo$eta) / loo$tau
inside <- function(x) mean(abs(x$y - x$eta) <= stats::qnorm(0.975) * x$tau)
calibration <- function(x, by) {
  do.call(rbind, lapply(split(x, x[by], drop = TRUE), function(s) {
    cbind(s[1, by, drop = FALSE], taxa = nrow(s), inside_95 = inside(s),
          mean_z = mean(s$z), sd_z = stats::sd(s$z))
  }))
}
table(loo$type[!duplicated(loo[c("trait", "taxon")])])
#> 
#>      binary categorical  continuous       fuzzy 
#>        3617        1079        4395        1009
```

`bad` marks the few taxa whose relatives cross a level without variance,
for which
[`get_traits()`](https://stable-uv.github.io/btrets/reference/get_traits.md)
gives no value.

### Continuous traits

``` r

cont <- loo[loo$type == "continuous", ]
calibration(cont, "broad_group")
#>                 broad_group taxa inside_95    mean_z  sd_z
#> amphibian         amphibian 1458     0.939  0.039103 0.983
#> fish                   fish 1638     0.956  0.000418 0.981
#> phytoplankton phytoplankton 1299     0.959 -0.023857 0.917
calibration(cont, "level")
#>         level taxa inside_95   mean_z  sd_z
#> class   class   22     0.955  0.35783 0.885
#> family family  591     0.963  0.02133 0.964
#> genus   genus 3687     0.949 -0.00287 0.965
#> order   order   89     0.955  0.17308 0.916
#> phylum phylum    6     1.000  0.23190 0.898
```

The intervals of the continuous traits hold: about 95 % of the taxa left
out fall inside them in every group and from every level of the
taxonomy, and the z are centred with an SD close to 1, slightly below it
(the intervals are a little wide; the peak at 0 comes from traits that
hardly vary within a genus, such as the number of flagella or the cells
of a colony). The SDs grow with the distance to the relatives (from the
genus, the family, the order…), and they grow as much as the errors do.

### Binary, categorical and fuzzy-coded traits

For these traits each taxon has a probability or an affinity for each
category or modality, between 0 and 1. Their predictions beat the mean
of all the other records (the Brier score summed over the categories,
and its skill, 1 - Brier of the model / Brier of the mean):

``` r

cat_rows <- loo[loo$type != "continuous", ]
cat_rows$model <- (cat_rows$y - pmin(pmax(cat_rows$eta, 0), 1))^2
cat_rows$mean <- (cat_rows$y - cat_rows$root)^2
brier <- stats::aggregate(cbind(model, mean) ~ type + trait + taxon, data = cat_rows, FUN = sum)
sapply(split(brier, brier$type), function(b) c(taxa = nrow(b), skill = 1 - mean(b$model) / mean(b$mean)))
#>         binary categorical    fuzzy
#> taxa  3617.000    1079.000 1009.000
#> skill    0.802       0.661    0.674
```

Some traits vary only between classes or phyla, such as the pigments or
the siliceous skeleton of the diatoms: below those levels the models
find no variation, and a taxon predicted from its genus or family gets
an SD of 0. Most of those predictions are exact, and they are left out
of what follows:

``` r

zero <- cat_rows$tau == 0 | cat_rows$tau_constant == 0
error <- abs(cat_rows$y - cat_rows$eta)[zero]
c(values = sum(zero), exact = mean(error < 1e-6), largest_error = max(error))
#>        values         exact largest_error 
#>      3527.000         0.889         0.131
cat_rows <- cat_rows[!zero, ]
```

The models of the others fit the probabilities on their own scale, with
one variance per level. In the predictions, the variances of the levels
below the node, and between records, scale with the variance function of
the node: *p*(1 − *p*) at its estimate, small near 0 and 1 and the
largest at 0.5, as in a binomial variable (version 0.6.0; see
[`?get_traits`](https://stable-uv.github.io/btrets/reference/get_traits.md)).
With the same variances at every probability (`tau_constant`), the
intervals were too wide near 0 and 1 (almost all the taxa fell inside
them, and the SD of z was below 1) and too narrow in between. Scaled,
the share of the taxa left out inside them is close to 95 % or above at
every probability, and z has an SD close to 1 in between; near 0 and 1
its tail is long, from the rare taxon unlike its relatives (a
probability of 0.01 that turns out to be 1):

``` r

cat_rows$predicted <- cut(cat_rows$eta, c(-Inf, 0.05, 0.2, 0.4, 0.6, 0.8, 0.95, Inf),
                          labels = c("< 0.05", "0.05-0.2", "0.2-0.4", "0.4-0.6", "0.6-0.8",
                                     "0.8-0.95", "> 0.95"))
calibration(cat_rows, "type")
#>                    type taxa inside_95 mean_z sd_z
#> binary           binary 2115     0.979 0.0595 2.10
#> categorical categorical 5732     0.979 0.0397 1.85
#> fuzzy             fuzzy 3837     0.958 0.0251 1.22
constant <- transform(cat_rows, tau = tau_constant, z = (y - eta) / tau_constant)
bins <- calibration(cat_rows, "predicted")
bins_constant <- calibration(constant, "predicted")
cbind(bins[c("predicted", "taxa", "inside_95", "sd_z")],
      inside_95_constant = bins_constant$inside_95, sd_z_constant = bins_constant$sd_z)
#>          predicted taxa inside_95  sd_z inside_95_constant sd_z_constant
#> < 0.05      < 0.05 7117     0.987 2.001              0.990         0.669
#> 0.05-0.2  0.05-0.2 1148     0.907 1.064              0.894         1.258
#> 0.2-0.4    0.2-0.4  863     0.963 0.950              0.844         1.620
#> 0.4-0.6    0.4-0.6  567     0.988 0.951              0.840         1.755
#> 0.6-0.8    0.6-0.8  417     0.974 0.970              0.825         1.604
#> 0.8-0.95  0.8-0.95  449     0.895 1.019              0.884         1.376
#> > 0.95      > 0.95 1123     0.969 1.535              0.974         1.060
```

``` r

op <- par(mfrow = c(1, 2), mar = c(4, 4, 1, 1), mgp = c(2.4, 0.6, 0), tcl = -0.3, las = 1)
par(cex = 0.8)
hist(pmax(pmin(cont$z, 5), -5), breaks = seq(-5, 5, 0.25), freq = FALSE, main = "",
     xlab = "z (continuous traits)", ylab = "Density", col = "grey85", border = "white")
curve(stats::dnorm(x), add = TRUE, lwd = 1.5, col = "#0072B2")
mid <- c(0.025, 0.125, 0.3, 0.5, 0.7, 0.875, 0.975)
plot(mid, bins$inside_95, xlim = c(0, 1), ylim = c(0.75, 1), pch = 19, col = "#0072B2",
     xlab = "Predicted probability or affinity", ylab = "Inside the 95% interval")
points(mid, bins_constant$inside_95, pch = 1, col = "#D55E00")
abline(h = 0.95, lty = 2)
legend("bottom", c("scaled", "same variances"), pch = c(19, 1), col = c("#0072B2", "#D55E00"),
       bty = "n", horiz = TRUE)
```

![Two panels. Left: histogram of the z scores of the continuous traits,
close to a standard normal curve. Right: share inside the 95 % intervals
by predicted probability: with the scaled variances, from about 90 to 99
% at every probability; with the same variances at every probability,
about 99 % near 0 and 1 and between 82 and 89 % in between; a dashed
line at 95 %.](validation_files/figure-html/plot-loo-1.png)

Left: z of the continuous traits of the 4395 taxa left out one at a
time, against the standard normal (the line). Right: share of the
categories and modalities of the taxa left out (11684 values) inside
their 95 % intervals, by predicted probability or affinity, with the
variances scaled by the variance function (filled) and the same at every
probability (open; the dashed line, 95 %).

``` r

par(op)
```

The variance of a level is also the same throughout the tree, scaled
only by the probability of each node. For the fuzzy-coded traits of the
invertebrates, fitted to genera of insects, crustaceans, molluscs, worms
and others, the SDs fit the insects, most of the data, but are too wide
for groups less variable than the insects (the small crustaceans, the
bivalves, the flatworms) and too narrow for the oligochaetes and leeches
(Clitellata):

``` r

inv <- cat_rows[cat_rows$type == "fuzzy" &
                  cat_rows$broad_group %in% c("zooplankton", "macroinvertebrate"), ]
inv$class <- sub("^~", "", inv$class)
cl <- calibration(inv, "class")
cl[cl$taxa >= 30, ]
#>                     class taxa inside_95   mean_z  sd_z
#> Bivalvia         Bivalvia   73     1.000 -0.00543 0.316
#> Branchiopoda Branchiopoda   99     1.000 -0.00817 0.212
#> Clitellata     Clitellata   67     0.955 -0.14271 2.410
#> Copepoda         Copepoda   78     1.000 -0.00423 0.228
#> Eurotatoria   Eurotatoria  117     0.974 -0.01939 0.885
#> Gastropoda     Gastropoda  152     0.980 -0.00168 0.785
#> Insecta           Insecta 1248     0.969 -0.01470 1.079
#> Malacostraca Malacostraca  103     1.000 -0.01078 0.463
#> Tricladida     Tricladida   35     0.943 -0.01210 0.607
```

Where a group much more uniform than the rest has few taxa in the data,
as the rotifers in the body size of the invertebrates (three genera, all
tiny), the variance function keeps the spread between its taxa small,
but the estimate of its node, from a few genera, keeps a wide SD;
[`vignette("azoxystrobin")`](https://stable-uv.github.io/btrets/articles/azoxystrobin.md)
shows how the draws of
[`simulate()`](https://rdrr.io/r/stats/simulate.html) treat it.

## An independent lake: Tuesday Lake

Tuesday Lake (Michigan, USA) is one of the few lakes whose whole pelagic
community was described with the mean body mass and the abundance of
every taxon, in 1984 and in 1986 (Cohen et al. 2003; Jonsson et
al. 2005). The package ships its nodes as distributed in the R package
*cheddar* (Hudson et al. 2013; BSD 2-Clause licence). In the
phytoplankton, `M_kg` is the mass of an algal unit, a cell or a colony,
from its volume with a density of 1 kg/L, so its volume is `M_kg` × 10¹⁵
µm³. None of these measurements is in the reference of *btrets*.

``` r

tl <- function(file) system.file("extdata", "tuesday_lake", file, package = "btrets")
nodes <- read.csv(tl("nodes.csv"))
phyto <- nodes[nodes$category == "producer", ]
phyto$volume_um3 <- phyto$M_kg * 1e15
nrow(phyto)
#> [1] 66
```

The names are cleaned (without “sp.” and numbers; two misspellings
corrected), the unclassified flagellates are left out, and
[`standardize_taxa()`](https://stable-uv.github.io/btrets/reference/standardize_taxa.md)
gives the classification of the Catalogue of Life, with the family of
*cheddar* as a hint (it needs internet: the vignette reads its result,
kept with the data):

``` r

units <- phyto[!duplicated(phyto$node), c("node", "family")]
units$taxon_id <- units$node
units$broad_group <- "phytoplankton"
nm <- sub("-spiny", "", units$node, fixed = TRUE)
nm <- sub(" sp\\. ?[0-9]*$", "", nm)
nm[grepl("^Unclassified", nm)] <- NA_character_
nm[nm == "Peridinium pulsillum"] <- "Peridinium pusillum"
nm[nm == "Ankyra judayi"] <- "Ankyra judai"
units$scientific_name <- nm
units <- units[!is.na(units$scientific_name), ]
```

``` r

taxa <- standardize_taxa(units[c("taxon_id", "broad_group", "scientific_name", "family")])
```

``` r

taxa <- read.csv(tl("taxa.csv"), colClasses = "character")
table(taxa$col_rank)
#> 
#>   genus species 
#>      24      24
```

The cell biovolume of *btrets* compares with the units of Tuesday Lake
only for unicellular algae, those that *btrets* gives a probability of
living in colonies or filaments below 0.1. A taxon found in both years
with the same mass counts once:

``` r

tr <- get_traits(taxa, traits = c("cell_biovolume_um3", "colonial", "filamentous"))
w <- pivot_traits(tr)
unicellular <- w$taxon_id[w$colonial < 0.1 & w$filamentous < 0.1]
d <- as.data.frame(tr)
d <- d[d$trait == "cell_biovolume_um3", ]
cells <- phyto[phyto$node %in% unicellular & !duplicated(phyto[c("node", "M_kg")]), ]
cells <- cbind(cells[c("year", "node", "volume_um3")],
               d[match(cells$node, d$taxon_id), c("value", "sd", "lower", "upper", "match_level")])
cells$z <- (log10(cells$volume_um3) - log10(cells$value)) / cells$sd
cells$inside <- cells$volume_um3 >= cells$lower & cells$volume_um3 <= cells$upper
c(units = length(unique(cells$node)), compared = nrow(cells), inside_95 = mean(cells$inside),
  mean_z = mean(cells$z), sd_z = stats::sd(cells$z))
#>     units  compared inside_95    mean_z      sd_z 
#>   24.0000   26.0000    0.8846   -0.0452    1.0823
table(cells$match_level)
#> 
#>   genus species 
#>      21       5
```

``` r

op <- par(mar = c(4, 4.4, 1, 1), mgp = c(2.6, 0.6, 0), tcl = -0.3, las = 1)
par(cex = 0.8)
lim <- range(cells$volume_um3, cells$lower, cells$upper)
plot(cells$value, cells$volume_um3, log = "xy", xlim = lim, ylim = lim, type = "n",
     xaxt = "n", yaxt = "n", xlab = expression(Predicted ~ cell ~ biovolume ~ (mu * m^3)),
     ylab = expression(Measured ~ cell ~ biovolume ~ (mu * m^3)))
ticks <- 10^(1:5)
axis(1, at = ticks, labels = parse(text = paste0("10^", 1:5)))
axis(2, at = ticks, labels = parse(text = paste0("10^", 1:5)))
abline(0, 1, lty = 2)
arrows(cells$value, cells$lower, cells$value, cells$upper, length = 0, col = "grey60")
points(cells$value, cells$volume_um3, pch = 19, col = ifelse(cells$inside, "#0072B2", "#D55E00"))
legend("topleft", c("inside its interval", "outside"), pch = 19, col = c("#0072B2", "#D55E00"),
       bty = "n")
```

![Measured cell biovolume of the unicellular algae of Tuesday Lake
against the mean predicted by btrets, on log scales, with vertical 95 %
prediction intervals; most points lie near the line of equality and
inside their intervals, and the two Oocystis lie above
theirs.](validation_files/figure-html/plot-tl-1.png)

Cell biovolume of the unicellular algae of Tuesday Lake (26 measurements
of 24 taxa): measured against the mean of btrets, with its 95 %
prediction interval (log scales; the dashed line, equality).

``` r

par(op)
```

The measured cells outside their intervals:

``` r

cells[!cells$inside, c("year", "node", "volume_um3", "value", "lower", "upper", "match_level")]
#>    year              node volume_um3 value lower upper match_level
#> 31 1984 Trachelomonas sp.        175  2440 175.2 33971       genus
#> 80 1986    Oocystis sp. 1       3860   271  19.8  3709       genus
#> 81 1986    Oocystis sp. 2       6320   271  19.8  3709       genus
```

*Trachelomonas* falls just below its interval; the cells of the two
*Oocystis* measured in 1986, larger than any interval allows, may be the
groups of cells that the mother wall of *Oocystis* holds, counted as a
unit.

The biovolume of an individual (the cell of unicellular algae, the
colony or the filament of the others) has one record per species in its
source, so a species with a record takes it as known, with `sd = 0`. The
algal units of Tuesday Lake of those species differ from them several
times over:

``` r

ind <- as.data.frame(get_traits(taxa, traits = "individual_biovolume_um3"))
known <- ind[ind$sd %in% 0, c("taxon_id", "value", "uncertainty")]
known <- merge(phyto[!duplicated(phyto[c("node", "M_kg")]), c("year", "node", "volume_um3")],
               known, by.x = "node", by.y = "taxon_id")
known$ratio <- known$volume_um3 / known$value
known
#>                       node year volume_um3 value uncertainty   ratio
#> 1            Ankyra judayi 1986        153   105        none  1.4571
#> 2     Asterionella formosa 1984       1120  2080        none  0.5385
#> 3   Chroococcus limneticus 1986       1310 16900        none  0.0775
#> 4   Microcystis aeruginosa 1984      16200  5240        none  3.0916
#> 5       Peridinium cinctum 1984      40600 45497        none  0.8924
#> 6     Schroederia setigera 1986        637   260        none  2.4500
#> 7 Sphaerocystis schroeteri 1986      10800  1050        none 10.2857
```

## What the checks show

**Continuous traits.** The intervals of the continuous traits are
calibrated: 95 % of the taxa left out fell inside their 95 % intervals,
from every level of the taxonomy, and 23 of the 26 cell biovolumes
measured in Tuesday Lake, a lake that is not in the data, with z as
spread as expected (SD 1.08), although a new lake adds the variation
between populations, between methods and between years.

**Binary, categorical and fuzzy-coded traits.** Their means predict the
taxa left out well. Scaled by the variance function of their nodes,
their intervals hold 90 % to 99 % of the taxa left out at every
probability, where the same variances at every probability held only 82
% to 84 % between 0.2 and 0.8 (96 % to 99 % now). The variances of the
levels are still the same throughout the tree, too wide for groups more
uniform than the bulk of the data.
[`simulate()`](https://rdrr.io/r/stats/simulate.html) draws them as beta
and Dirichlet variables, which stay between 0 and 1 and keep the
profiles summing to 1.

**What a zero SD means.** A taxon with records of its own, in a trait
whose data cannot estimate the variation between records of a taxon (one
record per species or per genus), takes its value as known (`sd = 0`,
`uncertainty = "none"`): the SD does not include the variation between
populations, which those data cannot show.

## References

- Bates D, Mächler M, Bolker B, Walker S (2015). Fitting linear
  mixed-effects models using *lme4*. *Journal of Statistical Software*
  67(1), 1-48. <https://doi.org/10.18637/jss.v067.i01>
- Cohen JE, Jonsson T, Carpenter SR (2003). Ecological community
  description using the food web, species abundance, and body size.
  *Proceedings of the National Academy of Sciences* 100(4), 1781-1786.
  <https://doi.org/10.1073/pnas.232715699>
- Hudson LN, Emerson R, Jenkins GB, Layer K, Ledger ME, Pichler DE,
  Thompson MSA, O’Gorman EJ, Woodward G, Reuman DC (2013). *cheddar*:
  analysis and visualisation of ecological communities in R. *Methods in
  Ecology and Evolution* 4(1), 99-104.
  <https://doi.org/10.1111/2041-210X.12005>
- Jonsson T, Cohen JE, Carpenter SR (2005). Food webs, body size, and
  species abundance in ecological community description. *Advances in
  Ecological Research* 36, 1-84.
  <https://doi.org/10.1016/S0065-2504(05)36001-6>

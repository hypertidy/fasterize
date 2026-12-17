
# fasterize

<!-- badges: start -->

[![R-CMD-check](https://github.com/hypertidy/fasterize/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/hypertidy/fasterize/actions/workflows/R-CMD-check.yaml)
[![CRAN
status](https://www.r-pkg.org/badges/version/fasterize)](https://CRAN.R-project.org/package=fasterize)
[![CRAN RStudio mirror
downloads](https://cranlogs.r-pkg.org/badges/fasterize)](https://www.r-pkg.org/pkg/fasterize)
[![Codecov test
coverage](https://codecov.io/gh/hypertidy/fasterize/graph/badge.svg)](https://app.codecov.io/gh/hypertidy/fasterize)
[![MIT Licensed - Copyright 2016 EcoHealth
Alliance](https://img.shields.io/badge/license-MIT-blue.svg)](https://badges.mit-license.org/)
<!-- badges: end -->

Fast polygon to raster conversion: burn polygons, or values attached to
them, into the cells of a grid.

fasterize started life as a much faster `raster::rasterize()` for
polygons. raster has since been succeeded by
[terra](https://CRAN.R-project.org/package=terra), and fasterize has
moved with it: it takes a terra SpatRaster as the grid and returns a
SpatRaster, and it can write the result straight to a file of any format
terra supports, so the output doesn’t have to fit in memory. Polygons
can be anything the [wk](https://CRAN.R-project.org/package=wk) package
handles (wkt, wkb, geos, sf, …) or a terra SpatVector.

## Installation

``` r
install.packages("fasterize")
```

The development version is on
[R-universe](https://hypertidy.r-universe.dev/fasterize):

``` r
install.packages("fasterize", repos = c("https://hypertidy.r-universe.dev", "https://cloud.r-project.org"))
```

fasterize uses Rcpp, so installing from source needs a compiler. It
depends on terra, which needs GDAL, GEOS and PROJ.

## Usage

`fasterize(x, raster, field, fun)` burns the polygons in `x` into the
grid of `raster`.

``` r
library(fasterize)
#> 
#> Attaching package: 'fasterize'
#> The following object is masked from 'package:graphics':
#> 
#>     plot
#> The following object is masked from 'package:base':
#> 
#>     plot
p123 <- c(
  paste0("POLYGON ((-180 -20, -140 55, 10 0, -140 -60, -180 -20),",
         "(-150 -20, -100 -10, -110 20, -150 -20))"),
  "POLYGON ((-10 0, 140 60, 160 0, 140 -55, -10 0))",
  "POLYGON ((-125 0, 0 60, 40 5, 15 -45, -125 0))"
)
pols <- data.frame(value = 1:3, geometry = wk::wkt(p123))
r <- terra::rast(terra::ext(-180, 160, -60, 60), res = 1)
fasterize(pols, r, field = "value", fun = "sum") |> plot()
```

<img src="man/figures/README-example-1-1.png" alt="Three overlapping polygons burned into a grid, cell values the sum of the polygon values covering each cell"  />

`fun` combines overlapping polygons: one of “sum”, “mean”, “first”,
“last”, “min”, “max”, “count” or “any”.

Without `field`, each cell gets the index of the polygon that covers it,
so cell values identify features. Without a template, the grid is the
extent of the polygons with 256 cells along the longer side, in their
crs.

``` r
nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
idx <- fasterize(nc)
idx
#> class       : SpatRaster
#> size        : 79, 256, 1  (nrow, ncol, nlyr)
#> resolution  : 0.03463623, 0.03427414  (x, y)
#> extent      : -84.32385, -75.45698, 33.88199, 36.58965  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat NAD27 (EPSG:4267)
#> source(s)   : memory
#> name        : layer
#> min value   :     1
#> max value   :   100
## which county is at this point?
i <- terra::extract(idx, cbind(-79, 35.8))$layer
nc$NAME[i]
#> [1] "Chatham"
```

`by` splits the output into one layer per value of a column, and a
factor or character `field` gives a categorical raster.

``` r
nc$region <- ifelse(sf::st_coordinates(sf::st_centroid(sf::st_geometry(nc)))[, 1] < -79, "west", "east")
fasterize(nc, field = "BIR74", by = "region")
#> class       : SpatRaster
#> size        : 79, 256, 2  (nrow, ncol, nlyr)
#> resolution  : 0.03463623, 0.03427414  (x, y)
#> extent      : -84.32385, -75.45698, 33.88199, 36.58965  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat NAD27 (EPSG:4267)
#> source(s)   : memory
#> names       :  west,  east
#> min values  :   284,   248
#> max values  : 21588, 20366
fasterize(nc, field = "region")
#> class       : SpatRaster
#> size        : 79, 256, 1  (nrow, ncol, nlyr)
#> resolution  : 0.03463623, 0.03427414  (x, y)
#> extent      : -84.32385, -75.45698, 33.88199, 36.58965  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat NAD27 (EPSG:4267)
#> source(s)   : memory
#> categories  : region
#> name        : layer
#> min value   :  east
#> max value   :  west
```

### Writing to file

With `filename`, the output is burned and written in blocks of rows, so
only one block is in memory at a time. `wopt` passes write options (data
type, GDAL creation options, …) to terra.

``` r
big <- terra::rast(terra::ext(nc), nrows = 10000, ncols = 22500, crs = terra::crs(nc))
tif <- tempfile(fileext = ".tif")
fasterize(nc, big, field = "BIR74", filename = tif,
          wopt = list(datatype = "INT2U", gdal = "COMPRESS=DEFLATE"))
#> class       : SpatRaster
#> size        : 10000, 22500, 1  (nrow, ncol, nlyr)
#> resolution  : 0.0003940833, 0.0002707657  (x, y)
#> extent      : -84.32385, -75.45698, 33.88199, 36.58965  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat NAD27 (EPSG:4267)
#> source      : file13d9b32e0fe8ed.tif
#> name        : layer
#> min value   :   248
#> max value   : 21588
```

Block size follows terra’s memory settings: on a machine with plenty of
memory terra uses few, large blocks, and
`terra::terraOptions(memmax = )` caps it. With the default
`filename = ""`, terra goes to a temporary file by itself when the
output won’t fit in memory.

## Performance

fasterize is a scanline fill (Wylie et al. 1967): for each row it finds
where polygon edges cross the row centre and fills the cells between
crossings. Cost is in proportion to the number of edges plus the number
of cells filled.

Compared with `terra::rasterize()`, on the North Carolina counties at
1000 x 2250 cells:

``` r
v <- terra::vect(nc)
r <- terra::rast(terra::ext(v), nrows = 1000, ncols = 2250, crs = terra::crs(v))
bench <- microbenchmark::microbenchmark(
  terra = terra::rasterize(v, r, field = "BIR74", fun = "sum"),
  fasterize = fasterize(v, r, field = "BIR74", fun = "sum"),
  times = 10, unit = "ms"
)
print(bench, digits = 3)
#> Unit: milliseconds
#>       expr  min    lq  mean median    uq max neval
#>      terra 75.4 116.1 157.2  173.5 180.6 227    10
#>  fasterize 26.7  28.7  41.4   37.3  51.4  68    10
```

In our tests fasterize was 2 to 5 times faster than
`terra::rasterize()`, with the gap growing with grid size. Both give the
same cells (see below).

Compared with fasterize 1.1.0 and raster, the burn itself is as fast as
before, or faster for many small polygons. In-memory output is somewhat
slower, because values are copied into terra’s own storage
([\#61](https://github.com/hypertidy/fasterize/issues/61)). For very
large outputs, writing to a file avoids holding them in memory at all.

## Which cells?

A cell is burned when its centre is inside a polygon. That’s the same
rule as `terra::rasterize()` and GDAL’s rasterizer (without “touches” /
“ALL_TOUCHED”), and results agree cell for cell, except where a cell
centre falls exactly on a polygon edge, where tie-breaking differs. That
only happens when vertices line up exactly with cell centres.

There’s no partial coverage: a cell is in or out. For the fraction of
each cell covered by a polygon, see the packages below.

## Where fasterize fits

- **[wk](https://CRAN.R-project.org/package=wk)** is how fasterize reads
  geometry: anything wk can handle works as input, and sf works because
  wk handles it.
- **[terra](https://CRAN.R-project.org/package=terra)**:
  `terra::rasterize()` does polygons, lines and points, with options
  like `touches`, `cover` and `update`. fasterize does polygons only,
  with the cell-centre rule, faster.
- **[GDAL](https://gdal.org/programs/gdal_rasterize.html)** rasterize
  (`gdal_rasterize`, or `gdalraster` and `vapour` in R) burns into
  existing datasets of any size, with “all touched” and add modes.
- **[exactextract](https://github.com/isciences/exactextract)** by
  Daniel Baston (in R,
  [exactextractr](https://CRAN.R-project.org/package=exactextractr))
  computes the exact fraction of each cell covered by a polygon, and
  summarizes raster values over polygons (zonal statistics).
- **[controlledburn](https://github.com/hypertidy/controlledburn)**, and
  its Rust core
  [controlledburn-rs](https://github.com/hypertidy/controlledburn-rs),
  burn without allocating any pixels: sparse tables of runs and boundary
  cells, with exact coverage fractions (from exactextract’s algorithm)
  or fasterize’s cell-centre rule. They suit very large grids, tiling,
  and reusing one burn for many purposes.
- **[rusterize](https://github.com/ttrotto/rusterize)** is a Rust port
  of fasterize for Python, from geopandas to xarray
  ([\#56](https://github.com/hypertidy/fasterize/issues/56)).

Exact coverage is now in GEOS itself: Daniel Baston added
`GEOSGridIntersectionFractions` in GEOS 3.14
([libgeos/geos#1295](https://github.com/libgeos/geos/pull/1295)). The
longer-term aim here is to combine the approximate (cell-centre) and
exact methods in one engine, as controlledburn does, and to fold both
into GDAL, so every package gets them with GDAL’s memory management and
formats for free. Until then fasterize stays a small, fast, dependable
tool for the common case.

## History

fasterize was written by Noam Ross at [EcoHealth
Alliance](https://www.ecohealthalliance.org/) under the USAID PREDICT
project, as a drop-in replacement for `raster::rasterize()` with
polygons, often hundreds of times faster. The original README rasterized
42,714 IUCN mammal ranges into a 1/6 degree world grid in under a
second.

Michael Sumner took over maintenance in December 2022, and the
repository moved from ‘ecohealthalliance/fasterize’ to
<https://github.com/hypertidy/fasterize> in March 2025.

Please note that this project is released with a [Contributor Code of
Conduct](CODE_OF_CONDUCT.md). By participating in this project you agree
to abide by its terms.

[![EcoHealth
Alliance](man/figures/eha-footer.png)](https://www.ecohealthalliance.org/)
[![USAID
PREDICT](man/figures/predictfooter.png)](https://ohi.vetmed.ucdavis.edu/programs-projects/predict-project)

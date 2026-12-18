# Using fasterize

fasterize burns polygons, or values attached to them, into the cells of
a grid.

It started life as a much faster
[`raster::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
for polygons. raster has since been succeeded by
[terra](https://CRAN.R-project.org/package=terra), and fasterize has
moved with it: it takes a terra SpatRaster as the grid and returns a
SpatRaster, and it can write the result straight to a file of any format
terra supports, so the output doesn’t have to fit in memory. Polygons
can be anything the [wk](https://CRAN.R-project.org/package=wk) package
handles (wkt, wkb, geos, sf, …) or a terra SpatVector.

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

![Three overlapping polygons burned into a grid, cell values the sum of
the polygon values covering each
cell](fasterize_files/figure-html/example-1.png)

`fun` combines overlapping polygons: one of “sum”, “mean”, “first”,
“last”, “min”, “max”, “count” or “any”.

Without `field`, each cell gets the index of the polygon that covers it,
so cell values identify features. Without a template, the grid is the
extent of the polygons with 256 cells along the longer side, in their
crs. Here with the cantons of Luxembourg, a SpatVector shipped with
terra:

``` r

lux <- terra::vect(system.file("ex/lux.shp", package = "terra"))
idx <- fasterize(lux)
idx
#> class       : SpatRaster
#> size        : 240, 256, 1  (nrow, ncol, nlyr)
#> resolution  : 0.003062937, 0.003057559  (x, y)
#> extent      : 5.74414, 6.528252, 49.44781, 50.18162  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (EPSG:4326)
#> source(s)   : memory
#> name        : layer
#> min value   :     1
#> max value   :    12
## which canton is at this point?
i <- terra::extract(idx, cbind(6.1, 49.6))$layer
lux$NAME_2[i]
#> [1] "Luxembourg"
```

`by` splits the output into one layer per value of a column, and a
factor or character `field` gives a categorical raster.

``` r

fasterize(lux, field = "POP", by = "NAME_1")
#> class       : SpatRaster
#> size        : 240, 256, 3  (nrow, ncol, nlyr)
#> resolution  : 0.003062937, 0.003057559  (x, y)
#> extent      : 5.74414, 6.528252, 49.44781, 50.18162  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (EPSG:4326)
#> source(s)   : memory
#> names       : Diekirch, Grevenmacher, Luxembourg
#> min values  :     5163,        18899,      32112
#> max values  :    32543,        29828,     182607
districts <- fasterize(lux, field = "NAME_1")
districts
#> class       : SpatRaster
#> size        : 240, 256, 1  (nrow, ncol, nlyr)
#> resolution  : 0.003062937, 0.003057559  (x, y)
#> extent      : 5.74414, 6.528252, 49.44781, 50.18162  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (EPSG:4326)
#> source(s)   : memory
#> categories  : NAME_1
#> name        :      layer
#> min value   :   Diekirch
#> max value   : Luxembourg
plot(districts)
```

![Luxembourg cantons burned as a categorical raster of their
districts](fasterize_files/figure-html/by-and-categories-1.png)

## Writing to file

With `filename`, the output is burned and written in blocks of rows, so
only one block is in memory at a time. `wopt` passes write options (data
type, GDAL creation options, …) to terra.

``` r

grid <- terra::rast(terra::ext(lux), nrows = 2000, ncols = 2000, crs = terra::crs(lux))
tif <- tempfile(fileext = ".tif")
fasterize(lux, grid, field = "POP", filename = tif,
          wopt = list(datatype = "INT4U", gdal = "COMPRESS=DEFLATE"))
#> class       : SpatRaster
#> size        : 2000, 2000, 1  (nrow, ncol, nlyr)
#> resolution  : 0.000392056, 0.0003669071  (x, y)
#> extent      : 5.74414, 6.528252, 49.44781, 50.18162  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (EPSG:4326)
#> source      : file24c45824eb2e.tif
#> name        :  layer
#> min value   :   5163
#> max value   : 182607
```

Block size follows terra’s memory settings: on a machine with plenty of
memory terra uses few, large blocks, and
`terra::terraOptions(memmax = )` caps it. With the default
`filename = ""`, terra goes to a temporary file by itself when the
output won’t fit in memory.

## Performance

fasterize is a scanline fill (Wylie et al. 1967): for each row it finds
where polygon edges cross the row centre and fills the cells between
crossings. In our tests it was 2 to 5 times faster than
[`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html),
with the gap growing with grid size; see the
[README](https://github.com/hypertidy/fasterize#performance) for a
benchmark. For very large outputs, write to a file so they never have to
be held in memory.

## Which cells?

A cell is burned when its centre is inside a polygon. That’s the same
rule as
[`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
and GDAL’s rasterizer (without “touches” / “ALL_TOUCHED”), and results
agree cell for cell, except where a cell centre falls exactly on a
polygon edge, where tie-breaking differs. That only happens when
vertices line up exactly with cell centres.

There’s no partial coverage: a cell is in or out. For the fraction of
each cell covered by a polygon, see the packages below.

## Where fasterize fits

- **[wk](https://CRAN.R-project.org/package=wk)** is how fasterize reads
  geometry: anything wk can handle works as input, and sf works because
  wk handles it.
- **[terra](https://CRAN.R-project.org/package=terra)**:
  [`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
  does polygons, lines and points, with options like `touches`, `cover`
  and `update`. fasterize does polygons only, with the cell-centre rule,
  faster.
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
  or fasterize’s cell-centre rule.
- **[rusterize](https://github.com/ttrotto/rusterize)** is a Rust port
  of fasterize for Python, from geopandas to xarray.

Exact coverage is now in GEOS itself: Daniel Baston added
`GEOSGridIntersectionFractions` in GEOS 3.14
([libgeos/geos#1295](https://github.com/libgeos/geos/pull/1295)). The
longer-term aim is to combine the approximate (cell-centre) and exact
methods in one engine, as controlledburn does, and to fold both into
GDAL.

## History

fasterize was written by Noam Ross at [EcoHealth
Alliance](https://www.ecohealthalliance.org/) under the USAID PREDICT
project, as a drop-in replacement for
[`raster::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
with polygons. Michael Sumner took over maintenance in December 2022,
and the repository moved from ‘ecohealthalliance/fasterize’ to
<https://github.com/hypertidy/fasterize> in March 2025.

[![EcoHealth
Alliance](eha-footer.png)](https://www.ecohealthalliance.org/) [![USAID
PREDICT](predictfooter.png)](https://ohi.vetmed.ucdavis.edu/programs-projects/predict-project)

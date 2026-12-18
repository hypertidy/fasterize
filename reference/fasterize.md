# Rasterize polygons

Burn polygons, or values associated with them, into the cells of a grid.

## Usage

``` r
fasterize(
  x,
  raster,
  field = NULL,
  fun = "last",
  background = NA_real_,
  by = NULL,
  filename = "",
  overwrite = FALSE,
  wopt = list(),
  sf
)
```

## Arguments

- x:

  polygons: a wk-handleable geometry vector, a data frame with a
  geometry column, or a terra SpatVector. Geometries that are not
  POLYGON or MULTIPOLYGON are dropped with a message.

- raster:

  A terra SpatRaster used as a template for the output grid (extent,
  dimension, and crs). Any values or layers in the template are ignored.
  Can be created with
  [`terra::rast()`](https://rspatial.github.io/terra/reference/rast.html).
  If missing, the grid is the extent of `x` with 256 cells along its
  longer side (and proportionally fewer along the shorter), in the crs
  of `x`.

- field:

  character (or numeric vector). The name of a column in `x`, providing
  a value for each of the polygons rasterized, or a numeric vector of
  values, one per geometry or a single value for all (e.g. `field = 1`
  for a mask). If NULL (default), each polygon burns its index in `x`
  (its row number, counting any dropped non-polygon geometries), so cell
  values identify polygons, e.g. `x[value, ]`. A factor or character
  field gives a categorical SpatRaster (see
  [`terra::levels()`](https://rspatial.github.io/terra/reference/factors.html)),
  with `fun` "first" or "last" ("min" and "max" are also allowed for an
  ordered factor, "count" and "any" give plain numeric output).

- fun:

  character. The name of a function by which to combine overlapping
  polygons. One of "sum", "mean", "first", "last", "min", "max",
  "count", or "any". "mean" is the mean of the non-NA `field` values of
  the polygons covering a cell. If you need to summarize by a different
  function, use `by=` to get a multi-layer output and then
  [`terra::app()`](https://rspatial.github.io/terra/reference/app.html)
  to summarize.

- background:

  numeric. Value to put in the cells that are not covered by any of the
  features of x. Default is NA.

- by:

  character. The name of a column in `x` by which to aggregate layers.
  If set, fasterize will return a multi-layer SpatRaster with as many
  layers as unique values of the `by` column, named by those values in
  order of first appearance.

- filename:

  character. Output file name, in any format terra can write (chosen
  from the file extension or `wopt$filetype`). With the default `""` the
  output is in memory, unless terra decides it is too large, in which
  case it goes to a temporary file. Requires a SpatRaster template.

  Output is burned and written in blocks of rows, sized by terra's
  memory settings, so only one block of values is held in memory at a
  time. On a machine with plenty of memory terra will use few, large
  blocks; use `terra::terraOptions(memmax = )` to cap memory use (see
  [`terra::terraOptions()`](https://rspatial.github.io/terra/reference/terraOptions.html)).

- overwrite:

  logical. Overwrite `filename` if it exists?

- wopt:

  list. Write options passed to
  [`terra::writeStart()`](https://rspatial.github.io/terra/reference/readwrite.html),
  such as `datatype`, `gdal` (creation options), `NAflag`, or
  `filetype`. See
  [`terra::writeRaster()`](https://rspatial.github.io/terra/reference/writeRaster.html).

- sf:

  old name for `x`, still accepted.

## Value

A SpatRaster of the same size, extent, resolution and crs as the
provided template. With `filename` the SpatRaster points to that file.

## Details

This is a high-performance alternative to
[`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
for polygons.

The algorithm is based on the method described in course materials
provided by [Wayne O.
Cochran](https://vancouver.labs.wsu.edu/wayne-cochran/). The algorithm
is originally attributed to Wylie et al. (1967)
[doi:10.1145/1465611.1465619](https://doi.org/10.1145/1465611.1465619) .

Polygons may be any geometry vector handled by the wk package (e.g.
[`wk::wkt()`](https://paleolimbot.github.io/wk/reference/wkt.html),
[`wk::wkb()`](https://paleolimbot.github.io/wk/reference/wkb.html), geos
geometry), a data frame with such a geometry column, or a terra
SpatVector.

A cell is burned when its centre is inside a polygon, as in
[`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
and GDAL rasterize (without "touches"/"ALL_TOUCHED"). Results agree with
those cell for cell, except for cells whose centre falls exactly on a
polygon edge, where tie-breaking differs. That only happens when
vertices align exactly with cell centres (e.g. integer coordinates on a
grid of whole-unit cells, offset by half a cell). For partial coverage
of boundary cells see the exactextractr or controlledburn packages.

Polygons are not transformed: `x` should be in the crs of `raster`, and
a warning is given if both have a crs and they differ.

Objects from the raster package (RasterLayer, RasterBrick) are still
accepted as the template, in which case a raster package object is
returned. This is deprecated: please use a terra SpatRaster.

## References

Wylie, C., Romney, G., Evans, D., & Erdahl, A. (1967). Half-tone
perspective drawings by computer. Proceedings of the November 14-16,
1967, Fall Joint Computer Conference. AFIPS '67 (Fall).
[doi:10.1145/1465611.1465619](https://doi.org/10.1145/1465611.1465619)

## Examples

``` r
library(fasterize)
p123 <- c(paste0("POLYGON ((-180 -20, -140 55, 10 0, -140 -60, -180 -20),", 
                 "(-150 -20, -100 -10, -110 20, -150 -20))"), 
            "POLYGON ((-10 0, 140 60, 160 0, 140 -55, -10 0))", 
            "POLYGON ((-125 0, 0 60, 40 5, 15 -45, -125 0))")
pols <- data.frame(value = seq_along(p123), geometry = wk::wkt(p123))
ex <- as.numeric(wk::wk_bbox(pols))[c(1, 3, 2, 4)]
r <- terra::rast(terra::ext(ex), res = 1)
r <- fasterize(pols, r, field = "value", fun = "sum")
plot(r)


## without a template the grid is the extent of x, 256 cells on the long side
fasterize(pols, field = "value")
#> class       : SpatRaster
#> size        : 91, 256, 1  (nrow, ncol, nlyr)
#> resolution  : 1.328125, 1.318681  (x, y)
#> extent      : -180, 160, -60, 60  (xmin, xmax, ymin, ymax)
#> coord. ref. : 
#> source(s)   : memory
#> name        : layer
#> min value   :     1
#> max value   :     3

## a terra SpatVector works too
v <- terra::vect(p123)
v$value <- seq_along(p123)
fasterize(v, r, field = "value", fun = "sum")
#> class       : SpatRaster
#> size        : 120, 340, 1  (nrow, ncol, nlyr)
#> resolution  : 1, 1  (x, y)
#> extent      : -180, 160, -60, 60  (xmin, xmax, ymin, ymax)
#> coord. ref. : lon/lat WGS 84 (CRS84) (OGC:CRS84)
#> source(s)   : memory
#> name        : layer
#> min value   :     1
#> max value   :     6
```

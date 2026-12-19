# Changelog

## fasterize 2.0.0

- fasterize now uses terra rather than raster: the template should be a
  terra SpatRaster and a SpatRaster is returned, with `by` giving a
  multi-layer SpatRaster. raster is no longer a dependency.

- [`fasterize()`](https://hypertidy.github.io/fasterize/reference/fasterize.md)
  gains `filename`, `overwrite` and `wopt` to write output directly to
  file in any format terra supports. Output is burned in blocks of rows
  sized by terra’s memory settings, so grids much larger than memory can
  be written; with the default `filename = ""` terra uses a temporary
  file when the output won’t fit in memory.

- [`fasterize()`](https://hypertidy.github.io/fasterize/reference/fasterize.md)
  no longer needs a template: if `raster` is missing the grid is the
  extent of `x` with 256 cells along the longer side, in the crs of `x`
  ([\#55](https://github.com/hypertidy/fasterize/issues/55)).

- A factor or character `field` now gives a categorical SpatRaster with
  levels ([\#24](https://github.com/hypertidy/fasterize/issues/24),
  [\#26](https://github.com/hypertidy/fasterize/issues/26)). Only
  `fun = "first"` or `"last"` (or `"min"`/`"max"` for an ordered factor)
  are allowed, and `"sum"` on a factor is now an error. With `filename`,
  the levels are on the returned object but are not saved in the file.

- [`fasterize()`](https://hypertidy.github.io/fasterize/reference/fasterize.md)
  gains `fun = "mean"`, the mean of the non-NA `field` values of
  polygons covering a cell
  ([\#18](https://github.com/hypertidy/fasterize/issues/18)).

- [`fasterize()`](https://hypertidy.github.io/fasterize/reference/fasterize.md)
  warns when `x` and the template both have a crs and they differ; `x`
  is never transformed
  ([\#48](https://github.com/hypertidy/fasterize/issues/48)).

- The documentation now describes the cell-centre rule and the only
  cases where results differ from
  [`terra::rasterize()`](https://rspatial.github.io/terra/reference/rasterize.html)
  or GDAL rasterize: cells whose centre falls exactly on a polygon edge
  ([\#6](https://github.com/hypertidy/fasterize/issues/6),
  [\#19](https://github.com/hypertidy/fasterize/issues/19)).

- raster package templates (RasterLayer, RasterBrick) still work and
  return raster objects as before, with a once-per-session deprecation
  message.

- BREAKING: with the default `field = NULL`,
  [`fasterize()`](https://hypertidy.github.io/fasterize/reference/fasterize.md)
  now burns each polygon’s index in `x` (row number) rather than 1, so
  cell values identify polygons
  ([\#51](https://github.com/hypertidy/fasterize/issues/51)). Use
  `field = 1` for the previous behaviour; a single `field` value is now
  recycled.

- [`fasterize()`](https://hypertidy.github.io/fasterize/reference/fasterize.md)’s
  first argument is now `x` (was `sf`), reflecting that any
  wk-handleable geometry is accepted; `sf =` still works.

- terra SpatVector objects are accepted as input, including their fields
  for `field` and `by`.

- terra is now in Depends, so it is attached with fasterize and its
  methods
  ([`plot()`](https://rspatial.github.io/terra/reference/plot.html),
  [`values()`](https://rspatial.github.io/terra/reference/values.html),
  [`writeRaster()`](https://rspatial.github.io/terra/reference/writeRaster.html),
  …) work on the output directly. fasterize no longer re-exports
  [`plot()`](https://rspatial.github.io/terra/reference/plot.html)
  (which masked
  [`graphics::plot()`](https://rdrr.io/r/graphics/plot.default.html));
  [`fasterize::raster()`](https://hypertidy.github.io/fasterize/reference/raster.md)
  still works if raster is installed but is deprecated, use
  [`terra::rast()`](https://rspatial.github.io/terra/reference/rast.html).
  R \>= 4.1.0 is required.

- Dropping non-polygon geometries now also drops their `field` and `by`
  values (previously this failed or misaligned values).

- Clearer errors for a `field` or `by` column that is missing or not
  usable.

- Polygon coordinates are now passed to the scanline as flat ring tables
  (from
  [`wk::wk_coords()`](https://paleolimbot.github.io/wk/reference/wk_vertices.html),
  or
  [`terra::geom()`](https://rspatial.github.io/terra/reference/geometry.html)
  for a SpatVector), which is faster for many small polygons. Burned
  values are handed to terra as a plain vector, which roughly halves the
  cost of building the output. Unclosed rings are now closed rather than
  missing an edge.

- Polygons that lie entirely outside the grid no longer touch undefined
  memory.

- Migrated home of repository to
  <https://github.com/hypertidy/fasterize> (issue
  [\#57](https://github.com/hypertidy/fasterize/issues/57)).

## fasterize 1.1.0

CRAN release: 2024-10-01

- Cleaned up old spelling detritus in tests, thanks to CRAN.

## fasterize 1.0.5

CRAN release: 2023-11-05

- Input geometries may now be of type “sfc_GEOMETRY” or other mixed
  types. Any non polygon geometry is dropped with a message.

- ‘field’ may now be a numeric, integer, or factor vector or (as before)
  a name of a column in the input data frame. This means we can
  `fasterize(vec, r, field = seq_along(vec))` or
  `fasterize(df, r, field = seq_len(dim(df)[1L]))` or with any values we
  like.

- Now supporting any geometry or dataframe input supported by wk (wkb,
  wkt, geos, as well as sf).

- Namespaced documentation fixes thanks to CRAN.

- Removed raster raster() method, not needed (raster handles sf now to
  obtain the 6 numbers and a string).

## fasterize 1.0.4

CRAN release: 2022-12-06

- New maintainer Michael Sumner.

- Fixes a number of -Wconversion warnings (uword/double from edge.h, and
  int/size_t from edgelist.cpp) listed in
  [\#46](https://github.com/hypertidy/fasterize/issues/46).

- Fixes CRAN warnings on incorrect use of bitwise logical operator
  [\#44](https://github.com/hypertidy/fasterize/issues/44).

- Fixes CRAN warnings on unused LazyData property.

- Fixes incorrect file metadata issue
  [\#41](https://github.com/hypertidy/fasterize/issues/41) by PR
  contributed by Antoine Stevens
  [\#42](https://github.com/hypertidy/fasterize/issues/42).

- Now using ‘main’ branch as default.

## fasterize 1.0.3

CRAN release: 2020-07-27

- Fixes link-time-optimization issues

## fasterize 1.0.2

CRAN release: 2020-03-25

- Modifies C code to comply with gcc-10 requirements

## fasterize 1.0.0

CRAN release: 2018-03-22

- First public release.

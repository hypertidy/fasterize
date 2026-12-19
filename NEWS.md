# fasterize 2.0.0

* fasterize now uses terra rather than raster: the template should be a terra SpatRaster and a SpatRaster is returned, with `by` giving a multi-layer SpatRaster. raster is no longer a dependency.

* `fasterize()` gains `filename`, `overwrite` and `wopt` to write output directly to file in any format terra supports. Output is burned in blocks of rows sized by terra's memory settings, so grids much larger than memory can be written; with the default `filename = ""` terra uses a temporary file when the output won't fit in memory.

* `fasterize()` no longer needs a template: if `raster` is missing the grid is the extent of `x` with 256 cells along the longer side, in the crs of `x` (#55).

* A factor or character `field` now gives a categorical SpatRaster with levels (#24, #26). Only `fun = "first"` or `"last"` (or `"min"`/`"max"` for an ordered factor) are allowed, and `"sum"` on a factor is now an error. With `filename`, the levels are on the returned object but are not saved in the file.

* `fasterize()` gains `fun = "mean"`, the mean of the non-NA `field` values of polygons covering a cell (#18).

* `fasterize()` warns when `x` and the template both have a crs and they differ; `x` is never transformed (#48).

* The documentation now describes the cell-centre rule and the only cases where results differ from `terra::rasterize()` or GDAL rasterize: cells whose centre falls exactly on a polygon edge (#6, #19).

* raster package templates (RasterLayer, RasterBrick) still work and return raster objects as before, with a once-per-session deprecation message.

* BREAKING: with the default `field = NULL`, `fasterize()` now burns each polygon's index in `x` (row number) rather than 1, so cell values identify polygons (#51). Use `field = 1` for the previous behaviour; a single `field` value is now recycled.

* `fasterize()`'s first argument is now `x` (was `sf`), reflecting that any wk-handleable geometry is accepted; `sf = ` still works.

* terra SpatVector objects are accepted as input, including their fields for `field` and `by`.

* terra is now in Depends, so it is attached with fasterize and its methods (`plot()`, `values()`, `writeRaster()`, ...) work on the output directly. fasterize no longer re-exports `plot()` (which masked `graphics::plot()`); `fasterize::raster()` still works if raster is installed but is deprecated, use `terra::rast()`. R >= 4.1.0 is required.

* Dropping non-polygon geometries now also drops their `field` and `by` values (previously this failed or misaligned values).

* Clearer errors for a `field` or `by` column that is missing or not usable.

* Polygon coordinates are now passed to the scanline as flat ring tables (from `wk::wk_coords()`, or `terra::geom()` for a SpatVector), which is faster for many small polygons. Burned values are handed to terra as a plain vector, which roughly halves the cost of building the output. Unclosed rings are now closed rather than missing an edge.

* Polygons that lie entirely outside the grid no longer touch undefined memory.

* Migrated home of repository to https://github.com/hypertidy/fasterize (issue #57). 

# fasterize 1.1.0

* Cleaned up old spelling detritus in tests, thanks to CRAN. 

# fasterize 1.0.5

* Input geometries may now be of type "sfc_GEOMETRY" or other mixed types. Any non polygon
 geometry is dropped with a message. 
 
* 'field' may now be a numeric, integer, or factor vector or (as before) a name of a column in 
  the input data frame. This means we can `fasterize(vec, r, field = seq_along(vec))` or
  `fasterize(df, r, field = seq_len(dim(df)[1L]))` or with any values we like. 

* Now supporting any geometry or dataframe input supported by wk (wkb, wkt, geos, as well as sf). 

* Namespaced documentation fixes thanks to CRAN. 

* Removed raster raster() method, not needed (raster handles sf now to obtain the 6 numbers and a string). 

# fasterize 1.0.4

* New maintainer Michael Sumner. 

* Fixes a number of -Wconversion warnings (uword/double from edge.h, and int/size_t from edgelist.cpp) listed in #46. 

* Fixes CRAN warnings on incorrect use of bitwise logical operator #44. 

* Fixes CRAN warnings on unused LazyData property. 

* Fixes incorrect file metadata issue #41 by PR contributed by Antoine Stevens #42. 

* Now using 'main' branch as default. 

# fasterize 1.0.3

* Fixes link-time-optimization issues

# fasterize 1.0.2

* Modifies C code to comply with gcc-10 requirements

# fasterize 1.0.0

* First public release.

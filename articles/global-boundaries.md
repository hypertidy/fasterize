# A global grid: country boundaries at 288 million cells

This example burns the world’s country boundaries into a 24000 x 12000
grid, 288 million cells at 0.015 degrees, and writes it to a compressed
GeoTIFF. A dense grid of doubles that size is 2.3 GB; fasterize never
holds it, it burns and writes a block of rows at a time.

## The polygons

The boundaries are the geoBoundaries CGAZ (Comprehensive Global
Administrative Zones) country polygons, which have detailed coastlines.
`sds::CGAZ()` gives a GDAL data source for them, and
[vapour](https://CRAN.R-project.org/package=vapour) reads the geometry
as WKB, which [wk](https://CRAN.R-project.org/package=wk) wraps without
any conversion. (sds is at <https://github.com/hypertidy/sds>.)

``` r

library(fasterize)
p <- vapour::vapour_read_geometry(sds::CGAZ())
x <- wk::wkb(p)
```

Anything wk can handle works the same way, as does a terra SpatVector:
`terra::vect(sds::CGAZ())`.

## The grid

The template is just the shape of the output: extent, dimension and crs.

``` r

template <- rast(ext(-180, 180, -90, 90), nrows = 12000, ncols = 24000, crs = "OGC:CRS84")
template
```

## Burn to file

Without `field` each cell gets the index of the country covering it (its
position in `x`), so the result is also a lookup into the polygons.
`wopt` sets the data type and GDAL creation options for the file.

``` r

tif <- tempfile(fileext = ".tif")
system.time(
  countries <- fasterize(x, template, filename = tif, wopt = list(
    datatype = "INT2U",
    gdal = c("COMPRESS=ZSTD", "TILED=YES", "BIGTIFF=IF_SAFER")
  ))
)
countries
```

This took about 10 seconds on a Linux workstation.

The SpatRaster points to the file, so the usual terra tools work without
reading it all into memory:

``` r

plot(countries)
## which country is at a point?
i <- extract(countries, cbind(147.3, -42.9))[[1]]
i
```

## Memory

fasterize asks terra for the block layout, and terra sizes blocks from
its memory settings. On a machine with a lot of memory that means few,
large blocks; to keep memory low, cap it before burning:

``` r

terraOptions(memmax = 1)  # GB
```

Only the polygons’ edges and one block of values are in memory at once,
however large the grid. The burn is the same with any block size, cell
for cell.

## Other values

Any column of values can be burned instead, combined over overlaps with
`fun`, or split into layers with `by`; see
[`?fasterize`](https://hypertidy.github.io/fasterize/reference/fasterize.md).
For example a mask of land, as bytes:

``` r

land <- fasterize(x, template, field = 1, filename = tempfile(fileext = ".tif"),
                  wopt = list(datatype = "INT1U", gdal = "COMPRESS=ZSTD"))
```

## Where the time goes, and going further

The burn itself is the smaller part of the job. For a similar 225
million cell grid (North Carolina counties), burning took about 2.5
seconds and the whole write about 5.5; the rest is moving values through
terra into GDAL, one block at a time, in order. Compression is not the
bottleneck: an uncompressed file was barely faster, and GDAL’s
`NUM_THREADS` creation option made no real difference. A single GeoTIFF
can only be written by one writer, so this is close to as fast as one
file gets.

Independent jobs (one file per field, per year, per region) can run in
parallel at the R level, for example with
[`mirai::mirai_map()`](https://mirai.r-lib.org/reference/mirai_map.html)
around `fasterize(..., filename = )` calls, each writing its own file.

For much larger grids, parallel writing needs a format whose chunks can
be written independently. The post [Writing controlledburn output in
parallel](https://www.hypertidy.org/posts/2026-09-03_controlled-burn/)
burns a grid of about 31 billion cells with controlledburn, writes
sparse Zarr chunks from 24 mirai workers in under 30 seconds, and
converts the store to a COG with a single GDAL translate afterwards.
That is beyond the scope of fasterize, which writes through terra’s
block writer.

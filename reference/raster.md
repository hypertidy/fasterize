# Create a raster package template (deprecated)

fasterize used to re-export
[`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html); this
keeps code that calls `fasterize::raster()` working. It needs the raster
package. Use
[`terra::rast()`](https://rspatial.github.io/terra/reference/rast.html)
to create a template instead.

## Usage

``` r
raster(...)
```

## Arguments

- ...:

  passed to
  [`raster::raster()`](https://rdrr.io/pkg/raster/man/raster.html).

## Value

A raster package RasterLayer.

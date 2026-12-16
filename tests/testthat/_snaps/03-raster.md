# raster templates still work, with a deprecation message

    Code
      f <- fasterize(pols, rr, field = "value", fun = "sum")
    Message
      Using a 'raster' package object as the template is deprecated, please use a terra SpatRaster (e.g. terra::rast(x)). This message is shown once per session.

# rotated raster templates not supported

    Code
      fasterize(pols, rr_err)
    Condition
      Error:
      ! No current support for rotated rasters.


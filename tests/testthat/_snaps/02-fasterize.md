# rotated rasters not supported

    Code
      fasterize(pols, r1)
    Condition
      Error:
      ! No current support for rotated rasters.

# a degenerate extent needs a template

    Code
      fasterize(flat)
    Condition
      Error:
      ! can't derive a grid from the extent of 'x', please provide 'raster'

# mean is sum over count, ignoring NA field values

    Code
      fasterize(pols, r1, field = "by_3", fun = "mean")
    Condition
      Error:
      ! fun = 'mean' is not meaningful for a factor or character field, use 'first' or 'last'

# a crs mismatch between x and the template is a warning

    Code
      out <- fasterize(x, r_merc)
    Condition
      Warning:
      'x' and 'raster' have different crs, 'x' is not transformed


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


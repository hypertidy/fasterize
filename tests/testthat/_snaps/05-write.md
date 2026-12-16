# bad arguments are rejected before anything is written

    Code
      fasterize(pols, r1, fun = "yo", filename = f)
    Condition
      Error:
      ! 'fun' has an invalid value: yo. See ?fasterize for allowed values

---

    Code
      fasterize(pols, r1, filename = f, wopt = "INT1U")
    Condition
      Error:
      ! 'wopt' must be a list

# filename needs a SpatRaster template

    Code
      fasterize(pols, rr, filename = withr_tempfile(".tif"))
    Condition
      Error:
      ! 'filename' requires a terra SpatRaster template


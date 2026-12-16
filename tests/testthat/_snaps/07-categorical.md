# funs must make sense for categories

    Code
      fasterize(pols, r1, field = "by_3", fun = "sum")
    Condition
      Error:
      ! fun = 'sum' is not meaningful for a factor or character field, use 'first' or 'last'

---

    Code
      fasterize(pols, r1, field = "by_3", fun = "max")
    Condition
      Error:
      ! fun = 'max' is not meaningful for a factor or character field, use 'first' or 'last' (or an ordered factor)

# categories are set on file output, with a message

    Code
      out <- fasterize(pols, r1, field = "by_3", filename = f)
    Message
      category labels are set on the returned SpatRaster but are not saved in 'filename' (terra's block writer does not store them)


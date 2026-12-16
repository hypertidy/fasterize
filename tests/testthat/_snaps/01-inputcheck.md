# fasterize needs polygons

    Code
      fasterize(lines, r1)
    Condition
      Error:
      ! no polygon geometries to fasterize

---

    Code
      fasterize(data.frame(value = 1, g = lines), r1)
    Condition
      Error:
      ! no polygon geometries to fasterize

# non-polygons are dropped along with their field and by values

    Code
      out <- fasterize(x, r1, field = "value", by = "by")
    Message
      removing 1 geometries that are not polygon or multipolygon equivalent

# field and by must be usable

    Code
      fasterize(pols, r1, field = "hello")
    Condition
      Error:
      ! field 'hello' not found in 'x'

---

    Code
      fasterize(pols, r1, field = 1:2)
    Condition
      Error:
      ! 'field' must be a column name, a single value, or a vector with one value per geometry

---

    Code
      fasterize(pols, r1, field = as.complex(1:3))
    Condition
      Error:
      ! 'field' values must be numeric, factor, or character

---

    Code
      fasterize(pols, r1, by = "hello")
    Condition
      Error:
      ! 'by' must be the name of a column in 'x'

# template must be a SpatRaster

    Code
      fasterize(pols, matrix(1))
    Condition
      Error:
      ! 'raster' must be a terra SpatRaster

# disallowed aggregation function is rejected

    Code
      fasterize(pols, r1, field = "value", fun = "yo")
    Condition
      Error:
      ! 'fun' has an invalid value: yo. See ?fasterize for allowed values

# default field is the polygon index in x, counting dropped geometries

    Code
      out <- fasterize(x, r1, fun = "first")
    Message
      removing 1 geometries that are not polygon or multipolygon equivalent


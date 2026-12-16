test_that("fasterize accepts wk-handled geometry and data frames", {
  g <- pols$geometry
  i <- seq_along(g)
  ref <- terra::values(fasterize(g, r1))
  for (x in list(
    wk::as_wkb(g),
    geos::as_geos_geometry(g),
    sf::st_as_sfc(g),
    data.frame(a = i, g = wk::as_wkb(g)),
    data.frame(a = i, geos::as_geos_geometry(g)),
    sf::st_sf(a = i, geometry = sf::st_as_sfc(g))
  )) {
    out <- fasterize(x, r1)
    expect_s4_class(out, "SpatRaster")
    expect_equal(terra::values(out), ref)
  }
})

test_that("fasterize accepts a SpatVector with fields", {
  v <- terra::vect(as.character(pols$geometry))
  v$value <- pols$value
  v$by_1 <- pols$by_1
  expect_equal(
    terra::values(fasterize(v, r1, field = "value", fun = "sum", by = "by_1")),
    terra::values(fasterize(pols, r1, field = "value", fun = "sum", by = "by_1"))
  )
})

test_that("fasterize needs polygons", {
  lines <- wk::wk_linestring(wk::wk_vertices(pols$geometry))
  expect_snapshot(error = TRUE, fasterize(lines, r1))
  expect_snapshot(error = TRUE, fasterize(data.frame(value = 1, g = lines), r1))
})

test_that("non-polygons are dropped along with their field and by values", {
  x <- data.frame(
    value = c(1, 99, 3),
    by = c("a", "z", "b"),
    g = wk::wkt(c(as.character(pols$geometry[1]), "POINT (0 0)", as.character(pols$geometry[3])))
  )
  expect_snapshot(out <- fasterize(x, r1, field = "value", by = "by"))
  expect_equal(names(out), c("a", "b"))
  expect_equal(
    terra::values(out),
    terra::values(fasterize(x[-2, ], r1, field = "value", by = "by"))
  )
})

test_that("field and by must be usable", {
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = "hello"))
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = 1:2))
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = as.complex(1:3)))
  expect_snapshot(error = TRUE, fasterize(pols, r1, by = "hello"))
})

test_that("field can be a vector of values", {
  expect_equal(
    terra::values(fasterize(pols$geometry, r1, field = c(1, 2, 3), fun = "sum")),
    terra::values(fasterize(pols, r1, field = "value", fun = "sum"))
  )
})

test_that("template must be a SpatRaster", {
  expect_snapshot(error = TRUE, fasterize(pols, matrix(1)))
})

test_that("disallowed aggregation function is rejected", {
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = "value", fun = "yo"))
})

test_that("the old argument name 'sf' still works", {
  expect_equal(
    terra::values(fasterize(sf = pols, raster = r1, field = "value")),
    terra::values(fasterize(pols, r1, field = "value"))
  )
})

test_that("default field is the polygon index in x, counting dropped geometries", {
  x <- wk::wkt(c("POINT (0 0)", as.character(pols$geometry)))
  expect_snapshot(out <- fasterize(x, r1, fun = "first"))
  expect_identical(
    terra::values(out),
    terra::values(fasterize(pols$geometry, r1, field = 2:4, fun = "first"))
  )
  expect_equal(sort(unique(terra::values(out, mat = FALSE))), 2:4)
})

test_that("a single field value is recycled", {
  out <- fasterize(pols, r1, field = 1, fun = "sum")
  expect_identical(
    terra::values(out),
    terra::values(fasterize(pols, r1, field = rep(1, 3), fun = "sum"))
  )
  expect_equal(max(terra::values(out), na.rm = TRUE), 3)
})

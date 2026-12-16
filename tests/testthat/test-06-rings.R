holes <- c(
  "POLYGON ((0 0, 10 0, 10 10, 0 10, 0 0), (1 1, 4 1, 4 4, 1 4, 1 1), (6 6, 9 6, 9 9, 6 9, 6 6))",
  "MULTIPOLYGON (((10 0, 20 0, 20 10, 10 10, 10 0)), ((0 10, 10 10, 10 20, 0 20, 0 10), (2 12, 8 12, 8 18, 2 18, 2 12)))"
)
g20 <- terra::rast(terra::ext(0, 20, 0, 20), res = 1, crs = "")

test_that("holes and multipolygon parts burn correctly from wk and SpatVector", {
  out <- fasterize(data.frame(v = 1:2, g = wk::wkt(holes)), g20, field = "v")
  expect_identical(terra::values(out), terra::values(fasterize(terra::vect(holes), g20, field = 1:2)))
  m <- terra::as.matrix(out, wide = TRUE)
  ## rows run top down: cell (row, col) covers x = col - 1, y = 20 - row
  expect_true(is.na(m[18, 3]))  # first hole
  expect_true(is.na(m[12, 8]))  # second hole
  expect_equal(m[15, 6], 1)     # between the holes
  expect_equal(m[15, 15], 2)    # first part of the multipolygon
  expect_true(is.na(m[5, 5]))   # hole in second part
  expect_equal(m[9, 1], 2)      # second part outside its hole
  expect_equal(sum(!is.na(m)), 100 - 18 + 100 + 100 - 36)
})

test_that("empty geometries keep field values aligned", {
  x <- wk::wkt(c("POLYGON EMPTY", holes[1], "POLYGON EMPTY", holes[2]))
  expect_identical(
    terra::values(fasterize(x, g20, field = c(9, 1, 9, 2))),
    terra::values(fasterize(wk::wkt(holes), g20, field = 1:2))
  )
  expect_true(all(is.na(terra::values(fasterize(wk::wkt("POLYGON EMPTY"), g20)))))
})

test_that("unclosed rings are closed", {
  closed <- burn_input(wk::wkt("POLYGON ((1 1, 15 3, 8 18, 1 1))"))
  open <- closed
  open$x <- open$x[1:3]
  open$y <- open$y[1:3]
  open$ring_start <- c(0L, 3L)
  grid <- grid_spec(g20)
  expect_identical(burn_rows(open, grid), burn_rows(closed, grid))
})

skip_if_not_installed("raster")

rr <- raster::raster(raster::extent(-180, 160, -60, 60), res = 1)

test_that("raster templates still work, with a deprecation message", {
  the$raster_warned <- NULL
  expect_snapshot(f <- fasterize(pols, rr, field = "value", fun = "sum"))
  expect_s4_class(f, "RasterLayer")
  expect_equal(
    raster::values(f),
    terra::values(fasterize(pols, r1, field = "value", fun = "sum"), mat = FALSE)
  )
  expect_equal(f@data@max, 6)
  expect_equal(names(f), "layer")
})

test_that("raster templates with 'by' give a RasterBrick", {
  the$raster_warned <- TRUE
  rb <- fasterize(pols, rr, field = "value", fun = "sum", by = "by_2")
  expect_s4_class(rb, "RasterBrick")
  expect_equal(rb@data@names, c("1", "2"))
  expect_equal(
    unname(raster::values(rb)),
    unname(terra::values(fasterize(pols, r1, field = "value", fun = "sum", by = "by_2")))
  )
})

test_that("rotated raster templates not supported", {
  rr_err <- rr
  rr_err@rotated <- TRUE
  expect_snapshot(error = TRUE, fasterize(pols, rr_err))
})

test_that("fasterize::raster() still makes a raster template", {
  r <- fasterize::raster(raster::extent(-180, 160, -60, 60), res = 1)
  expect_s4_class(r, "RasterLayer")
  expect_equal(dim(r)[1:2], c(120L, 340L))
})

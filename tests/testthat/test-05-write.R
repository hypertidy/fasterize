local_blocks <- function(steps, env = parent.frame()) {
  old <- terra::terraOptions(print = FALSE)
  terra::terraOptions(todisk = TRUE, steps = steps, progress = 0)
  withr::defer(terra::terraOptions(todisk = old$todisk, steps = old$steps, progress = old$progress), envir = env)
}

test_that("filename writes the output to file", {
  f <- withr_tempfile(".tif")
  ref <- fasterize(pols, r1, field = "value", fun = "sum", by = "by_1")
  out <- fasterize(pols, r1, field = "value", fun = "sum", by = "by_1", filename = f)
  expect_equal(normalizePath(terra::sources(out)), normalizePath(f))
  expect_false(terra::inMemory(out))
  expect_equal(names(out), c("a", "b"))
  expect_equal(terra::values(out), terra::values(ref))
  expect_equal(terra::values(terra::rast(f)), terra::values(ref))
})

test_that("output written in many blocks matches in-memory output", {
  ref <- list(
    sum = fasterize(pols, r1, field = "value", fun = "sum"),
    first = fasterize(pols, r1, field = "value", fun = "first", background = 0),
    by = fasterize(pols, r1, field = "value", fun = "max", by = "by_3")
  )
  local_blocks(7)
  out <- list(
    sum = fasterize(pols, r1, field = "value", fun = "sum"),
    first = fasterize(pols, r1, field = "value", fun = "first", background = 0),
    by = fasterize(pols, r1, field = "value", fun = "max", by = "by_3")
  )
  for (i in names(ref)) {
    expect_false(terra::inMemory(out[[i]]))
    expect_equal(names(out[[i]]), names(ref[[i]]))
    expect_equal(terra::values(out[[i]]), terra::values(ref[[i]]))
  }
})

test_that("wopt is passed to the writer", {
  f <- withr_tempfile(".tif")
  out <- fasterize(pols, r1, field = "value", fun = "sum", filename = f,
                   wopt = list(datatype = "INT2S", gdal = "COMPRESS=DEFLATE"))
  expect_equal(terra::datatype(out), "INT2S")
  expect_equal(
    terra::values(out, mat = FALSE),
    terra::values(fasterize(pols, r1, field = "value", fun = "sum"), mat = FALSE)
  )
})

test_that("existing files are only replaced with overwrite = TRUE", {
  f <- withr_tempfile(".tif")
  fasterize(pols, r1, filename = f)
  expect_error(fasterize(pols, r1, filename = f), "exists")
  out <- fasterize(pols, r1, field = "value", filename = f, overwrite = TRUE)
  expect_equal(max(terra::values(out), na.rm = TRUE), 3)
})

test_that("bad arguments are rejected before anything is written", {
  f <- withr_tempfile(".tif")
  expect_snapshot(error = TRUE, fasterize(pols, r1, fun = "yo", filename = f))
  expect_snapshot(error = TRUE, fasterize(pols, r1, filename = f, wopt = "INT1U"))
  expect_false(file.exists(f))
})

test_that("filename needs a SpatRaster template", {
  skip_if_not_installed("raster")
  rr <- raster::raster(raster::extent(-180, 160, -60, 60), res = 1)
  expect_snapshot(error = TRUE, fasterize(pols, rr, filename = withr_tempfile(".tif")))
})

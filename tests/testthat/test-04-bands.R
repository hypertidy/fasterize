burn_banded <- function(input, grid, band, ...) {
  nr <- grid$dimension[1L]
  starts <- seq(1L, nr, by = band)
  do.call(rbind, lapply(starts, \(row) {
    burn_rows(input, grid, ..., row = row, nrows = min(band, nr - row + 1L))
  }))
}

expect_bands_match <- function(input, grid, bands = c(1L, 7L, 64L), ...) {
  full <- burn_rows(input, grid, ...)
  for (band in c(bands, grid$dimension[1L])) {
    expect_identical(burn_banded(input, grid, band, ...), full)
  }
}

funs <- c("sum", "mean", "first", "last", "min", "max", "count", "any")

test_that("banded burns match a full burn, polygons overrunning an odd grid", {
  grid <- grid_spec(terra::rast(terra::ext(-170, 150, -50, 70), nrows = 97, ncols = 333))
  input <- burn_input(pols, field = "value")
  for (f in funs) {
    expect_bands_match(input, grid, fun = f)
    expect_bands_match(input, grid, fun = f, background = -1)
  }
  expect_bands_match(burn_input(pols, field = "value", by = "by_1"), grid, fun = "sum")
})

test_that("banded burns match a full burn for many-vertex polygons", {
  skip_if_not_installed("sf")
  nc <- sf::st_read(system.file("shape/nc.shp", package = "sf"), quiet = TRUE)
  grid <- grid_spec(terra::rast(terra::ext(nc), nrows = 301, ncols = 700))
  for (f in c("sum", "first", "last")) {
    expect_bands_match(burn_input(nc, field = "BIR74"), grid, bands = c(1L, 13L, 100L), fun = f)
  }
  nc$grp <- substr(nc$NAME, 1, 1)
  expect_bands_match(burn_input(nc, field = "BIR74", by = "grp"), grid, fun = "sum")
})

test_that("a band is the matching rows of the full burn", {
  grid <- grid_spec(r1)
  input <- burn_input(pols, field = "value")
  full <- burn_rows(input, grid, fun = "sum")
  ncol <- grid$dimension[2L]
  band <- burn_rows(input, grid, fun = "sum", row = 40L, nrows = 25L)
  expect_identical(band, full[(39L * ncol + 1L):(64L * ncol), , drop = FALSE])
})

test_that("row window must be inside the grid", {
  grid <- grid_spec(r1)
  input <- burn_input(pols)
  expect_snapshot(error = TRUE, burn_rows(input, grid, row = 0L, nrows = 10L))
  expect_snapshot(error = TRUE, burn_rows(input, grid, row = 115L, nrows = 10L))
  expect_snapshot(error = TRUE, burn_rows(input, grid, row = 1L, nrows = 0L))
})

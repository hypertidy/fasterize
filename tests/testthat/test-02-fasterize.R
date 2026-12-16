test_that("fasterize returns a SpatRaster on the template grid", {
  r <- terra::rast(r1, nlyrs = 3, vals = 0)
  f <- fasterize(pols, r, field = "value", fun = "sum")
  expect_s4_class(f, "SpatRaster")
  expect_equal(terra::nlyr(f), 1)
  expect_equal(names(f), "layer")
  expect_true(terra::compareGeom(f, r1))
})

vals <- 1:3
funs <- c("sum", "first", "last", "min", "max", "count", "any")
outval <- c(sum(vals), vals[1], vals[3], min(vals), max(vals), length(vals), 1)

for (i in seq_along(funs)) {
  test_that(paste(funs[i], "function works"), {
    rastout <- fasterize(pols, r1, field = "value", fun = funs[i])
    expect_equal(cell(rastout, 60, 172), outval[i])
  })
}

test_that("non-NA background values allowed", {
  f0 <- fasterize(pols, r1, field = "value", fun = "last", background = 20)
  expect_equal(cell(f0, 1, 1), 20)
  expect_false(anyNA(terra::values(f0)))
})

test_that("'by' argument gives one named layer per unique value", {
  rb <- fasterize(pols, r1, field = "value", fun = "sum", by = "by_1")
  expect_equal(names(rb), unique(pols$by_1))
  expect_equal(terra::nlyr(rb), length(unique(pols$by_1)))
})

test_that("'by' layers are equivalent to layers generated separately", {
  rba <- fasterize(pols, r1, field = "value", fun = "sum", by = "value")
  for (i in seq_len(nrow(pols))) {
    expect_equal(
      terra::values(rba[[i]], mat = FALSE),
      terra::values(fasterize(pols[i, ], r1, field = "value", fun = "sum"), mat = FALSE)
    )
  }
})

test_that("'by' can handle non-character fields", {
  rb_n <- fasterize(pols, r1, field = "value", fun = "sum", by = "by_2")
  rb_f <- fasterize(pols, r1, field = "value", fun = "sum", by = "by_3")
  expect_equal(names(rb_n), unique(as.character(pols$by_2)))
  expect_equal(names(rb_f), unique(as.character(pols$by_3)))
})

test_that("non-NA background values allowed with by", {
  f0 <- fasterize(pols, r1, field = "value", background = 20, by = "by_1")
  expect_equal(cell(f0, 1, 1, layer = 1), 20)
  expect_equal(cell(f0, 1, 1, layer = 2), 20)
})

test_that("values are correct when polygons extend beyond raster", {
  f1 <- fasterize(pols, r1, field = "value", fun = "sum")
  for (e in list(c(130, 150, -60, 0), c(-150, -130, -60, 0))) {
    r2 <- terra::rast(terra::ext(e), res = 1, crs = "")
    f2 <- fasterize(pols, r2, field = "value", fun = "sum")
    expect_equal(as.vector(terra::ext(f2)), as.vector(terra::ext(r2)))
    expect_equal(terra::values(terra::crop(f1, f2)), terra::values(f2))
  }
})

test_that("polygons entirely outside the grid burn nothing", {
  x <- wk::wkt(c("POLYGON ((0 100, 5 100, 5 110, 0 100))", "POLYGON EMPTY"))
  expect_true(all(is.na(terra::values(fasterize(x, r1)))))
})

test_that("template crs is kept", {
  r <- terra::rast(terra::ext(0, 10, 0, 10), res = 1, crs = "EPSG:3857")
  expect_equal(terra::crs(fasterize(pols, r)), terra::crs(r))
})

test_that("rotated rasters not supported", {
  local_mocked_bindings(is.rotated = function(x) TRUE, .package = "terra")
  expect_snapshot(error = TRUE, fasterize(pols, r1))
})

test_that("without a template the grid is the extent of x, 256 cells on the long side", {
  out <- fasterize(pols, field = "value")
  expect_equal(as.vector(terra::ext(out)), as.vector(terra::ext(-180, 160, -60, 60)))
  expect_equal(dim(out)[1:2], c(91L, 256L))
  expect_identical(
    terra::values(out),
    terra::values(fasterize(pols, terra::rast(out), field = "value"))
  )
  tall <- wk::wkt("POLYGON ((0 0, 1 0, 1 10, 0 10, 0 0))")
  expect_equal(dim(fasterize(tall))[1:2], c(256L, 26L))
})

test_that("without a template the crs comes from x", {
  x <- wk::wkt(as.character(pols$geometry), crs = "EPSG:3857")
  expect_equal(terra::crs(fasterize(x)), terra::crs("EPSG:3857"))
  expect_equal(terra::crs(fasterize(pols)), "")
  v <- terra::vect(as.character(pols$geometry), crs = "EPSG:4326")
  out <- fasterize(v)
  expect_equal(terra::crs(out), terra::crs(v))
  expect_equal(as.vector(terra::ext(out)), as.vector(terra::ext(v)))
})

test_that("a degenerate extent needs a template", {
  flat <- wk::wkt("POLYGON ((0 0, 1 0, 2 0, 0 0))")
  expect_snapshot(error = TRUE, fasterize(flat))
})

test_that("mean is sum over count, ignoring NA field values", {
  s <- terra::values(fasterize(pols, r1, field = "value", fun = "sum"))
  n <- terra::values(fasterize(pols, r1, field = "value", fun = "count"))
  m <- fasterize(pols, r1, field = "value", fun = "mean")
  expect_equal(terra::values(m), s / n)
  expect_equal(cell(m, 60, 172), 2)
  m_na <- fasterize(pols$geometry, r1, field = c(1, NA, 3), fun = "mean")
  expect_equal(cell(m_na, 60, 172), 2)
  expect_equal(
    terra::values(fasterize(pols, r1, field = "value", fun = "mean", by = "by_1")),
    terra::values(fasterize(pols, r1, field = "value", fun = "sum", by = "by_1")) /
      terra::values(fasterize(pols, r1, field = "value", fun = "count", by = "by_1"))
  )
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = "by_3", fun = "mean"))
})

test_that("a crs mismatch between x and the template is a warning", {
  x <- wk::wkt(as.character(pols$geometry), crs = "EPSG:4326")
  with_crs <- \(crs) terra::rast(terra::ext(r1), nrows = nrow(r1), ncols = ncol(r1), crs = crs)
  r_merc <- with_crs("EPSG:3857")
  expect_snapshot(out <- fasterize(x, r_merc))
  expect_no_warning(fasterize(x, with_crs("EPSG:4326")))
  expect_no_warning(fasterize(x, r1))
  expect_no_warning(fasterize(pols, r_merc))
})

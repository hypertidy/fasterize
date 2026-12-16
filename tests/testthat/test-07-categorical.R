test_that("a factor field gives a categorical SpatRaster", {
  out <- fasterize(pols, r1, field = "by_3")
  expect_true(terra::is.factor(out))
  expect_equal(names(out), "layer")
  lv <- terra::cats(out)[[1]]
  expect_equal(lv$by_3, c("a", "b"))
  expect_equal(lv$value, 1:2)
  expect_identical(
    terra::values(out),
    terra::values(fasterize(pols, r1, field = as.integer(pols$by_3)))
  )
})

test_that("a character field uses sorted unique values as levels", {
  x <- data.frame(lu = c("urban", "crop", "urban"), g = pols$geometry)
  out <- fasterize(x, r1, field = "lu", fun = "first")
  expect_equal(terra::cats(out)[[1]]$lu, c("crop", "urban"))
  expect_equal(cell(out, 60, 172), 2)
})

test_that("a vector field is labelled 'category'", {
  out <- fasterize(pols$geometry, r1, field = factor(c("x", "y", "x")))
  expect_named(terra::cats(out)[[1]], c("value", "category"))
})

test_that("categorical output works with by", {
  out <- fasterize(pols, r1, field = "by_3", by = "by_1")
  expect_equal(names(out), c("a", "b"))
  expect_equal(unname(terra::is.factor(out)), c(TRUE, TRUE))
})

test_that("funs must make sense for categories", {
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = "by_3", fun = "sum"))
  expect_snapshot(error = TRUE, fasterize(pols, r1, field = "by_3", fun = "max"))
  ord <- fasterize(pols$geometry, r1, field = factor(c("lo", "hi", "mid"), levels = c("lo", "mid", "hi"), ordered = TRUE), fun = "max")
  expect_true(terra::is.factor(ord))
  expect_equal(cell(ord, 60, 172), 3)
  cnt <- fasterize(pols, r1, field = "by_3", fun = "count")
  expect_false(terra::is.factor(cnt))
  expect_equal(cell(cnt, 60, 172), 3)
})

test_that("categories are set on file output, with a message", {
  f <- withr_tempfile(".tif")
  expect_snapshot(out <- fasterize(pols, r1, field = "by_3", filename = f))
  expect_true(terra::is.factor(out))
  expect_equal(terra::values(out), terra::values(fasterize(pols, r1, field = "by_3")))
})

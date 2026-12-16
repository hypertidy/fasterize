p123 <- c(
  paste0(
    "POLYGON ((-180 -20, -140 55, 10 0, -140 -60, -180 -20),",
    "(-150 -20, -100 -10, -110 20, -150 -20))"
  ),
  "POLYGON ((-10 0, 140 60, 160 0, 140 -55, -10 0))",
  "POLYGON ((-125 0, 0 60, 40 5, 15 -45, -125 0))"
)
pols <- data.frame(
  value = 1:3,
  by_1 = c("a", "a", "b"),
  by_2 = c(1, 1, 2),
  by_3 = factor(c("a", "a", "b")),
  geometry = wk::as_wkt(p123)
)
r1 <- terra::rast(terra::ext(-180, 160, -60, 60), res = 1, crs = "")

cell <- function(x, row, col, layer = 1) {
  unname(terra::values(x)[terra::cellFromRowCol(x, row, col), layer])
}

withr_tempfile <- function(fileext, env = parent.frame()) {
  f <- tempfile(fileext = fileext)
  withr::defer(unlink(paste0(f, c("", ".aux.xml"))), envir = env)
  f
}

## Big test: burn polygons into a 24000 x 12000 grid (288M cells) and write
## to GeoTIFF in blocks, checking memory, time, and the result.
##
## Run in a fresh R session, e.g. from a terminal so peak memory is clean:
##   /usr/bin/time -v Rscript dev/big-burn.R
## (the "Maximum resident set size" line is the peak memory).

library(fasterize)

## ---- settings ---------------------------------------------------------------

## polygons: read them in here (anything wk handles, or a terra SpatVector)
x <- NULL # e.g. wk::wkb(vapour::vapour_read_geometry(sds::CGAZ())), or a SpatVector

field <- NULL      # NULL = polygon index, or a column name, or 1 for a mask
fun <- "count"     # count is a good stress test: overlaps accumulate
nrows <- 12000L
ncols <- 24000L
extent <- NULL     # NULL = extent of x, or e.g. c(-180, 180, -90, 90)

out_file <- file.path(tempdir(), "fasterize-big-test.tif")
wopt <- list(
  datatype = "INT4U", # INT2U if counts stay below 65535; FLT8S for real fields
  gdal = c("COMPRESS=ZSTD", "TILED=YES", "BLOCKXSIZE=512", "BLOCKYSIZE=512", "BIGTIFF=IF_SAFER")
)

memmax <- NA       # GB for terra's blocks, e.g. 1; NA = terra's default
compare_terra <- FALSE # also time terra::rasterize() to file (slow)

## ---- setup ------------------------------------------------------------------

stopifnot(!is.null(x))
if (!is.na(memmax)) terra::terraOptions(memmax = memmax)
terra::terraOptions(progress = 0)

if (is.null(extent)) {
  extent <- if (inherits(x, "SpatVector")) {
    as.vector(terra::ext(x))
  } else {
    as.numeric(wk::wk_bbox(x))[c(1, 3, 2, 4)]
  }
}
crs <- if (inherits(x, "SpatVector")) terra::crs(x) else fasterize:::x_crs(x)
template <- terra::rast(terra::ext(extent), nrows = nrows, ncols = ncols, crs = crs)

n_geom <- if (inherits(x, "SpatVector")) nrow(x) else length(wk::wk_meta(x)$geometry_type)
cat(sprintf(
  "%d geometries -> %d x %d grid (%.0fM cells), %s\n",
  n_geom, nrows, ncols, nrows * ncols / 1e6, fun
))
cat(sprintf("a dense double grid would be %.1f GB\n", nrows * ncols * 8 / 1e9))

## ---- burn to file -----------------------------------------------------------

unlink(out_file)
t_burn <- system.time(
  out <- fasterize(x, template, field = field, fun = fun, filename = out_file, wopt = wopt)
)

cat(sprintf(
  "fasterize: %.1f s elapsed (%.1f s user), file %.1f MB\n",
  t_burn[["elapsed"]], t_burn[["user.self"]], file.size(out_file) / 1e6
))
print(out)

## ---- check ------------------------------------------------------------------

## burn the same polygons on a 100x coarser grid that shares cell edges, in
## memory; the big grid aggregated by 100 (mean) should be close for
## field-weighted counts, and the covered fraction should match closely
f <- 100L
stopifnot(nrows %% f == 0, ncols %% f == 0)
small_template <- terra::rast(terra::ext(extent), nrows = nrows / f, ncols = ncols / f, crs = crs)
small <- fasterize(x, small_template, field = field, fun = fun)

covered_big <- terra::global(!is.na(out), "mean")[[1]]
covered_small <- terra::global(!is.na(small), "mean")[[1]]
cat(sprintf("covered fraction: big %.5f, coarse %.5f\n", covered_big, covered_small))

if (fun %in% c("count", "sum")) {
  agg <- terra::aggregate(out, fact = f, fun = "sum", na.rm = TRUE)
  total_big <- terra::global(agg, "sum", na.rm = TRUE)[[1]] / f^2
  total_small <- terra::global(small, "sum", na.rm = TRUE)[[1]]
  cat(sprintf(
    "total / cell area: big %.6g, coarse %.6g (ratio %.4f)\n",
    total_big, total_small, total_big / total_small
  ))
}

## spot check a few windows against an in-memory burn of the same cells
set.seed(1)
for (i in 1:3) {
  r0 <- sample.int(nrows - 500L, 1); c0 <- sample.int(ncols - 500L, 1)
  win <- terra::ext(template, cells = terra::cellFromRowCol(template, c(r0, r0 + 499L), c(c0, c0 + 499L)))
  from_file <- terra::values(terra::crop(out, win), mat = FALSE)
  direct <- terra::values(fasterize(x, terra::crop(template, win), field = field, fun = fun), mat = FALSE)
  cat(sprintf(
    "window %d (row %d, col %d): %s\n", i, r0, c0,
    if (identical(is.na(from_file), is.na(direct)) && all(from_file == direct, na.rm = TRUE)) "identical" else "DIFFERS"
  ))
}

## ---- optional: terra::rasterize to file -------------------------------------

if (compare_terra) {
  v <- if (inherits(x, "SpatVector")) x else terra::vect(sf::st_as_sf(x))
  terra_file <- file.path(tempdir(), "terra-big-test.tif")
  unlink(terra_file)
  terra_fun <- if (fun == "count") "count" else if (fun %in% c("first", "last", "min", "max", "sum", "mean")) fun else "last"
  t_terra <- system.time(
    tr <- terra::rasterize(
      v, template, field = if (is.character(field)) field else "", fun = terra_fun,
      filename = terra_file, wopt = wopt
    )
  )
  cat(sprintf("terra::rasterize: %.1f s elapsed\n", t_terra[["elapsed"]]))
}

cat("output:", out_file, "\n")

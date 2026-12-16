#' Rasterize polygons
#'
#' Burn polygons, or values associated with them, into the cells of a grid.
#'
#' This is a high-performance alternative to [terra::rasterize()] for polygons.
#'
#' The algorithm is based on the method described in course materials provided
#' by [Wayne O. Cochran](https://labs.wsu.edu/wayne-cochran/). The algorithm
#' is originally attributed to
#' Wylie et al. (1967) \doi{10.1145/1465611.1465619}. 
#'
#' Polygons may be any geometry vector handled by the wk package (e.g.
#' [wk::wkt()], [wk::wkb()], geos geometry), a data frame with such a geometry
#' column, or a terra SpatVector. A cell is burned when its centre is inside a
#' polygon.
#'
#' Objects from the raster package (RasterLayer, RasterBrick) are still
#' accepted as the template, in which case a raster package object is
#' returned. This is deprecated: please use a terra SpatRaster.
#'
#' @param x polygons: a wk-handleable geometry vector, a data frame with a
#'   geometry column, or a terra SpatVector. Geometries that are not POLYGON
#'   or MULTIPOLYGON are dropped with a message.
#' @param raster A terra SpatRaster used as a template for the output grid
#'   (extent, dimension, and crs). Any values or layers in the template are
#'   ignored. Can be created with [terra::rast()].
#' @param field character (or numeric vector). The name of a column in `x`,
#'   providing a value for each of the polygons rasterized, or a numeric
#'   vector of values, one per geometry or a single value for all (e.g.
#'   `field = 1` for a mask). If NULL (default), each polygon burns its index
#'   in `x` (its row number, counting any dropped non-polygon geometries), so
#'   cell values identify polygons, e.g. `x[value, ]`.
#' @param fun character. The name of a function by which to combine overlapping
#' polygons. Currently takes "sum", "first", "last", "min", "max", "count", or
#' "any".  Future versions may include more functions or the ability to pass
#' custom R/C++ functions. If you need to summarize by a different function,
#' use `by=` to get a multi-layer output and then [terra::app()] to
#' summarize.
#' @param background numeric. Value to put in the cells that are not covered by
#' any of the features of x. Default is NA.
#' @param by character.  The name of a column in `x` by which to aggregate
#' layers.  If set, fasterize will return a multi-layer SpatRaster with as
#' many layers as unique values of the `by` column, named by those values in
#' order of first appearance.
#' @param filename character. Output file name, in any format terra can
#'   write (chosen from the file extension or `wopt$filetype`). With the
#'   default `""` the output is in memory, unless terra decides it is too
#'   large, in which case it goes to a temporary file. Requires a SpatRaster
#'   template.
#'
#'   Output is burned and written in blocks of rows, sized by terra's memory
#'   settings, so only one block of values is held in memory at a time. On a
#'   machine with plenty of memory terra will use few, large blocks; use
#'   `terra::terraOptions(memmax = )` to cap memory use (see
#'   [terra::terraOptions()]).
#' @param overwrite logical. Overwrite `filename` if it exists?
#' @param wopt list. Write options passed to [terra::writeStart()], such as
#'   `datatype`, `gdal` (creation options), `NAflag`, or `filetype`. See
#'   [terra::writeRaster()].
#' @param sf old name for `x`, still accepted.
#' @return A SpatRaster of the same size, extent, resolution and crs as the
#' provided template. With `filename` the SpatRaster points to that file.
#' @references Wylie, C., Romney, G., Evans, D., & Erdahl, A. (1967).
#'   Half-tone perspective drawings by computer. Proceedings of the November
#'   14-16, 1967, Fall Joint Computer Conference. AFIPS '67 (Fall).
#'   \doi{10.1145/1465611.1465619}
#' @examples
#' library(fasterize)
#' p123 <- c(paste0("POLYGON ((-180 -20, -140 55, 10 0, -140 -60, -180 -20),", 
#'                  "(-150 -20, -100 -10, -110 20, -150 -20))"), 
#'             "POLYGON ((-10 0, 140 60, 160 0, 140 -55, -10 0))", 
#'             "POLYGON ((-125 0, 0 60, 40 5, 15 -45, -125 0))")
#' pols <- data.frame(value = seq_along(p123), geometry = wk::wkt(p123))
#' ex <- as.numeric(wk::wk_bbox(pols))[c(1, 3, 2, 4)]
#' r <- terra::rast(terra::ext(ex), res = 1)
#' r <- fasterize(pols, r, field = "value", fun = "sum")
#' plot(r)
#'
#' ## a terra SpatVector works too
#' v <- terra::vect(p123)
#' v$value <- seq_along(p123)
#' fasterize(v, r, field = "value", fun = "sum")
#' @export
fasterize <- function(x, raster, field = NULL, fun = "last", background = NA_real_, by = NULL,
                      filename = "", overwrite = FALSE, wopt = list(), sf) {
  ## the first argument used to be called 'sf', keep `sf = ` callers working
  if (missing(x) && !missing(sf)) x <- sf
  grid <- grid_spec(raster)
  check_fun(fun)
  input <- burn_input(x, field, by)
  if (inherits(raster, "SpatRaster")) {
    return(burn_terra(input, raster, grid, fun, background, filename, overwrite, wopt))
  }
  if (!identical(filename, "")) {
    stop("'filename' requires a terra SpatRaster template", call. = FALSE)
  }
  values <- burn_rows(input, grid, fun, background)
  raster_output(raster, values, input$layer_names, multi = !is.null(by))
}

## burn row blocks chosen by terra, written to memory, 'filename' or a
## temporary file when the output is too large for memory
burn_terra <- function(input, raster, grid, fun, background, filename, overwrite, wopt) {
  if (!is.list(wopt)) stop("'wopt' must be a list", call. = FALSE)
  out <- terra::rast(raster, nlyrs = length(input$layer_names), names = input$layer_names)
  blocks <- do.call(
    terra::writeStart,
    c(list(out, filename = filename, overwrite = overwrite), wopt)
  )
  done <- FALSE
  on.exit(if (!done) try(terra::writeStop(out), silent = TRUE))
  for (i in seq_len(blocks$n)) {
    values <- burn_rows(input, grid, fun, background, row = blocks$row[i], nrows = blocks$nrows[i])
    terra::writeValues(out, values, blocks$row[i], blocks$nrows[i])
  }
  out <- terra::writeStop(out)
  done <- TRUE
  out
}

check_fun <- function(fun) {
  ok <- c("sum", "first", "last", "min", "max", "count", "any")
  if (!is.character(fun) || length(fun) != 1L || !fun %in% ok) {
    stop(sprintf("'fun' has an invalid value: %s. See ?fasterize for allowed values", format(fun)[1L]), call. = FALSE)
  }
}

## polygons as flat ring coordinates, with one value and one 0-based output
## layer per polygon
burn_input <- function(x, field = NULL, by = NULL) {
  if (inherits(x, "SpatVector")) {
    data <- terra::values(x)
    n <- nrow(x)
    keep <- if (terra::geomtype(x) == "polygons") seq_len(n) else integer()
  } else {
    data <- x
    types <- wk::wk_meta(x)$geometry_type
    n <- length(types)
    keep <- which(types %in% c(3, 6))
  }
  vals <- field_values(data, field, n)
  by_vals <- by_values(data, by, n)

  if (length(keep) == 0L) stop("no polygon geometries to fasterize", call. = FALSE)
  if (length(keep) < n) {
    message(sprintf("removing %i geometries that are not polygon or multipolygon equivalent", n - length(keep)))
    vals <- vals[keep]
    by_vals <- by_vals[keep]
  }

  if (inherits(x, "SpatVector")) {
    g <- terra::geom(x)
    rings <- flat_rings(g[, "geom"], g[, "part"], g[, "hole"], g[, "x"], g[, "y"], keep)
  } else {
    co <- wk::wk_coords(x)
    rings <- flat_rings(co$feature_id, co$part_id, co$ring_id, co$x, co$y, keep)
  }

  if (is.null(by_vals)) {
    layer <- integer(length(keep))
    layer_names <- "layer"
  } else {
    layer_names <- unique(by_vals)
    layer <- match(by_vals, layer_names) - 1L
    layer_names[is.na(layer_names)] <- "NA"
  }
  c(rings, list(values = vals, layer = layer, layer_names = layer_names))
}

## vertex table (one row per vertex, in feature order) to offsets: ring r is
## vertices ring_start[r]:(ring_start[r + 1] - 1) and polygon p is rings
## poly_ring_start[p]:(poly_ring_start[p + 1] - 1), all 0-based; polygon p is
## feature keep[p], a feature with no vertices has no rings
flat_rings <- function(feature, part, ring, x, y, keep) {
  rows <- feature %in% keep
  feature <- feature[rows]
  part <- part[rows]
  ring <- ring[rows]
  n <- length(feature)
  if (n == 0L) {
    return(list(x = double(), y = double(), ring_start = 0L,
                poly_ring_start = integer(length(keep) + 1L)))
  }
  new_ring <- c(TRUE, feature[-1L] != feature[-n] | part[-1L] != part[-n] | ring[-1L] != ring[-n])
  starts <- which(new_ring)
  poly <- match(feature[starts], keep)
  list(
    x = as.double(x[rows]),
    y = as.double(y[rows]),
    ring_start = as.integer(c(starts, n + 1L) - 1L),
    poly_ring_start = as.integer(c(0L, cumsum(tabulate(poly, length(keep)))))
  )
}

## burn grid rows row:(row + nrows - 1) (1-based, as terra::writeValues),
## returns a (nrows * ncol) x nlayer matrix
burn_rows <- function(input, grid, fun = "last", background = NA_real_,
                      row = 1L, nrows = grid$dimension[1L] - row + 1L) {
  fasterize_cpp(
    input$x, input$y, input$ring_start, input$poly_ring_start,
    input$values, input$layer, length(input$layer_names),
    grid$extent, grid$dimension, fun, as.numeric(background),
    as.integer(row - 1L), as.integer(nrows)
  )
}

field_values <- function(data, field, n) {
  if (is.null(field)) {
    return(as.numeric(seq_len(n)))
  }
  if (is.character(field) && length(field) == 1L) {
    if (!field %in% names(data)) {
      stop(sprintf("field '%s' not found in 'x'", field), call. = FALSE)
    }
    field <- data[[field]]
  } else if (length(field) == 1L) {
    field <- rep(field, n)
  } else if (length(field) != n) {
    stop("'field' must be a column name, a single value, or a vector with one value per geometry", call. = FALSE)
  }
  if (is.factor(field)) field <- as.integer(field)
  if (!is.numeric(field) && !is.logical(field)) {
    stop("'field' values must be numeric", call. = FALSE)
  }
  as.numeric(field)
}

by_values <- function(data, by, n) {
  if (is.null(by)) {
    return(NULL)
  }
  if (!is.character(by) || length(by) != 1L || !by %in% names(data)) {
    stop("'by' must be the name of a column in 'x'", call. = FALSE)
  }
  as.character(data[[by]])
}

## extent (xmin, xmax, ymin, ymax) and dimension (nrow, ncol) of a template
grid_spec <- function(x) {
  if (inherits(x, "SpatRaster")) {
    if (terra::is.rotated(x)) stop("No current support for rotated rasters.", call. = FALSE)
    return(list(
      extent = unname(as.vector(terra::ext(x))),
      dimension = c(terra::nrow(x), terra::ncol(x))
    ))
  }
  if (inherits(x, "BasicRaster")) {
    if (x@rotated) stop("No current support for rotated rasters.", call. = FALSE)
    e <- x@extent
    return(list(
      extent = c(e@xmin, e@xmax, e@ymin, e@ymax),
      dimension = c(x@nrows, x@ncols)
    ))
  }
  stop("'raster' must be a terra SpatRaster", call. = FALSE)
}

raster_output <- function(x, values, layer_names, multi) {
  raster_deprecated()
  template <- raster::raster(x)
  if (multi) {
    out <- raster::setValues(raster::brick(template, nl = ncol(values)), values)
  } else {
    out <- raster::setValues(template, values[, 1L])
  }
  ## set slot directly, names<- would mangle e.g. "1" to "X1"
  out@data@names <- layer_names
  out
}

the <- new.env(parent = emptyenv())

raster_deprecated <- function() {
  if (isTRUE(the$raster_warned)) {
    return(invisible())
  }
  the$raster_warned <- TRUE
  message(
    "Using a 'raster' package object as the template is deprecated, ",
    "please use a terra SpatRaster (e.g. terra::rast(x)). ",
    "This message is shown once per session."
  )
}

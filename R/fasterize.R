#' Rasterize a vector or dataframe object of polygons
#'
#' Rasterize set of polygons
#'
#' This is a high-performance alternative to [terra::rasterize()] for polygons.
#'
#' The algorithm is based on the method described in course materials provided
#' by [Wayne O. Cochran](https://labs.wsu.edu/wayne-cochran/). The algorithm
#' is originally attributed to
#' Wylie et al. (1967) \doi{10.1145/1465611.1465619}. 
#'
#' Note that original implementation worked only for sf dataframes of class "sf", but this 
#' now works for any polygon vector (sfc, wkt, wkb, geos) or dataframe with a polygon vector
#' supported by the wk package handlers, and terra SpatVector objects.
#'
#' Objects from the raster package (RasterLayer, RasterBrick) are still
#' accepted as the template, in which case a raster package object is
#' returned. This is deprecated: please use a terra SpatRaster.
#'
#' @param sf a polygon vector or data frame object with a geometry column of
#'   POLYGON and/or MULTIPOLYGON (equivalent) objects, or a terra SpatVector.
#' @param raster A terra SpatRaster used as a template for the output grid
#'   (extent, dimension, and crs). Any values or layers in the template are
#'   ignored. Can be created with [terra::rast()].
#' @param field character (or numeric vector). The name of a column in `sf`,
#' providing a value for each of the polygons rasterized. If NULL (default),
#' all polygons will be given a value of 1.  If a numeric vector this value
#' will be used as the value given to the pixel.   (No recycling is done). 
#' @param fun character. The name of a function by which to combine overlapping
#' polygons. Currently takes "sum", "first", "last", "min", "max", "count", or
#' "any".  Future versions may include more functions or the ability to pass
#' custom R/C++ functions. If you need to summarize by a different function,
#' use `by=` to get a multi-layer output and then [terra::app()] to
#' summarize.
#' @param background numeric. Value to put in the cells that are not covered by
#' any of the features of x. Default is NA.
#' @param by character.  The name of a column in `sf` by which to aggregate
#' layers.  If set, fasterize will return a multi-layer SpatRaster with as
#' many layers as unique values of the `by` column, named by those values in
#' order of first appearance.
#' @return A SpatRaster of the same size, extent, resolution and crs as the
#' provided template.
#' @references Wylie, C., Romney, G., Evans, D., & Erdahl, A. (1967).
#'   Half-tone perspective drawings by computer. Proceedings of the November
#'   14-16, 1967, Fall Joint Computer Conference. AFIPS '67 (Fall).
#'   \doi{10.1145/1465611.1465619}
#' @examples
#' library(wk)
#' library(fasterize)
#' p123 <- c(paste0("POLYGON ((-180 -20, -140 55, 10 0, -140 -60, -180 -20),", 
#'                  "(-150 -20, -100 -10, -110 20, -150 -20))"), 
#'             "POLYGON ((-10 0, 140 60, 160 0, 140 -55, -10 0))", 
#'             "POLYGON ((-125 0, 0 60, 40 5, 15 -45, -125 0))")
#' pols <- data.frame(value = seq_along(p123), geometry = wk::as_wkt(p123))
#' ex <- as.numeric(wk_bbox(pols))[c(1, 3, 2, 4)]
#' r <- terra::rast(terra::ext(ex), res = 1)
#' r <- fasterize(pols, r, field = "value", fun="sum")
#' plot(r)
#' @export
fasterize <- function(sf, raster, field = NULL, fun = "last", background = NA_real_, by = NULL) {
  grid <- grid_spec(raster)
  input <- burn_input(sf, field, by)
  values <- burn_rows(input, grid, fun, background)
  grid_output(raster, values, input$layer_names, multi = !is.null(by))
}

## polygons as sfc, with one value and one 0-based output layer per polygon
burn_input <- function(sf, field = NULL, by = NULL) {
  if (inherits(sf, "SpatVector")) {
    data <- terra::values(sf)
    geom <- wk::wkb(terra::geom(sf, wkb = TRUE))
  } else {
    data <- sf
    geom <- sf
  }

  types <- wk::wk_meta(geom)$geometry_type
  n <- length(types)
  vals <- field_values(data, field, n)
  by_vals <- by_values(data, by, n)

  bad <- !types %in% c(3, 6)
  if (all(bad)) stop("no polygon geometries to fasterize", call. = FALSE)

  ## sfc lists of POLYGON/MULTIPOLYGON are what the scanline code walks
  polygons <- wk::wk_handle(geom, wk::sfc_writer())
  if (any(bad)) {
    message(sprintf("removing %i geometries that are not polygon or multipolygon equivalent", sum(bad)))
    polygons <- polygons[!bad]
    vals <- vals[!bad]
    by_vals <- by_vals[!bad]
  }

  if (is.null(by_vals)) {
    layer <- integer(length(polygons))
    layer_names <- "layer"
  } else {
    layer_names <- unique(by_vals)
    layer <- match(by_vals, layer_names) - 1L
    layer_names[is.na(layer_names)] <- "NA"
  }
  list(polygons = polygons, values = vals, layer = layer, layer_names = layer_names)
}

## burn grid rows row:(row + nrows - 1) (1-based, as terra::writeValues),
## returns a (nrows * ncol) x nlayer matrix
burn_rows <- function(input, grid, fun = "last", background = NA_real_,
                      row = 1L, nrows = grid$dimension[1L] - row + 1L) {
  fasterize_cpp(
    input$polygons, input$values, input$layer, length(input$layer_names),
    grid$extent, grid$dimension, fun, as.numeric(background),
    as.integer(row - 1L), as.integer(nrows)
  )
}

field_values <- function(data, field, n) {
  if (is.null(field)) {
    return(rep(1, n))
  }
  if (is.character(field) && length(field) == 1L) {
    if (!field %in% names(data)) {
      stop(sprintf("field '%s' not found in 'sf'", field), call. = FALSE)
    }
    field <- data[[field]]
  } else if (length(field) != n) {
    stop("'field' must be a column name or a vector with one value per geometry", call. = FALSE)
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
    stop("'by' must be the name of a column in 'sf'", call. = FALSE)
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

grid_output <- function(x, values, layer_names, multi) {
  if (inherits(x, "SpatRaster")) {
    return(terra::rast(x, nlyrs = ncol(values), vals = values, names = layer_names))
  }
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

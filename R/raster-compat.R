#' Create a raster package template (deprecated)
#'
#' fasterize used to re-export [raster::raster()]; this keeps code that calls
#' `fasterize::raster()` working. It needs the raster package. Use
#' [terra::rast()] to create a template instead.
#'
#' @param ... passed to [raster::raster()].
#' @return A raster package RasterLayer.
#' @keywords internal
#' @export
raster <- function(...) {
  if (!requireNamespace("raster", quietly = TRUE)) {
    stop("fasterize::raster() needs the 'raster' package; use terra::rast() for a template", call. = FALSE)
  }
  raster::raster(...)
}

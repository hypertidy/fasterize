#include <RcppArmadillo.h>
#include "edge.h"
#include "pixelfn.h"
#include "edgelist.h"
#include "rasterize_polygon.h"
// [[Rcpp::plugins(cpp11)]
// [[Rcpp::depends(RcppArmadillo)]]

// Burn polygons into a dense array of cell values.
//
// polygons:   list of sfc POLYGON/MULTIPOLYGON geometries
// field_vals: one value per polygon
// layer:      0-based output layer for each polygon
// n_layers:   number of output layers
// grid:       xmin, xmax, ymin, ymax of the target grid
// dimension:  nrow, ncol of the target grid
// row0:       first grid row to burn (0-based)
// nrows:      number of grid rows to burn
//
// Returns a numeric matrix of (nrows * ncol) x n_layers, cells in row-major
// order (the cell order used by terra and raster).

// [[Rcpp::export]]
Rcpp::NumericMatrix fasterize_cpp(Rcpp::List &polygons,
                                  Rcpp::NumericVector &field_vals,
                                  Rcpp::IntegerVector &layer,
                                  int n_layers,
                                  Rcpp::NumericVector &grid,
                                  Rcpp::IntegerVector &dimension,
                                  std::string fun,
                                  double background,
                                  int row0,
                                  int nrows) {

  RasterInfo ras(grid[0], grid[1], grid[2], grid[3],
                 dimension[0], dimension[1]);
  PixelFn pixel_function = set_pixelfn(fun);

  if (row0 < 0 || nrows < 1 ||
      static_cast<arma::uword>(row0) + static_cast<arma::uword>(nrows) > ras.nrow) {
    Rcpp::stop("row window is outside the grid");
  }
  arma::uword y0 = static_cast<arma::uword>(row0);
  arma::uword y1 = y0 + static_cast<arma::uword>(nrows);

  Rcpp::NumericMatrix out(static_cast<R_xlen_t>(nrows) * ras.ncol, n_layers);
  // Share memory with the output; armadillo is column-major so (ncol, nrow)
  // gives row-major cell order per layer.
  arma::cube raster_array(out.begin(), ras.ncol, nrows, n_layers,
                          false, true);
  raster_array.fill(NA_REAL);

  for (R_xlen_t i = 0; i < polygons.size(); ++i) {
    double value = field_vals[i];
    rasterize_polygon(raster_array.slice(layer[i]), polygons[i], value,
                      ras, pixel_function, y0, y1);
  }

  if (!R_IsNA(background)) {
    raster_array.replace(NA_REAL, background);
  }
  return out;
}

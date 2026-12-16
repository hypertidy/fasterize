#include <RcppArmadillo.h>
#include "edge.h"
#include "pixelfn.h"
#include "edgelist.h"
#include "rasterize_polygon.h"
// [[Rcpp::plugins(cpp11)]
// [[Rcpp::depends(RcppArmadillo)]]

// Burn polygons into a dense array of cell values.
//
// x, y:            vertex coordinates of all rings
// ring_start:      ring r is vertices [ring_start[r], ring_start[r + 1])
// poly_ring_start: polygon p is rings [poly_ring_start[p], poly_ring_start[p + 1])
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
Rcpp::NumericMatrix fasterize_cpp(Rcpp::NumericVector &x,
                                  Rcpp::NumericVector &y,
                                  Rcpp::IntegerVector &ring_start,
                                  Rcpp::IntegerVector &poly_ring_start,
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
  // mean is a sum and a count, divided at the end
  bool mean = (fun == "mean");
  PixelFn pixel_function = set_pixelfn(mean ? "sum" : fun);
  PixelFn count_function = set_pixelfn("count");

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
  arma::cube count_array;
  if (mean) {
    count_array.set_size(ras.ncol, nrows, n_layers);
    count_array.fill(NA_REAL);
  }

  R_xlen_t n_poly = poly_ring_start.size() - 1;
  for (R_xlen_t i = 0; i < n_poly; ++i) {
    std::list<Edge> edges;
    edgelist(x.begin(), y.begin(), ring_start.begin(),
             poly_ring_start[i], poly_ring_start[i + 1], ras, edges);
    double value = field_vals[i];
    if (mean) {
      if (R_IsNA(value)) continue;  // mean of the non-NA values
      std::list<Edge> count_edges(edges);  // rasterize_polygon consumes edges
      rasterize_polygon(count_array.slice(layer[i]), count_edges, value,
                        ras, count_function, y0, y1);
    }
    rasterize_polygon(raster_array.slice(layer[i]), edges, value,
                      ras, pixel_function, y0, y1);
  }

  if (mean) {
    // uncovered cells are NA in both, NA / NA stays NA
    raster_array /= count_array;
  }

  if (!R_IsNA(background)) {
    raster_array.replace(NA_REAL, background);
  }
  return out;
}

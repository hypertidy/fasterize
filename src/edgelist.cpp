#include <RcppArmadillo.h>
#include "edge.h"
#include "edgelist.h"
// [[Rcpp::plugins(cpp11)]
// [[Rcpp::depends(RcppArmadillo)]]

// Add the edge (x0, y0) -> (x1, y1), in native coordinates, if it is not
// horizontal (in matrix rows) and is in the raster
static inline void add_edge(double x0, double y0n, double x1, double y1n,
                            RasterInfo &ras, std::list<Edge> &edges) {
  double y0 = (ras.ymax - y0n)/ras.yres - 0.5;
  double y1 = (ras.ymax - y1n)/ras.yres - 0.5;
  if(y0 > 0 || y1 > 0) {  //only bother with edges that are in the raster
    double y0c = std::ceil(y0);
    double y1c = std::ceil(y1);
    if(y0c != y1c) {  //only bother with non-horizontal edges
      edges.push_back(Edge(x0, y0, x1, y1, ras, y0c, y1c));
    }
  }
}

//  Builds the edge list of one polygon from flat ring coordinates.
//
//  Ring r has vertices [ring_start[r], ring_start[r + 1]) of x and y; the
//  polygon is rings [ring_lo, ring_hi). Parts and holes need no distinction,
//  the scanline fill is even-odd over all edges. An unclosed ring is closed.
void edgelist(const double *x, const double *y, const int *ring_start,
              int ring_lo, int ring_hi,
              RasterInfo &ras, std::list<Edge> &edges) {
  for (int r = ring_lo; r < ring_hi; ++r) {
    int lo = ring_start[r];
    int hi = ring_start[r + 1];
    if (hi - lo < 2) continue;  // degenerate ring, no edges
    for (int i = lo; i < hi - 1; ++i) {
      add_edge(x[i], y[i], x[i + 1], y[i + 1], ras, edges);
    }
    if (x[hi - 1] != x[lo] || y[hi - 1] != y[lo]) {
      add_edge(x[hi - 1], y[hi - 1], x[lo], y[lo], ras, edges);
    }
  }
}

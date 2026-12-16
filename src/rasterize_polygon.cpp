#include <RcppArmadillo.h>
#include "edge.h"
#include "edgelist.h"
#include "pixelfn.h"
#include "rasterize_polygon.h"
// [[Rcpp::plugins(cpp11)]
// [[Rcpp::depends(RcppArmadillo)]]

// Rasterize a single polygon into grid rows [y0, y1)
//
// `raster` holds only the window: it is ncol x (y1 - y0), and grid row
// `yline` is written to column `yline - y0`. A full burn is y0 = 0,
// y1 = ras.nrow.
//
// Based on https://ezekiel.encs.vancouver.wsu.edu/~cs442/lectures/rasterization/polyfill/polyfill.pdf #nolint

void rasterize_polygon(arma::mat &raster, Rcpp::RObject polygon,
                       double &poly_value,
                       RasterInfo &ras, PixelFn &pixel_function,
                       arma::uword y0, arma::uword y1) {

  std::list<Edge>::iterator it;
  arma::uword counter, xstart, xend, xpix;
  xstart = 0;

  //Create the list of all edges of the polygon, fill and sort it
  std::list<Edge> edges;
  edgelist(polygon, ras, edges);
  // nothing to burn, e.g. polygon entirely outside the grid
  if (edges.empty()) return;
  edges.sort(less_by_ystart());

  // Initialize an empty list of "active" edges
  std::list<Edge> active_edges;

  //Start at the top of the first edge, or of the window
  arma::uword yline = std::max(edges.front().ystart, y0);

  //Main loop
  while(
    (yline < y1) &&
      (!(active_edges.empty() && edges.empty()))
  ) {
    // Transfer any edges starting on this row from edges to active edges.
    // Edges that started above the window are brought down to this row by
    // repeating the per-row increment, so x is bit-identical to a full burn.
    while(edges.size() && (edges.front().ystart <= yline)) {
      it = edges.begin();
      if ((*it).yend <= yline) {
        edges.erase(it);
        continue;
      }
      for (arma::uword k = (*it).ystart; k < yline; ++k) {
        (*it).x += (*it).dxdy;
      }
      active_edges.splice(active_edges.end(), edges, it);
    }
    //Sort active edges by x position of their intersection with the row
    active_edges.sort(less_by_x());

    //Iterate over active edges, fill between odd and even edges.
    counter = 0;
    for(it = active_edges.begin();
        it != active_edges.end();
        it++) {
      counter++;
      if (counter % 2) {
        xstart = ((*it).x < 0.0) ?
                   0.0 :
                   ((*it).x > ras.ncold ?
                     ras.ncold :
                     std::ceil((*it).x));
      } else {
        xend = ((*it).x < 0.0) ?
                 0.0 :
                 ((*it).x > ras.ncold ?
                   ras.ncold :
                   std::ceil((*it).x));
        for(xpix = xstart; xpix < xend; ++xpix) {
          //note x/y switched here as raster objects store values this way
          pixel_function(raster, yline - y0, xpix, poly_value);
        }
      }
    }
    //Advance the horizontal row
    yline++;

    //Drop edges above the horizontal line, update the x-positions of the
    //intercepts of edges for the next row
    it = active_edges.begin();
    while(it != active_edges.end()) {
      if((*it).yend <= yline) {
        it = active_edges.erase(it);
      } else {
        (*it).x += (*it).dxdy;
        it++;
      }
    }
  }
}

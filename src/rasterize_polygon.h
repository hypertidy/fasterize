#ifndef RASTERIZE_POLYGON
#define RASTERIZE_POLYGON

#include <RcppArmadillo.h>
#include "edge.h"
#include "pixelfn.h"
// [[Rcpp::plugins(cpp11)]
// [[Rcpp::depends(RcppArmadillo)]]

extern void rasterize_polygon(arma::mat &raster,
                       std::list<Edge> &edges,
                       double &value,
                       RasterInfo &ras,
                       PixelFn &pixel_function,
                       arma::uword y0,
                       arma::uword y1);
#endif

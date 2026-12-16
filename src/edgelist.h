#ifndef EDGELIST
#define EDGELIST

#include <RcppArmadillo.h>
#include "edge.h"
// [[Rcpp::plugins(cpp11)]
// [[Rcpp::depends(RcppArmadillo)]]

extern void edgelist(const double *x, const double *y, const int *ring_start,
                     int ring_lo, int ring_hi,
                     RasterInfo &ras, std::list<Edge> &edges);
#endif

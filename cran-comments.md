# fasterize 2.0.0

Second submit to fix rev dep problem with distanceto, thanks to CRAN. 

There's a change to worse WARNING with siland, see below. 

This is a major release. fasterize now uses 'terra' rather than 'raster'
for its template and output (raster templates are still accepted, with a
deprecation message), can write output to file in blocks, and changes the
default burned value to the polygon index. 'raster' moves from Imports to
Suggests.

The repository has moved from github.com/ecohealthalliance/fasterize to
github.com/hypertidy/fasterize; URL and BugReports are updated.

## revdeps

distanceto: fixed in this submission. 

siland: installs with a WARNING, 

"replacing previous import 'fasterize::raster' by 'raster::raster' 

when loading 'siland'", the maintainer has been notified. 

All other revdeps pass.

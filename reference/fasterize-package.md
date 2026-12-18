# fasterize: Fast Polygon to Raster Conversion

Fast rasterization of polygons to a 'terra' raster grid, in memory or
written to file in blocks. Takes any polygon geometry handled by 'wk'
(or a data frame with such a column) or a 'terra' vector. There is
support for setting the burned value, combining overlapping polygons,
splitting output into layers, and categorical output. Uses the scan line
algorithm attributed to Wylie et al. (1967)
[doi:10.1145/1465611.1465619](https://doi.org/10.1145/1465611.1465619) .
The repository was originally hosted at 'GitHub'
'ecohealthalliance/fasterize' and was migrated to 'hypertidy/fasterize'
in March 2025; development versions are on 'R-universe'
<https://hypertidy.r-universe.dev/fasterize>.

Fast polygons-to-raster conversion

## See also

Useful links:

- <https://hypertidy.github.io/fasterize/>

- <https://github.com/hypertidy/fasterize>

- <https://hypertidy.r-universe.dev/fasterize>

- Report bugs at <https://github.com/hypertidy/fasterize/issues>

## Author

**Maintainer**: Michael Sumner <mdsumner@gmail.com>
([ORCID](https://orcid.org/0000-0002-2471-7511)) \[contributor\]

Authors:

- Michael Sumner <mdsumner@gmail.com>
  ([ORCID](https://orcid.org/0000-0002-2471-7511)) \[contributor\]

- Noam Ross <ross@ecohealthalliance.org>
  ([ORCID](https://orcid.org/0000-0002-2136-0000)) (Original author)

Other contributors:

- Jeroen Ooms \[contributor\]

- Antoine Stevens \[contributor\]

- EcoHealth Alliance \[copyright holder\]

- USAID PREDICT \[funder\]

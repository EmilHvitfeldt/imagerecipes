# Local binary pattern parameters

The number of neighbors and the radius of the circle of neighbors used
by
[`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_lbp_points(range = c(4L, 12L), trans = NULL)

image_lbp_radius(range = c(1, 4), trans = NULL)
```

## Arguments

- range:

  A two-element vector holding the *defaults* for the smallest and
  largest possible values, respectively.

- trans:

  A `trans` object from the `scales` package, such as
  [`scales::transform_log10()`](https://scales.r-lib.org/reference/transform_log.html)
  or
  [`scales::transform_reciprocal()`](https://scales.r-lib.org/reference/transform_reciprocal.html).
  If not provided, the default is used which matches the units used in
  `range`. If no transformation, `NULL`.

## Value

A dials quantitative parameter object.

## See also

[`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md)

## Examples

``` r
image_lbp_points()
#> LBP neighbors (quantitative)
#> Range: [4, 12]
image_lbp_radius()
#> LBP radius (quantitative)
#> Range: [1, 4]
```

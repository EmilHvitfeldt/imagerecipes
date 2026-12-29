# Number of histogram bins

The number of bins of each channel used by
[`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_bins(range = c(4L, 64L), trans = NULL)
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

[`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md)

## Examples

``` r
image_bins()
#> Histogram bins (quantitative)
#> Range: [4, 64]
```

# Gabor filter bank parameters

The number of scales, the number of orientations and the highest center
frequency of the filters used by
[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_gabor_scales(range = c(2L, 6L), trans = NULL)

image_gabor_orientations(range = c(2L, 8L), trans = NULL)

image_gabor_max_frequency(range = c(0.2, 0.5), trans = NULL)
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

[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md)

## Examples

``` r
image_gabor_scales()
#> Gabor scales (quantitative)
#> Range: [2, 6]
image_gabor_orientations()
#> Gabor orientations (quantitative)
#> Range: [2, 8]
image_gabor_max_frequency()
#> Gabor highest frequency (quantitative)
#> Range: [0.2, 0.5]
```

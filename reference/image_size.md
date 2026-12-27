# Image size

The side length in pixels used by
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html). It
is used for both `width` and `height`, which can be tuned together or
separately.

## Usage

``` r
image_size(range = c(16L, 224L), trans = NULL)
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

[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)

## Examples

``` r
image_size()
#> Image size (quantitative)
#> Range: [16, 224]
```

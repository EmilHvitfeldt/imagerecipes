# Histogram of oriented gradients parameters

The cell size, block size and number of orientations used by
[`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_cell_size(range = c(4L, 16L), trans = NULL)

image_block_size(range = c(1L, 4L), trans = NULL)

image_orientations(range = c(6L, 18L), trans = NULL)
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

[`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md)

## Examples

``` r
image_cell_size()
#> HOG cell size (quantitative)
#> Range: [4, 16]
image_block_size()
#> HOG block size (quantitative)
#> Range: [1, 4]
image_orientations()
#> HOG orientations (quantitative)
#> Range: [6, 18]
```

# Contrast method

The `method` of
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_contrast_method(values = contrast_methods)
```

## Arguments

- values:

  A character vector of methods, a subset of `"equalize"`, `"clahe"` and
  `"gamma"`.

## Value

A dials qualitative parameter object.

## See also

[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md)

## Examples

``` r
image_contrast_method()
#> Contrast method (qualitative)
#> 3 possible values include:
#> 'equalize', 'clahe', and 'gamma'
```

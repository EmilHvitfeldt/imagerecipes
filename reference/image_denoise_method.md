# Denoise method

The `method` of
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_denoise_method(values = denoise_methods)
```

## Arguments

- values:

  A character vector of methods, a subset of `"gaussian"`, `"median"`
  and `"bilateral"`.

## Value

A dials qualitative parameter object.

## See also

[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md)

## Examples

``` r
image_denoise_method()
#> Denoise method (qualitative)
#> 3 possible values include:
#> 'gaussian', 'median', and 'bilateral'
```

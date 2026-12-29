# Perceptual hash size

The side of the hash in bits used by
[`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html). A
hash has the size squared bits.

## Usage

``` r
image_hash_size(range = c(4L, 16L), trans = NULL)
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

[`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md)

## Examples

``` r
image_hash_size()
#> Hash size (quantitative)
#> Range: [4, 16]
```

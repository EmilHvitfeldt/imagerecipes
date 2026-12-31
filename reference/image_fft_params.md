# Fourier spectrum parameters

The number of radial bands and the size of the block of coefficients
used by
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
for use with
[`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html).

## Usage

``` r
image_fft_bins(range = c(4L, 32L), trans = NULL)

image_fft_size(range = c(2L, 8L), trans = NULL)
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

[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md)

## Examples

``` r
image_fft_bins()
#> FFT radial bands (quantitative)
#> Range: [4, 32]
image_fft_size()
#> FFT coefficient block size (quantitative)
#> Range: [2, 8]
```

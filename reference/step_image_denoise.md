# Smooth and denoise images

`step_image_denoise()` creates a recipe step that smooths images with a
Gaussian, median or bilateral filter.

## Usage

``` r
step_image_denoise(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("gaussian", "median", "bilateral"),
  radius = 1,
  sigma = NULL,
  sigma_color = 0.1,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_denoise")
)

# S3 method for class 'step_image_denoise'
tidy(x, ...)
```

## Arguments

- recipe:

  A recipe object. The step will be added to the sequence of operations
  for this recipe.

- ...:

  One or more selector functions to choose which variables are affected
  by the step. See
  [`recipes::selections()`](https://recipes.tidymodels.org/reference/selections.html)
  for more details.

- role:

  For model terms created by this step, what analysis role should they
  be assigned? Steps that modify columns in place use `NA`.

- trained:

  A logical to indicate if the quantities for preprocessing have been
  estimated.

- method:

  The filter: `"gaussian"` (the default), `"median"` or `"bilateral"`.
  See the Methods section.

- radius:

  The half-width of the window in pixels, a whole number of at least 1.
  Defaults to 1. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_radius.md).

- sigma:

  For `"gaussian"` and `"bilateral"`, the standard deviation of the
  distance weights in pixels, a number greater than 0. `NULL` (the
  default) uses `radius / 2`.

- sigma_color:

  For `"bilateral"`, the standard deviation of the color weights on the
  scale 0 to 1, a number greater than 0. Defaults to 0.1.

- background:

  The color to composite alpha channels onto, any color R knows.
  Defaults to `"white"`. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- contracts:

  A list of image contracts, one per column. This is a placeholder and
  will be populated once
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- columns:

  A character string of the selected variable names. This field is a
  placeholder and will be populated once
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used.

- skip:

  A logical. Should the step be skipped when the recipe is baked by
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)?

- id:

  A character string that is unique to this step to identify it.

- x:

  A `step_image_denoise` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image columns), `method`,
`radius`, `sigma` (`NA` for the default), `sigma_color` and `id`.

## Details

It is a transform step: it modifies the image columns in place. The
first transform step in a recipe decodes references (file paths) one
image at a time and stores the pixels at their native depth.

![One noisy photo of a bird, the original and smoothed with a Gaussian,
median and bilateral filter.](figures/step-image-denoise.png)

## Methods

`method` chooses the filter. All of them look at the window of
`2 * radius + 1` pixels on each side of a pixel, and pixels past the
border take the value of the nearest pixel inside the image. Arguments
that a method does not use are ignored.

|  |  |  |
|----|----|----|
| Value | Description | Arguments |
| `"gaussian"` | Weighted mean with weights that fall off with the distance to the pixel. Blurs edges. | `radius`, `sigma` |
| `"median"` | The median of the window of each channel. Removes salt and pepper noise and keeps edges. | `radius` |
| `"bilateral"` | Weighted mean with weights that fall off with the distance to the pixel and with the difference in color. Smooths flat areas and keeps edges. | `radius`, `sigma`, `sigma_color` |

`sigma` is the standard deviation of the distance weights in pixels, and
defaults to half of `radius`. `sigma_color` is the standard deviation of
the color weights, on the scale 0 to 1 of the pixel values, and the
distance is taken over all channels together. A small `sigma_color`
keeps more edges.

All filters are written in base R and need no extra package. The
bilateral and median filters visit every pixel of the window, so their
cost grows with the square of `radius`, and they are slow for large
images and large radii.

## Channels

The result has the channels and the depth of the input: 8-bit pixels
stay 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay
floating point. An alpha channel is composited onto `background` first.

## Missing images

A missing or unreadable image gives a missing image for that row.

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
[`step_image_glcm()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md),
[`step_image_grayscale()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_grayscale.md),
[`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md),
[`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md),
[`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md),
[`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md),
[`step_image_metadata()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_metadata.md),
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md),
[`step_image_quality()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_quality.md),
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

nature <- image_example_data("nature")

rec <- recipe(label ~ path, data = nature) |>
  step_image_read(path) |>
  step_image_resize(path, width = 32, height = 32) |>
  step_image_denoise(path, method = "median")

smoothed <- prep(rec) |>
  bake(new_data = NULL)
smoothed
#> # A tibble: 24 × 2
#>              path label
#>             <img> <fct>
#>  1 px: 32x32x3 u8 birds
#>  2 px: 32x32x3 u8 birds
#>  3 px: 32x32x3 u8 birds
#>  4 px: 32x32x3 u8 birds
#>  5 px: 32x32x3 u8 birds
#>  6 px: 32x32x3 u8 birds
#>  7 px: 32x32x3 u8 fungi
#>  8 px: 32x32x3 u8 fungi
#>  9 px: 32x32x3 u8 fungi
#> 10 px: 32x32x3 u8 fungi
#> # ℹ 14 more rows
image_plot(smoothed$path, labels = smoothed$label, ncol = 6, max = 24)
```

# Sharpen images

`step_image_sharpen()` creates a recipe step that sharpens images with
an unsharp mask: the difference between an image and a Gaussian blur of
it is scaled and added back to the image.

## Usage

``` r
step_image_sharpen(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  amount = 1,
  radius = 1,
  threshold = 0,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_sharpen")
)

# S3 method for class 'step_image_sharpen'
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

- amount:

  How much of the detail to add back, a number of at least 0. Defaults
  to 1.

- radius:

  The standard deviation of the blur in pixels, a number greater than 0.
  Defaults to 1. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_radius.md).

- threshold:

  The smallest detail that is sharpened, on the scale 0 to 1 of the
  lightness. A number of at least 0, defaults to 0, which sharpens all
  detail.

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

  A `step_image_sharpen` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image columns), `amount`,
`radius`, `threshold` and `id`.

## Details

It is a transform step: it modifies the image columns in place. The
first transform step in a recipe decodes references (file paths) one
image at a time and stores the pixels at their native depth.

![One photo of a bird, the original and sharpened with amounts 1, 2 and
4.](figures/step-image-sharpen.png)

## Unsharp mask

The blur is Gaussian with a standard deviation of `radius` pixels, over
a window of 3 times `radius` pixels on each side, and pixels past the
border take the value of the nearest pixel inside the image. The detail,
the image minus the blur, is set to 0 where its size is below
`threshold`, then multiplied by `amount` and added to the image, and the
result is clipped to the range of the pixel values. An `amount` of 0
does not change the image.

## Color

The sharpening is applied to the lightness of the image and the color is
kept, so there are no color fringes at edges. Color images are converted
to CIE Lab (D65), the lightness channel is sharpened, and the image is
converted back. Grayscale images are sharpened directly. An alpha
channel is composited onto `background` first.

## Channels

The result has the channels and the depth of the input: 8-bit pixels
stay 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay
floating point.

## Missing images

A missing or unreadable image gives a missing image for that row.

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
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
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

nature <- image_example_data("nature")

rec <- recipe(label ~ path, data = nature) |>
  step_image_read(path) |>
  step_image_resize(path, width = 32, height = 32) |>
  step_image_sharpen(path, amount = 2)

sharpened <- prep(rec) |>
  bake(new_data = NULL)
sharpened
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
image_plot(sharpened$path, labels = sharpened$label, ncol = 6, max = 24)
```

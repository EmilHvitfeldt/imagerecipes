# Adjust the contrast of images

`step_image_contrast()` creates a recipe step that changes the contrast
of images with histogram equalization, contrast limited adaptive
histogram equalization (CLAHE) or a gamma correction.

## Usage

``` r
step_image_contrast(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("equalize", "clahe", "gamma"),
  gamma = 1,
  clip_limit = 2,
  tiles = 8,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_contrast")
)

# S3 method for class 'step_image_contrast'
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

  The adjustment: `"equalize"` (the default), `"clahe"` or `"gamma"`.
  See the Methods section.

- gamma:

  The exponent for `method = "gamma"`, a number greater than 0. Defaults
  to 1, which does not change the image.

- clip_limit:

  For `method = "clahe"`, how far a bin of a tile histogram may rise
  above the average bin, as a multiple of it. A number of at least 1,
  defaults to 2.

- tiles:

  For `method = "clahe"`, the number of tiles along each side of the
  grid. A whole number of at least 1, defaults to 8.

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

  A `step_image_contrast` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image columns), `method`,
`gamma`, `clip_limit`, `tiles` and `id`.

## Details

It is a transform step: it modifies the image columns in place. The
first transform step in a recipe decodes references (file paths) one
image at a time and stores the pixels at their native depth.

![One photo of a bird, the original and adjusted with histogram
equalization, CLAHE and a gamma of
0.5.](figures/step-image-contrast.png)

## Methods

`method` chooses the adjustment. Arguments that a method does not use
are ignored.

|  |  |  |
|----|----|----|
| Value | Description | Arguments |
| `"equalize"` | Histogram equalization over the whole image. | None |
| `"clahe"` | Histogram equalization in a grid of tiles, with the histograms clipped and the results interpolated between tiles. | `clip_limit`, `tiles` |
| `"gamma"` | A power law, `x^gamma`. Values above 1 darken and values below 1 brighten. | `gamma` |

The image is quantized to 256 levels to build histograms. `tiles` is
reduced to the height or width of an image that is smaller than the
grid.

## Color

The adjustment is applied to the lightness of the image and the color is
kept. Color images are converted to CIE Lab (D65), the lightness channel
is adjusted, and the image is converted back, so the hues do not shift
the way they do when the red, green and blue channels are adjusted one
at a time. Grayscale images are adjusted directly. An alpha channel is
composited onto `background` first.

## Channels

The result has the channels and the depth of the input: 8-bit pixels
stay 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay
floating point.

## Missing images

A missing or unreadable image gives a missing image for that row.

## See also

Other image steps:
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
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

nature <- image_example_data("nature")

rec <- recipe(label ~ path, data = nature) |>
  step_image_read(path) |>
  step_image_resize(path, width = 32, height = 32) |>
  step_image_contrast(path, method = "clahe")

adjusted <- prep(rec) |>
  bake(new_data = NULL)
adjusted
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
image_plot(adjusted$path, labels = adjusted$label, ncol = 6, max = 24)
```

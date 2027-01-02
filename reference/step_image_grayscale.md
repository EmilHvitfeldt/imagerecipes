# Convert images to grayscale

`step_image_grayscale()` creates a recipe step that converts color
images to one gray channel, as a weighted sum of the red, green and blue
channels.

## Usage

``` r
step_image_grayscale(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  weights = "rec709",
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_grayscale")
)

# S3 method for class 'step_image_grayscale'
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

- weights:

  The luma weights: `"rec709"` (the default), `"rec601"`, `"rec2020"` or
  `"mean"`, or three non-negative numbers for the red, green and blue
  channels, which are scaled to sum to 1. See the Weights section.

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

  A `step_image_grayscale` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image columns), `weights` (the
name of the preset, or the scaled weights as text) and `id`.

## Details

It is a transform step: it modifies the image columns in place. The
first transform step in a recipe decodes references (file paths) one
image at a time and stores the pixels at their native depth.

![One photo of a bird, the original and converted to grayscale with the
rec709, rec601 and mean weights.](figures/step-image-grayscale.png)

## Weights

`weights` is the name of a preset, or three numbers for the red, green
and blue channels.

|             |                                                    |
|-------------|----------------------------------------------------|
| Value       | Weights (R, G, B)                                  |
| `"rec709"`  | 0.2126, 0.7152, 0.0722 (the default)               |
| `"rec601"`  | 0.299, 0.587, 0.114                                |
| `"rec2020"` | 0.2627, 0.678, 0.0593                              |
| `"mean"`    | One third each, the plain average of the channels. |

Numbers must be finite and not negative, and are divided by their sum,
so `c(1, 1, 1)` is the same as `"mean"`. The weights are applied to the
pixel values as they are stored, without converting from sRGB to linear
light first, like the Rec. 709 weights of the image contract, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

The weights apply to every color image. The step does not use the
contract to convert the channels, so `weights` is used also when most of
the training images are grayscale.

## Channels

The result has one channel, and the depth of the input: 8-bit pixels
stay 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay
floating point. Images that are already grayscale are not changed. An
alpha channel is composited onto `background` first. Because the images
of the column have one channel afterwards, later steps learn a grayscale
image contract.

## Missing images

A missing or unreadable image gives a missing image for that row.

## Where to put the step

A column that has been normalized by
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
with constants for three channels can't be converted, and the step
errors. Put
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
last.

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
[`step_image_glcm()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md),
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
  step_image_grayscale(path, weights = "rec601")

gray <- prep(rec) |>
  bake(new_data = NULL)
gray
#> # A tibble: 24 × 2
#>              path label
#>             <img> <fct>
#>  1 px: 32x32x1 u8 birds
#>  2 px: 32x32x1 u8 birds
#>  3 px: 32x32x1 u8 birds
#>  4 px: 32x32x1 u8 birds
#>  5 px: 32x32x1 u8 birds
#>  6 px: 32x32x1 u8 birds
#>  7 px: 32x32x1 u8 fungi
#>  8 px: 32x32x1 u8 fungi
#>  9 px: 32x32x1 u8 fungi
#> 10 px: 32x32x1 u8 fungi
#> # ℹ 14 more rows
image_plot(gray$path, labels = gray$label, ncol = 6, max = 24)
```

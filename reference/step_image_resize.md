# Resize images

`step_image_resize()` creates a recipe step that resizes images to a
fixed width and height. It is a transform step: it modifies the image
columns in place. The first transform step in a recipe decodes
references (file paths) one image at a time and stores the pixels at
their native depth.

## Usage

``` r
step_image_resize(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  width = 32,
  height = 32,
  fit = c("distort", "crop", "pad"),
  interpolation = c("bilinear", "nearest", "bicubic", "lanczos", "area"),
  antialias = TRUE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_resize")
)

# S3 method for class 'step_image_resize'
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

- width, height:

  The width and height in pixels to resize to. Whole numbers of at
  least 1. Both default to 32. Both can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_size.md).

- fit:

  How to fit the image to the target size when the aspect ratios differ:
  `"distort"` (the default), `"crop"` or `"pad"`. See the Fit section.

- interpolation:

  The filter used to resample: `"bilinear"` (the default), `"nearest"`,
  `"bicubic"`, `"lanczos"` or `"area"`. See the Interpolation section.

- antialias:

  A logical. Should the filter be widened when an image is made smaller?
  Defaults to `TRUE`.

- background:

  The color to composite alpha channels onto, and to pad with when
  `fit = "pad"`, any color R knows. Defaults to `"white"`. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- coercion:

  What to do when images are coerced to the contract: `"silent"` (the
  default) or `"warn"` for one warning per column. See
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

  A `step_image_resize` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image columns), `width`,
`height`, `fit`, `interpolation`, `antialias` and `id`.

## Details

![One photo of a bird, the original and resized to 64 by 64 with fit
distort, crop and pad.](figures/step-image-resize.png)

## Fit

`fit` decides what happens when the aspect ratio of an image differs
from the target.

- `"distort"` scales each side independently, so the content is
  stretched.

- `"crop"` scales the image until it covers the target, keeping the
  aspect ratio, and cuts away what sticks out, centered.

- `"pad"` scales the image until it fits inside the target, keeping the
  aspect ratio, and centers it on a canvas filled with `background`
  (letterboxing).

When the leftover is an odd number of pixels, the extra pixel is on the
bottom or the right.

## Interpolation

Resizing libraries do not agree on what a name such as "bilinear" means,
in particular for downscaling. This step fixes one implementation so
that training and inference give the same pixels. `interpolation` is one
of:

|              |                                                       |
|--------------|-------------------------------------------------------|
| Value        | Filter                                                |
| `"nearest"`  | The source pixel at the center of each target pixel.  |
| `"bilinear"` | Triangle filter.                                      |
| `"bicubic"`  | Catmull-Rom cubic filter.                             |
| `"lanczos"`  | Lanczos filter with three lobes.                      |
| `"area"`     | Box filter, the average of the covered source pixels. |

When an image is made smaller, `antialias = TRUE` (the default) widens
the filter by the scale factor so every source pixel contributes, as
ImageMagick does. With `antialias = FALSE` the filter keeps its size and
samples the source at the center of each target pixel, which is faster
and gives aliasing on fine detail. `antialias` has no effect when an
image is made larger, and none for `"nearest"` and `"area"`.

## Missing images

A missing or unreadable image gives a missing image for that row. Images
are coerced to the contract learned from the training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).
The result has the same channels and depth as the input: 8-bit pixels
stay 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay
floating point. Sizes that fall on a half pixel are rounded up. Floating
point pixels are limited to the range 0 to 1 and 16-bit precision,
except when `interpolation = "nearest"` or `antialias = FALSE` is used
with a non-area filter, where the values are kept as they are.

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
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

nature <- image_example_data("nature")
image_plot(nature$path, labels = nature$label, ncol = 6, max = 24)


rec <- recipe(label ~ path, data = nature) |>
  step_image_read(path) |>
  step_image_resize(
    path,
    width = 32,
    height = 32,
    fit = "pad",
    background = "grey70"
  )

resized <- prep(rec) |>
  bake(new_data = NULL)
resized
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
image_plot(resized$path, labels = resized$label, ncol = 6, max = 24)
```

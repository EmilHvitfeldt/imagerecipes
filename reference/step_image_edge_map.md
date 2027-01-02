# Edge maps of images

`step_image_edge_map()` creates a recipe step that replaces each image
with its edge map, a gray image that is bright where the image has
edges.

## Usage

``` r
step_image_edge_map(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("sobel", "canny"),
  threshold = 0.1,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_edge_map")
)

# S3 method for class 'step_image_edge_map'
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

  The edge map: `"sobel"` (the default) or `"canny"`. See the Methods
  section.

- threshold:

  A number from 0 to 1, the high threshold of `"canny"`, and not used by
  `"sobel"`. Defaults to 0.1. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_edge_threshold()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_edge_threshold.md).

- background:

  The color to composite alpha channels onto, any color R knows.
  Defaults to `"white"`. See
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

  A `step_image_edge_map` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image columns), `method`,
`threshold` and `id`.

## Details

This is a transform step: it modifies the image columns in place. The
first transform step in a recipe decodes references (file paths) one
image at a time and stores the pixels. To get numbers that summarize the
edges instead of an image, see
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md).

![A strip of one photo, the original first and then its edge map with
the Sobel operator and with the Canny detector at the thresholds 0.05
and 0.15. The Sobel map is a gray image that is brightest on the outline
of the bird, and the Canny maps are black images with thin white lines
that are fewer as the threshold grows.](figures/step-image-edge-map.png)

## Methods

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md))
first.

- `"sobel"` gives the gradient magnitude of the Sobel operator, from 0
  (black) for flat areas to 1 (white) for the sharpest possible change,
  with the image extended at its borders by repeating the outermost
  pixels. It is not thresholded, so `threshold` is not used. See
  [`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md)
  for the formula.

- `"canny"` gives the edges of the Canny detector (Canny, 1986) as
  implemented in ImageMagick, thin lines drawn white on black. The high
  threshold is `threshold` and the low threshold is `0.4 * threshold`,
  as a proportion of the strongest gradient as ImageMagick measures it.
  See
  [`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md)
  for the steps of the detector.

## Missing images

A missing or unreadable image gives a missing image for that row. Images
are coerced to the contract learned from the training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).
The result has one channel and the same height and width as the input,
and is stored as 8-bit pixels whatever the depth of the input, so
floating point images are rounded to 256 levels. An image with a missing
pixel gives a missing image.

## References

Canny, J. (1986). A computational approach to edge detection. IEEE
Transactions on Pattern Analysis and Machine Intelligence, 8(6),
679-698.

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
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
  step_image_resize(path, width = 64, height = 64) |>
  step_image_edge_map(path, method = "canny")

edges <- prep(rec) |>
  bake(new_data = NULL)
image_plot(edges$path, labels = edges$label, ncol = 6, max = 24)
```

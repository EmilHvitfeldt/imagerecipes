# Gray-level co-occurrence matrix features of images

`step_image_glcm()` creates a recipe step that computes Haralick texture
features from the gray-level co-occurrence matrix (GLCM) of an image:
how often pairs of pixels at a given distance have each pair of gray
levels.

## Usage

``` r
step_image_glcm(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  levels = 16,
  distance = 1,
  features = c("contrast", "dissimilarity", "homogeneity", "asm", "energy",
    "correlation", "entropy"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_glcm")
)

# S3 method for class 'step_image_glcm'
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
  be assigned? Defaults to `"predictor"`.

- trained:

  A logical to indicate if the quantities for preprocessing have been
  estimated.

- levels:

  The number of gray levels, a whole number from 2 to 256. Defaults
  to 16. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_glcm_levels()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_glcm_params.md).

- distance:

  The distance in pixels between the two pixels of a pair, a whole
  number of at least 1. Defaults to 1. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_glcm_distance()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_glcm_params.md).

- features:

  The features to compute, any of `"contrast"`, `"dissimilarity"`,
  `"homogeneity"`, `"asm"`, `"energy"`, `"correlation"` and `"entropy"`.
  Defaults to all of them. The columns are always in the order of the
  list, whatever the order of `features`.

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

- keep_original_cols:

  A logical to keep the original variables in the output. Defaults to
  `FALSE`.

- skip:

  A logical. Should the step be skipped when the recipe is baked by
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)?

- id:

  A character string that is unique to this step to identify it.

- x:

  A `step_image_glcm` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"glcm_contrast"`) and `id`.

## Details

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

## The algorithm

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md))
and the gray values, from 0 to 1, are quantized to `levels` equal-width
levels. The last level includes 1.

For each of the four angles 0, 45, 90 and 135 degrees, every pair of
pixels `distance` pixels apart in that direction is counted by its two
levels. The counts are made symmetric by also counting each pair the
other way round, and divided by their sum, so the matrix `p[i, j]` is
the proportion of pairs with the levels `i` and `j`. The features are
computed for each angle and then averaged over the four, so they
describe the texture whatever its direction. An angle without any pair
of pixels at `distance` (an image smaller than `distance` in the
direction) is left out of the average.

The `features` are, with `i` and `j` the levels from 0:

- `"contrast"`: `sum(p * (i - j)^2)`, large for strong local variation.

- `"dissimilarity"`: `sum(p * abs(i - j))`.

- `"homogeneity"`: `sum(p / (1 + (i - j)^2))`, large when neighboring
  pixels are alike.

- `"asm"`: the angular second moment, `sum(p^2)`, large for a regular
  texture.

- `"energy"`: the square root of `"asm"`.

- `"correlation"`: the correlation of the levels of a pair, from -1
  to 1. It is 1 for an image where the level does not vary, such as a
  constant image, since the levels of every pair are then equal.

- `"entropy"`: `-sum(p * log2(p))`, in bits.

## Columns

The new columns are named `<column>_glcm_<feature>`, for example
`path_glcm_contrast`, in the order above. The number of columns depends
on `features` only, and not on the size of the images.

A missing or unreadable image gives `NA` for every new column in that
row, and so does an image with no pair of pixels at `distance` in any
direction. Images are coerced to the contract learned from the training
set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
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

tiles <- image_example_data("tiles")

# A missing path gives missing features
tiles$path[2] <- NA

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_glcm(path, levels = 8, features = c("contrast", "homogeneity"))

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 3
#>    label       path_glcm_contrast path_glcm_homogeneity
#>    <fct>                    <dbl>                 <dbl>
#>  1 annual_crop             0.345                  0.895
#>  2 annual_crop            NA                     NA    
#>  3 annual_crop             0.132                  0.935
#>  4 annual_crop             0.183                  0.910
#>  5 annual_crop             0.0655                 0.971
#>  6 forest                  0.0790                 0.961
#>  7 forest                  0.117                  0.941
#>  8 forest                  0.110                  0.945
#>  9 forest                  0.0137                 0.993
#> 10 forest                  0.0611                 0.969
#> # ℹ 40 more rows
```

# Local binary pattern histogram of images

`step_image_lbp()` creates a recipe step that computes the histogram of
the local binary patterns (LBP) of an image, a descriptor of its
texture.

## Usage

``` r
step_image_lbp(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  points = 8,
  radius = 1,
  method = c("uniform", "riu2", "default"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_lbp")
)

# S3 method for class 'step_image_lbp'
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

- points:

  The number of neighbors of each pixel, a whole number from 4 to 16.
  Defaults to 8. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_lbp_points()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_lbp_params.md).

- radius:

  The radius of the circle of neighbors in pixels, a number of at
  least 1. Defaults to 1. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_lbp_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_lbp_params.md).

- method:

  The bins of the histogram: `"uniform"` (the default), `"riu2"` or
  `"default"`. See the section on the algorithm.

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

  A `step_image_lbp` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"lbp_01"`) and `id`.

## Details

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

![A strip of one photo, the original first and then three versions drawn
with the local binary pattern of each pixel, for radius 1, 2 and
4.](figures/step-image-lbp.png)

## The algorithm

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)).
Each pixel is compared with `points` neighbors on a circle of `radius`
pixels around it. Neighbor 1 is to the right of the pixel and the others
follow counterclockwise. The value of a neighbor is linearly
interpolated from the four pixels around its position. A neighbor that
is at least as bright as the pixel gives a bit of 1 and a darker one a
bit of 0, so each pixel has a pattern of `points` bits. "At least as
bright" allows a tolerance of `1e-9` on the unit scale, so that rounding
in the interpolation of a flat area does not change a bit. It is far
below the step of 8-bit and 16-bit data.

Only pixels with all their neighbors inside the image are used, so the
`ceiling(radius)` outermost rows and columns on each side are left out.
The features are the proportion of those pixels in each bin of the
histogram of their patterns, so they sum to 1 and do not depend on the
size of the image.

The `method` chooses the bins:

- `"uniform"` gives each uniform pattern its own bin. A pattern is
  uniform when it has at most two changes between 0 and 1 going around
  the circle, such as a bright arc on a dark ground (the edges, corners
  and flat areas of an image). The bins are ordered by the number of 1s,
  then by the neighbor where the run of 1s starts. The patterns of 0s
  only and 1s only are the first and the one before last, and all other
  patterns share the last bin. There are `points * (points - 1) + 3`
  bins.

- `"riu2"` is the rotation invariant version: a uniform pattern gives
  its number of 1s, so patterns that differ by a rotation are in one
  bin, and all other patterns share one bin. There are `points + 2`
  bins.

- `"default"` gives each of the `2^points` patterns a bin, ordered by
  the number `sum(bit * 2^(neighbor - 1))`. This gives many columns: 256
  for 8 points, 4096 for 12 and 65536 for 16, so keep `points` low with
  this method.

## Columns

The number of columns depends on `points` and `method` only, and not on
the size of the images. The new columns are named `<column>_lbp_<NNN>`,
for example `path_lbp_01` and `path_lbp_59`, zero-padded to the width of
the number of columns, and are ordered by bin.

A missing or unreadable image gives `NA` for every new column in that
row, and so does an image that is too small to have a pixel with all its
neighbors inside, that is, no larger than `2 * ceiling(radius)` pixels
in height or width. Images are coerced to the contract learned from the
training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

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
  step_image_lbp(path, points = 8, radius = 1, method = "riu2")

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 11
#>    label    path_lbp_01 path_lbp_02 path_lbp_03 path_lbp_04 path_lbp_05
#>    <fct>          <dbl>       <dbl>       <dbl>       <dbl>       <dbl>
#>  1 annual_…      0.0437      0.0762      0.0539      0.108       0.272 
#>  2 annual_…     NA          NA          NA          NA          NA     
#>  3 annual_…      0.0481      0.0723      0.0661      0.123       0.206 
#>  4 annual_…      0.0512      0.0679      0.0549      0.0838      0.319 
#>  5 annual_…      0.0570      0.0809      0.0455      0.0981      0.158 
#>  6 forest        0.0754      0.0983      0.0427      0.0705      0.0786
#>  7 forest        0.0591      0.0786      0.0585      0.106       0.117 
#>  8 forest        0.0773      0.0924      0.0721      0.0848      0.102 
#>  9 forest        0.0697      0.0929      0.0715      0.0976      0.103 
#> 10 forest        0.0835      0.0986      0.0656      0.0877      0.0950
#> # ℹ 40 more rows
#> # ℹ 5 more variables: path_lbp_06 <dbl>, path_lbp_07 <dbl>,
#> #   path_lbp_08 <dbl>, path_lbp_09 <dbl>, path_lbp_10 <dbl>
```

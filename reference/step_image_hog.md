# Histogram of oriented gradients of images

`step_image_hog()` creates a recipe step that computes the histogram of
oriented gradients (HOG) of an image, a descriptor of the local shape
and edge structure.

## Usage

``` r
step_image_hog(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  cell_size = 8,
  block_size = 2,
  orientations = 9,
  norm = c("L2-Hys", "L2", "L1"),
  signed = FALSE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_hog")
)

# S3 method for class 'step_image_hog'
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

- cell_size:

  The side of a cell in pixels, a whole number of at least 2. Defaults
  to 8. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_cell_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md).

- block_size:

  The side of a block in cells, a whole number of at least 1. Defaults
  to 2. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_block_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md).

- orientations:

  The number of orientation bins of each cell, a whole number from 2
  to 180. Defaults to 9. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_orientations()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md).

- norm:

  The normalization of each block: `"L2-Hys"` (the default) is the L2
  norm, clipped at 0.2 and normalized again, `"L2"` is the L2 norm and
  `"L1"` divides by the sum of the absolute values.

- signed:

  A logical. Use the direction of the gradient (0 to 360 degrees)
  instead of only its axis (0 to 180 degrees)? Defaults to `FALSE`.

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

  A `step_image_hog` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"hog_0001"`) and `id`. It has no rows
until the recipe is trained, since the number of features depends on the
size of the images.

## Details

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

![A strip of one photo, the original first and then three versions drawn
with the dominant gradient direction of each cell, for cell sizes 32, 16
and 8.](figures/step-image-hog.png)

## The algorithm

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md))
and its gradients are taken with centered differences, `[-1, 0, 1]`, in
x and y. The first and last row and column have no neighbor on both
sides and get a gradient of 0. The orientation of each gradient is
folded into 0 to 180 degrees, or 0 to 360 degrees with `signed = TRUE`.

The image is divided into square cells of `cell_size` pixels. Each cell
has a histogram of `orientations` bins, where each pixel votes with its
gradient magnitude, split between the two nearest bin centers in
proportion to how close it is. There is no interpolation between
neighboring cells.

Blocks of `block_size` by `block_size` cells slide over the cells with a
stride of one cell. The histograms of a block are joined and normalized
with `norm`, so the features do not change with the contrast of the
image. A block without any gradient stays 0, so a constant image gives
all zeros.

## Number of columns

All images in a column must have the same size, and the width and height
must be divisible by `cell_size`. Use
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
first to make them so. For an image of `width` by `height` pixels there
are `width / cell_size` by `height / cell_size` cells and
`(cells_x - block_size + 1) * (cells_y - block_size + 1)` blocks, and
the number of columns is

`blocks * block_size^2 * orientations`

With the defaults, an image of 64 by 128 pixels has 8 by 16 cells, 7 by
15 = 105 blocks and `105 * 2^2 * 9 = 3780` columns, the layout of the
original paper. Smaller `cell_size` or larger images give many columns,
so the features are best used with a model that handles many predictors.

The new columns are named `<column>_hog_<NNN>`, for example
`path_hog_0001` and `path_hog_3780`, zero-padded to the width of the
number of columns. They are ordered by block row, then block column, and
within a block by cell row, cell column and orientation bin.

A missing or unreadable image gives `NA` for every new column in that
row. A column where no image is readable when the recipe is trained has
no size to learn, so the step adds no columns for it. Images are coerced
to the contract learned from the training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).
The step errors when the training images are not all of one size, when
the number of columns would be more than 10 million, and when a new
image has a different size than the training images.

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
  step_image_resize(path, width = 32, height = 32) |>
  step_image_hog(path, cell_size = 8)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 325
#>    label       path_hog_001 path_hog_002 path_hog_003 path_hog_004
#>    <fct>              <dbl>        <dbl>        <dbl>        <dbl>
#>  1 annual_crop      0.00847      0.215        0.328        0.00859
#>  2 annual_crop     NA           NA           NA           NA      
#>  3 annual_crop      0.0904       0.0393       0.0903       0.167  
#>  4 annual_crop      0.0929       0.0609       0.00633      0.0275 
#>  5 annual_crop      0.135        0.00611      0.0220       0      
#>  6 forest           0.161        0.256        0.256        0.256  
#>  7 forest           0.309        0.340        0.340        0.204  
#>  8 forest           0.203        0.227        0.208        0.219  
#>  9 forest           0.237        0.237        0.237        0.237  
#> 10 forest           0.0816       0.0718       0.103        0.158  
#> # ℹ 40 more rows
#> # ℹ 320 more variables: path_hog_005 <dbl>, path_hog_006 <dbl>,
#> #   path_hog_007 <dbl>, path_hog_008 <dbl>, path_hog_009 <dbl>,
#> #   path_hog_010 <dbl>, path_hog_011 <dbl>, path_hog_012 <dbl>,
#> #   path_hog_013 <dbl>, path_hog_014 <dbl>, path_hog_015 <dbl>,
#> #   path_hog_016 <dbl>, path_hog_017 <dbl>, path_hog_018 <dbl>,
#> #   path_hog_019 <dbl>, path_hog_020 <dbl>, path_hog_021 <dbl>, …
```

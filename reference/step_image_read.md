# Read images from file paths

`step_image_read()` creates a recipe step that turns a column of file
paths into an `image` column. The files are not decoded: each element is
a reference to the file, and pixels are only read by later steps.

## Usage

``` r
step_image_read(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  mode = c("asis", "rgb", "gray"),
  orient = TRUE,
  size = NULL,
  on_error = c("na", "error"),
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_read")
)

# S3 method for class 'step_image_read'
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

- mode:

  How to treat the channels of the files: `"asis"` (the default) keeps
  grayscale files as one channel and makes all others three channels,
  `"rgb"` makes every image three channels and `"gray"` makes every
  image one channel, see
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)
  for the weights.

- orient:

  A logical. Should the EXIF orientation flag of a file be applied when
  it is decoded? Defaults to `TRUE`.

- size:

  `NULL` (the default), or the width and height in pixels to resize to
  as soon as a file is decoded. A single number is used for both. The
  aspect ratio is not preserved.

- on_error:

  What to do with a path that is `NA`, missing or can't be read: `"na"`
  (the default) gives a missing image, and `"error"` errors.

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

  A `step_image_read` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the selectors or variables
selected), `mode`, `orient`, `size` (as `"<width>x<height>"`, or `NA`)
and `id`.

## Details

The decode options `mode`, `orient` and `size` are stored on each
reference, so whichever step decodes the file first applies them. See
[image](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
for how files are decoded.

With `mode = "rgb"` or `mode = "gray"`, every image has the same number
of channels, so the contract learned by later steps (see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md))
follows `mode` and there is no vote between differing images. With
`mode = "asis"`, grayscale files stay grayscale and all others are
color.

A path that is `NA`, missing or can't be opened gives a missing image
for that row, and later steps pass it through. `on_error = "error"` is
the exception: it errors instead, and lists the rows and paths.

This step only checks that the file exists and is readable, so the files
are not decoded. Two cases are therefore not covered by
`on_error = "error"`, and give a missing image when a later step decodes
them:

- URLs (`http://`, `https://` and `ftp://`) are not checked, so an
  unreachable URL is only found at that point.

- A file that exists but is corrupt or not an image is only found at
  that point.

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
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

tiles <- image_example_data("tiles")

# A missing path gives a missing image
tiles$path[2] <- NA

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path, mode = "gray", size = 16)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 2
#>                          path label      
#>                         <img> <fct>      
#>  1 ref: annual_crop_00108.jpg annual_crop
#>  2                         NA annual_crop
#>  3 ref: annual_crop_02291.jpg annual_crop
#>  4 ref: annual_crop_02530.jpg annual_crop
#>  5 ref: annual_crop_02704.jpg annual_crop
#>  6      ref: forest_01262.jpg forest     
#>  7      ref: forest_01440.jpg forest     
#>  8      ref: forest_01567.jpg forest     
#>  9      ref: forest_02828.jpg forest     
#> 10      ref: forest_02976.jpg forest     
#> # ℹ 40 more rows
```

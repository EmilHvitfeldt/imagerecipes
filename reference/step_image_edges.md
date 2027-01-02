# Edge and gradient features of images

`step_image_edges()` creates a recipe step that computes the gradient
magnitude of an image, the strength of its edges, and summarizes it with
statistics such as its mean and the share of pixels that are on an edge.

## Usage

``` r
step_image_edges(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  method = c("sobel", "canny"),
  threshold = 0.1,
  statistics = c("mean", "sd", "max", "median", "q90", "density"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_edges")
)

# S3 method for class 'step_image_edges'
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

- method:

  How the `"density"` of edges is found: `"sobel"` (the default) or
  `"canny"`. See the section on the algorithm.

- threshold:

  A number from 0 to 1. For `"sobel"`, the magnitude from which a pixel
  is an edge, and for `"canny"`, the high threshold. Defaults to 0.1. It
  can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_edge_threshold()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_edge_threshold.md).

- statistics:

  The statistics of the gradient magnitude to compute, `"mean"`, `"sd"`,
  `"max"`, `"median"`, `"q90"` and `"density"`. Defaults to all of them.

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

  A `step_image_edges` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"edges_mean"`) and `id`.

## Details

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored. To keep the
edge map as an image, see
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md).

## The algorithm

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)).
The gradient is found with the Sobel operator, with the image extended
at its borders by repeating the outermost pixels. At each pixel the
horizontal and vertical responses `gx` and `gy` are the weighted
differences of the 3 by 3 neighborhood with weights `1, 2, 1`, and the
magnitude is `sqrt(gx^2 + gy^2)` divided by `sqrt(20)`, the largest
magnitude that pixels in the range 0 to 1 can give. The magnitude is
therefore always from 0 to 1, a constant image gives 0, and a sharp
black to white straight edge gives `4 / sqrt(20)`, about 0.89.

The `statistics` are of the magnitude over the pixels of the image: the
`"mean"`, the `"sd"` (standard deviation), the `"max"`, the `"median"`
and the 90th percentile `"q90"`. The `"density"` is the proportion of
the pixels that are on an edge, which depends on `method`:

- `"sobel"` calls a pixel an edge when its magnitude is at least
  `threshold`.

- `"canny"` uses the Canny detector (Canny, 1986) as implemented in
  ImageMagick: a Gaussian blur with a standard deviation of 1 pixel, the
  gradient, thinning to one pixel wide lines, and hysteresis, where a
  pixel above the high threshold starts an edge that continues through
  pixels above the low threshold. The high threshold is `threshold` and
  the low one is `0.4 * threshold`, both as a proportion of the
  strongest gradient as ImageMagick measures it, which is not the scale
  of the Sobel magnitude above, so the same `threshold` does not give
  the same edges for the two methods.

The other statistics are always those of the Sobel magnitude.

## Columns

There are `length(statistics)` columns per image column, named
`<column>_edges_<statistic>`, for example `path_edges_mean`, in the
order of the statistics above. They are proportions or magnitudes, and
do not depend on the size of the images, but edges get thinner and
denser as an image is made smaller, so use
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
to give the images one size.

A missing or unreadable image gives `NA` for every new column in that
row. The `"sd"` of an image of a single pixel is `NA`. Images are
coerced to the contract learned from the training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## References

Canny, J. (1986). A computational approach to edge detection. IEEE
Transactions on Pattern Analysis and Machine Intelligence, 8(6),
679-698.

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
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

tiles <- image_example_data("tiles")

# A missing path gives missing features
tiles$path[2] <- NA

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_resize(path, width = 64, height = 64) |>
  step_image_edges(path, statistics = c("mean", "density"))

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 3
#>    label       path_edges_mean path_edges_density
#>    <fct>                 <dbl>              <dbl>
#>  1 annual_crop         0.0656            0.197   
#>  2 annual_crop        NA                NA       
#>  3 annual_crop         0.0308            0.0393  
#>  4 annual_crop         0.0394            0.103   
#>  5 annual_crop         0.0204            0.0476  
#>  6 forest              0.00767           0       
#>  7 forest              0.0143            0.0183  
#>  8 forest              0.0142            0       
#>  9 forest              0.0158            0.000977
#> 10 forest              0.0164            0       
#> # ℹ 40 more rows
```

# Quality measures of images

`step_image_quality()` creates a recipe step that measures the technical
quality of an image: how sharp, bright, contrasty, noisy, colorful and
saturated it is, and how much information it holds.

## Usage

``` r
step_image_quality(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  measures = quality_measures,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_quality")
)

# S3 method for class 'step_image_quality'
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

- measures:

  The measures to compute, any of `"blur"`, `"brightness"`,
  `"contrast"`, `"noise"`, `"colorfulness"`, `"entropy"` and
  `"saturation"`. Defaults to all seven.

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

  A `step_image_quality` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
measure, such as `"blur"`) and `id`.

## Details

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

The new columns are named `<column>_<measure>`, for example `path_blur`
and `path_brightness`, and are ordered as in `measures`'s default,
whatever order they were given in. There is one value per image, not one
per channel.

The measures are computed on unit-range pixel values of the image as it
is at this point of the recipe. A normalization recorded by
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
is not applied, because it would change what the measures describe. The
luminance is the weighted sum of the channels with the Rec. 709 weights
(0.2126, 0.7152 and 0.0722), and the channel itself for a grayscale
contract.

- `"blur"`: the variance of the response of the luminance to the 3 x 3
  Laplacian kernel, over the pixels that have all eight neighbors. A
  sharp image has strong edges and a high value, a blurry image a low
  one.

- `"brightness"`: the mean of the luminance.

- `"contrast"`: the standard deviation of the luminance (the RMS
  contrast).

- `"noise"`: the estimate of the standard deviation of the noise by
  Immerkaer (1996), from the luminance convolved with a
  Laplacian-difference mask.

- `"colorfulness"`: the measure of Hasler and Suesstrunk (2003) on
  unit-range values,
  `sqrt(sd_rg^2 + sd_yb^2) + 0.3 * sqrt(mean_rg^2 + mean_yb^2)`, where
  `rg = R - G` and `yb = 0.5 * (R + G) - B`.

- `"entropy"`: the Shannon entropy in bits of a 256-bin histogram of the
  luminance. The bins span the minimum and maximum of the luminance in
  that image, and a constant image has an entropy of 0.

- `"saturation"`: the mean of the HSV saturation of the pixels,
  `(max - min) / max`, which is 0 for black pixels.

A grayscale image has no color, so its `"colorfulness"` and
`"saturation"` are 0. The standard deviations and the variance are
population values. The `"blur"` and `"noise"` measures need an image of
at least 3 x 3 pixels and are `NA` for a smaller one.

A missing or unreadable image gives `NA` for every new column in that
row. Images are coerced to the contract learned from the training set,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

The measures are computed at full resolution, and `"blur"` and `"noise"`
hold several image-sized matrices in memory at once. For large photos,
use
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
first.

The measures can be used as features, or to find images that are
unusable. This step does not drop rows. Follow it with
[`recipes::step_filter()`](https://recipes.tidymodels.org/reference/step_filter.html),
or filter the baked data, as in the example.

## References

Immerkaer, J. (1996). Fast noise variance estimation. Computer Vision
and Image Understanding, 64(2), 300-302.

Hasler, D. and Suesstrunk, S. (2003). Measuring colorfulness in natural
images. Human Vision and Electronic Imaging VIII, SPIE 5007.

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
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

tiles <- image_example_data("tiles")

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_quality(path, measures = c("blur", "brightness"))

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 3
#>    label       path_blur path_brightness
#>    <fct>           <dbl>           <dbl>
#>  1 annual_crop  0.00684            0.638
#>  2 annual_crop  0.00360            0.459
#>  3 annual_crop  0.00162            0.455
#>  4 annual_crop  0.00230            0.416
#>  5 annual_crop  0.00159            0.339
#>  6 forest       0.000346           0.239
#>  7 forest       0.00138            0.267
#>  8 forest       0.000854           0.231
#>  9 forest       0.00107            0.183
#> 10 forest       0.00127            0.281
#> # ℹ 40 more rows

# Drop images that are too blurry to use
rec |>
  step_filter(path_blur > 0.001, skip = TRUE) |>
  prep() |>
  bake(new_data = NULL)
#> # A tibble: 38 × 3
#>    label                 path_blur path_brightness
#>    <fct>                     <dbl>           <dbl>
#>  1 annual_crop             0.00684           0.638
#>  2 annual_crop             0.00360           0.459
#>  3 annual_crop             0.00162           0.455
#>  4 annual_crop             0.00230           0.416
#>  5 annual_crop             0.00159           0.339
#>  6 forest                  0.00138           0.267
#>  7 forest                  0.00107           0.183
#>  8 forest                  0.00127           0.281
#>  9 herbaceous_vegetation   0.00149           0.312
#> 10 herbaceous_vegetation   0.0138            0.479
#> # ℹ 28 more rows
```

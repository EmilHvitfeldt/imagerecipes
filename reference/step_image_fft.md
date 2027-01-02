# Fourier spectrum features of images

`step_image_fft()` creates a recipe step that computes features from the
two-dimensional Fourier transform of an image: either the mean power in
bands of spatial frequency (a radial power spectrum) or the magnitudes
of the lowest spatial frequencies.

## Usage

``` r
step_image_fft(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  type = c("radial", "coefficients"),
  bins = 8,
  size = 4,
  log = TRUE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_fft")
)

# S3 method for class 'step_image_fft'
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

- type:

  The features to compute, `"radial"` (the default) for the mean power
  in `bins` bands of frequency, or `"coefficients"` for the magnitudes
  of the `size` lowest frequencies along each axis.

- bins:

  The number of bands for `type = "radial"`, a whole number of at
  least 1. Defaults to 8. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_fft_bins()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_fft_params.md).

- size:

  The number of frequencies along each axis for `type = "coefficients"`,
  a whole number of at least 2. Defaults to 4. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_fft_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_fft_params.md).

- log:

  A logical. Should [`log1p()`](https://rdrr.io/r/base/Log.html) be
  applied to the features? Defaults to `TRUE`.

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

  A `step_image_fft` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"fft_radial_1"`) and `id`.

## Details

![A strip of one photo, the original first, then its centered log power
spectrum, and then the photo filtered to each of 4 radial bands of
frequency, from the coarse shapes of band 1 to the fine edges of band
4.](figures/step-image-fft.png)

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

## The algorithm

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)),
the gray values are put on a scale from 0 to 255 and their mean is
subtracted, so the zero frequency does not dominate. The Fourier
transform is computed with
[`stats::fft()`](https://rdrr.io/r/stats/fft.html) and divided by the
number of pixels.

With `type = "radial"`, the power (the squared magnitude) of every
frequency is assigned to one of `bins` bands by its distance from the
zero frequency. The distance is measured in cycles per pixel and divided
by the highest frequency along an axis, 0.5 cycles per pixel, so the
bands cover the same relative frequencies in images of any size. The
bands have equal width from 0 to 1, and the corners of the spectrum,
further out than 1, belong to the last band. The features are the mean
power in each band, from the lowest to the highest frequencies. Rotating
an image by a quarter turn does not change them. A band that no
frequency falls in, which happens for images of a few pixels, is `NA`.

With `type = "coefficients"`, the features are the magnitudes of the
frequencies `(u, v)` for `u` and `v` from 0 to `size - 1` cycles per
image, vertically and horizontally, without the zero frequency `(0, 0)`.
This is `size^2 - 1` features. A frequency higher than an axis of the
image can hold is `NA`.

With `log = TRUE`, every feature `x` is replaced by `log1p(x)`.

## Columns

With `type = "radial"` the new columns are named
`<column>_fft_radial_<NN>`, for example `path_fft_radial_1`, and with
`type = "coefficients"` they are named `<column>_fft_coef_<u>_<v>`. The
number of columns depends on `type`, `bins` and `size` only, and not on
the size of the images.

A missing or unreadable image gives `NA` for every new column in that
row. Images are coerced to the contract learned from the training set,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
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
  step_image_fft(path, bins = 4)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 5
#>    label       path_fft_radial_1 path_fft_radial_2 path_fft_radial_3
#>    <fct>                   <dbl>             <dbl>             <dbl>
#>  1 annual_crop            2.29             0.199            0.0308  
#>  2 annual_crop           NA               NA               NA       
#>  3 annual_crop            0.606            0.0387           0.00756 
#>  4 annual_crop            1.04             0.0570           0.0116  
#>  5 annual_crop            1.29             0.0569           0.0103  
#>  6 forest                 0.0174           0.00252          0.000775
#>  7 forest                 0.123            0.0182           0.00366 
#>  8 forest                 0.0309           0.00653          0.00238 
#>  9 forest                 0.0703           0.00956          0.00315 
#> 10 forest                 0.0323           0.00843          0.00354 
#> # ℹ 40 more rows
#> # ℹ 1 more variable: path_fft_radial_4 <dbl>
```

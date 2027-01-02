# Gabor filter bank features of images

`step_image_gabor()` creates a recipe step that filters an image with a
bank of Gabor filters of several frequencies (scales) and orientations,
and summarizes how strongly each filter responds, a descriptor of its
texture.

## Usage

``` r
step_image_gabor(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  scales = 4,
  orientations = 6,
  min_frequency = 0.05,
  max_frequency = 0.4,
  statistics = c("mean", "sd"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_gabor")
)

# S3 method for class 'step_image_gabor'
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

- scales:

  The number of center frequencies, a whole number of at least 1.
  Defaults to 4. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_gabor_scales()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md).

- orientations:

  The number of angles, a whole number of at least 2. Defaults to 6. It
  can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_gabor_orientations()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md).

- min_frequency:

  The lowest center frequency in cycles per pixel, a number from 0.001
  to 0.5. It must be smaller than `max_frequency` when there is more
  than one scale, and is not used with one scale. Defaults to 0.05.

- max_frequency:

  The highest center frequency in cycles per pixel, a number from 0.001
  to 0.5. Defaults to 0.4. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_gabor_max_frequency()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md).

- statistics:

  The statistics of the magnitude of the response to compute, `"mean"`
  and `"sd"`. Defaults to both.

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

  A `step_image_gabor` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"gabor_s1_o1_mean"`) and `id`.

## Details

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

![A strip of one photo, the original first and then four gray images of
the response of a Gabor filter at one scale to it, for the orientations
0, 45, 90 and 135 degrees. The vertical cable in the photo responds most
at 0 degrees, and the bird at the diagonal
angles.](figures/step-image-gabor.png)

## The algorithm

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md))
and its mean is removed, so a constant image gives no response. The
filters are applied in the frequency domain, with the image mirrored at
its edges so that the filtering does not wrap around.

A filter is a Gaussian in frequency, centered at the frequency `W` along
an angle and elongated across it, with its peak scaled to 1:
`exp(-((u' - W)^2 / sigma_u^2 + v'^2 / sigma_v^2) / 2)`, where `u'` and
`v'` are the frequencies along and across the angle. Only the Gaussian
at `W` is used, and not its mirror image at `-W`, so the response is
complex and its magnitude is the local strength of the pattern at that
frequency and angle, and not its sign or phase. In the image, the filter
is a cosine wave of frequency `W` along the angle, under a Gaussian
window.

The bank follows Manjunath and Ma (1996). There are `scales` center
frequencies from `min_frequency` to `max_frequency` cycles per pixel,
each a factor `a = (max_frequency / min_frequency)^(1 / (scales - 1))`
above the one before, and `orientations` angles `n * 180 / orientations`
degrees, `n` from 0, counterclockwise from the horizontal axis. The
angle is the direction the wave changes in, so 0 degrees responds to
vertical stripes and 90 degrees to horizontal stripes. With `a`, the
widths of the highest filter are

`sigma_u = (a - 1) * max_frequency / ((a + 1) * sqrt(2 * log(2)))`

\`sigma_v = tan(pi / (2 \* orientations)) \* sqrt(max_frequency^2 / (2
\* log(2))

- sigma_u^2)\`

and those of the other scales are in proportion to their center
frequency. These are chosen so that the contours where neighboring
filters drop to half their peak touch, in frequency and in angle, so the
bank covers the plane of frequencies with little overlap. A bank with
one scale has no neighbor in frequency, and uses `a = 2`.

The `statistics` of the magnitude of the response, over the pixels of
the image, are the features: the mean, the strength of the pattern, and
the standard deviation, how much it varies over the image.

## Columns

There are `scales * orientations * length(statistics)` columns, named
`<column>_gabor_s<scale>_o<orientation>_<statistic>`, for example
`path_gabor_s1_o1_mean`. Scale 1 is the lowest frequency, and the
numbers are zero-padded to the width of the largest. The columns are
ordered by scale, then orientation, then statistic. They depend on the
arguments only, and not on the size of the images.

A frequency of 0.05 cycles per pixel needs 20 pixels for one cycle, so a
small image has no real information at low frequencies. Use
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
to give the images a size that fits the frequencies, for example 64
pixels or more for the defaults.

A missing or unreadable image gives `NA` for every new column in that
row. Images are coerced to the contract learned from the training set,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## References

Manjunath, B. S. and Ma, W. Y. (1996). Texture features for browsing and
retrieval of image data. IEEE Transactions on Pattern Analysis and
Machine Intelligence, 18(8), 837-842.

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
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
  step_image_gabor(path, scales = 2, orientations = 4)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 17
#>    label       path_gabor_s1_o1_mean path_gabor_s1_o1_sd
#>    <fct>                       <dbl>               <dbl>
#>  1 annual_crop               0.0499             0.0200  
#>  2 annual_crop              NA                 NA       
#>  3 annual_crop               0.00893            0.00576 
#>  4 annual_crop               0.00959            0.00469 
#>  5 annual_crop               0.0182             0.0129  
#>  6 forest                    0.00171            0.00110 
#>  7 forest                    0.00432            0.00337 
#>  8 forest                    0.00245            0.00162 
#>  9 forest                    0.00309            0.00224 
#> 10 forest                    0.00157            0.000846
#> # ℹ 40 more rows
#> # ℹ 14 more variables: path_gabor_s1_o2_mean <dbl>,
#> #   path_gabor_s1_o2_sd <dbl>, path_gabor_s1_o3_mean <dbl>,
#> #   path_gabor_s1_o3_sd <dbl>, path_gabor_s1_o4_mean <dbl>,
#> #   path_gabor_s1_o4_sd <dbl>, path_gabor_s2_o1_mean <dbl>,
#> #   path_gabor_s2_o1_sd <dbl>, path_gabor_s2_o2_mean <dbl>,
#> #   path_gabor_s2_o2_sd <dbl>, path_gabor_s2_o3_mean <dbl>, …
```

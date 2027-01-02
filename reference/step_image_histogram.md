# Color histograms of image channels

`step_image_histogram()` creates a recipe step that computes a binned
histogram of each color channel of an image.

## Usage

``` r
step_image_histogram(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  bins = 16,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_histogram")
)

# S3 method for class 'step_image_histogram'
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

- bins:

  The number of bins of each channel, a whole number from 1 to 256.
  Defaults to 16. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_bins()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_bins.md).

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

  A `step_image_histogram` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
bin, such as `"bin01"`), `channel` (`"r"`, `"g"`, `"b"` or `"gray"`, and
`NA` until the recipe is trained) and `id`.

## Details

The new columns are named `<column>_<channel>_bin<NN>`, for example
`path_r_bin01` and `path_b_bin16`. The channel is `r`, `g` and `b` for a
color contract and `gray` for a grayscale contract, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).
The bin number is zero-padded to the same width, and the columns are
ordered by channel, then by bin from dark to bright.

The `bins` bins have equal width and span the fixed range 0 to 1 of the
unit-range pixel values, so the histograms of different images are
comparable. The last bin includes the value 1. Each value is the
proportion of the pixels of the channel in that bin, so the values of a
channel sum to

1.  The histogram is of the pixel intensities themselves: a
    normalization recorded by
    [`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
    is not applied, because it moves the values out of the range 0 to 1.

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored.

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
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
[`step_image_glcm()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md),
[`step_image_grayscale()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_grayscale.md),
[`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md),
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

# A missing path gives missing histograms
tiles$path[2] <- NA

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_histogram(path, bins = 4)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 13
#>    label    path_r_bin1 path_r_bin2 path_r_bin3 path_r_bin4 path_g_bin1
#>    <fct>          <dbl>       <dbl>       <dbl>       <dbl>       <dbl>
#>  1 annual_…    0.0493      0.188          0.113     0.650       0      
#>  2 annual_…   NA          NA             NA        NA          NA      
#>  3 annual_…    0.000244    0.517          0.479     0.00366     0      
#>  4 annual_…    0.0989      0.435          0.466     0           0      
#>  5 annual_…    0.683       0.132          0.184     0.00171     0      
#>  6 forest      1.000       0.000244       0         0           0.318  
#>  7 forest      0.968       0.0320         0         0           0.00146
#>  8 forest      1           0              0         0           0.630  
#>  9 forest      0.999       0.000977       0         0           0.976  
#> 10 forest      1           0              0         0           0.00439
#> # ℹ 40 more rows
#> # ℹ 7 more variables: path_g_bin2 <dbl>, path_g_bin3 <dbl>,
#> #   path_g_bin4 <dbl>, path_b_bin1 <dbl>, path_b_bin2 <dbl>,
#> #   path_b_bin3 <dbl>, path_b_bin4 <dbl>
```

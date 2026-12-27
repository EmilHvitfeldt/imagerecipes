# Summary statistics of image channels

`step_image_summary()` creates a recipe step that computes summary
statistics of each color channel of an image: the mean, the standard
deviation, percentiles and the entropy. It is an extraction step: the
new columns are predictors, and pixels are decoded for the duration of
the step and not stored.

## Usage

``` r
step_image_summary(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  stats = c("mean", "sd", "percentile", "entropy"),
  probs = c(0.1, 0.5, 0.9),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_summary")
)

# S3 method for class 'step_image_summary'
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

- stats:

  The statistics to compute, any of `"mean"`, `"sd"`, `"percentile"` and
  `"entropy"`. Defaults to all four.

- probs:

  The probabilities of the percentiles, numbers between 0 and 1 without
  duplicates. Defaults to `c(0.1, 0.5, 0.9)`. Only used when `stats`
  includes `"percentile"`.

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

  A `step_image_summary` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
statistic, such as `"mean"` or `"p50"`), `channel` (`"r"`, `"g"`, `"b"`
or `"gray"`, and `NA` until the recipe is trained) and `id`.

## Details

The new columns are named `<column>_<channel>_<feature>`, for example
`path_r_mean`, `path_g_p50` and `path_b_entropy`. The channel is `r`,
`g` and `b` for a color contract and `gray` for a grayscale contract,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).
Percentiles are named by their percent, zero-padded to the same width
(`p05`, `p50`), and a fractional percent uses an underscore (`p2_5`).
The columns are ordered by channel, then by feature: mean, standard
deviation, percentiles from low to high, and entropy.

All statistics are computed on unit-range pixel values, with the
normalization recorded by
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
applied when there is one. The standard deviation is the sample standard
deviation, so it is `NA` for an image with a single pixel. Percentiles
use [`stats::quantile()`](https://rdrr.io/r/stats/quantile.html) with
its default type 7. The entropy is the Shannon entropy in bits of a
256-bin histogram of the channel. The bins span the minimum and maximum
of that channel in that image, so it does not change with a
normalization, and a constant channel has an entropy of 0.

A missing or unreadable image gives `NA` for every new column in that
row. Images are coerced to the contract learned from the training set,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## See also

Other image steps:
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md),
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)

## Examples

``` r
library(recipes)

paths <- tempfile(fileext = c(".png", ".png"))
magick::image_write(magick::image_blank(8, 6, color = "tomato"), paths[[1]])
magick::image_write(magick::image_blank(8, 6, color = "steelblue"), paths[[2]])
dat <- data.frame(path = c(paths, NA), y = 1:3)

rec <- recipe(y ~ path, data = dat) |>
  step_image_read(path) |>
  step_image_summary(path, stats = c("mean", "percentile"), probs = 0.5)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 3 × 7
#>       y path_r_mean path_r_p50 path_g_mean path_g_p50 path_b_mean
#>   <int>       <dbl>      <dbl>       <dbl>      <dbl>       <dbl>
#> 1     1       1          1           0.388      0.388       0.278
#> 2     2       0.275      0.275       0.510      0.510       0.706
#> 3     3      NA         NA          NA         NA          NA    
#> # ℹ 1 more variable: path_b_p50 <dbl>
```

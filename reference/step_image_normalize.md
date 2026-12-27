# Normalize images by channel

`step_image_normalize()` creates a recipe step that records per-channel
normalization constants on an image column. It does not rewrite pixels:
the constants are stored on the column and applied when the pixels are
used, by later steps such as
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)
and by
[`image_array()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md).
The column keeps its native depth, and references stay references.

## Usage

``` r
step_image_normalize(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("channel", "image", "scale", "imagenet", "clip"),
  background = "white",
  coercion = c("silent", "warn"),
  stats = NULL,
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_normalize")
)

# S3 method for class 'step_image_normalize'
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

- method:

  How to normalize: `"channel"` (the default), `"image"`, `"scale"`,
  `"imagenet"` or `"clip"`. See the Methods section.

- background:

  The color to composite alpha channels onto, any color R knows.
  Defaults to `"white"`. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- coercion:

  What to do when images are coerced to the contract: `"silent"` (the
  default) or `"warn"` for one warning per column. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- stats:

  A list of per-column normalization constants. This is a placeholder
  and will be populated once
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used.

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

- skip:

  A logical. Should the step be skipped when the recipe is baked by
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)?

- id:

  A character string that is unique to this step to identify it.

- x:

  A `step_image_normalize` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `method`,
`channel` (`"r"`, `"g"`, `"b"` or `"gray"`, and `NA` until the recipe is
trained or for `"image"`), `mean`, `sd` and `id`.

## Methods

- `"channel"` learns the mean and standard deviation of each channel
  from the training images.

- `"image"` standardizes each image by its own channel means and
  standard deviations. Nothing is learned.

- `"scale"` only scales to the unit range, which pixels already are when
  they are used. It records a mean of 0 and a standard deviation of 1.

- `"imagenet"` and `"clip"` use the constants of the encoder with that
  name. They need a color contract, so the step errors for grayscale
  images.

## Estimation

The constants of `"channel"` are computed on unit-range pixels, one
image at a time, so the training images are never held in memory
together. The variance is combined across images with a numerically
stable update. The standard deviation is the population standard
deviation. A channel with a standard deviation below `1e-6` is constant,
and it is centered but not scaled. Missing and unreadable images are
ignored.

## Where to put the step

Put this step last. Constants are computed from the pixels as they are
at this point in the recipe, and a nonlinear step after it would see the
raw pixels, not the normalized ones. A column that already has constants
can't be normalized again, and image columns with different constants
can't be combined.

## See also

Other image steps:
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

paths <- tempfile(fileext = c(".png", ".png"))
magick::image_write(magick::image_blank(8, 6, color = "tomato"), paths[[1]])
magick::image_write(magick::image_blank(8, 6, color = "steelblue"), paths[[2]])
dat <- data.frame(path = paths, y = 1:2)

rec <- recipe(y ~ path, data = dat) |>
  step_image_read(path) |>
  step_image_normalize(path)

prepped <- prep(rec)
tidy(prepped, number = 2)
#> # A tibble: 3 × 6
#>   terms method  channel  mean     sd id                   
#>   <chr> <chr>   <chr>   <dbl>  <dbl> <chr>                
#> 1 path  channel r       0.637 0.363  image_normalize_UUEdL
#> 2 path  channel g       0.449 0.0608 image_normalize_UUEdL
#> 3 path  channel b       0.492 0.214  image_normalize_UUEdL
bake(prepped, new_data = NULL)$path
#> <image[2]>
#> norm: mean = (0.637, 0.449, 0.492), sd = (0.363, 0.061, 0.214)
#> [1] ref: file1a074266abe9.png ref: file1a075eb42b2f.png
```

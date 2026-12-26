# Resize images

`step_image_resize()` creates a recipe step that resizes images to a
fixed size. The aspect ratio is not preserved.

## Usage

``` r
step_image_resize(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  width = 32,
  height = 32,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_resize")
)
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

- width, height:

  The width and height in pixels to resize to.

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

- skip:

  A logical. Should the step be skipped when the recipe is baked by
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)?

- id:

  A character string that is unique to this step to identify it.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations.

## Details

A missing or unreadable image gives a missing image for that row. Images
are coerced to the contract learned from the training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## See also

Other image steps:
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md),
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

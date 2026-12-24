# Shared parameter documentation

Shared parameter documentation

## Arguments

- role:

  For model terms created by this step, what analysis role should they
  be assigned? Steps that modify columns in place use `NA`, and steps
  that create columns use `"predictor"`.

- columns:

  A character string of the selected variable names. This field is a
  placeholder and will be populated once
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used.

- keep_original_cols:

  A logical to keep the original image columns used to create the new
  columns. Defaults to `FALSE`.

- image_columns:

  One or more selector functions to choose which image columns are
  affected by the step. The selected columns must be image columns, see
  [`all_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/all_image.md).
  Elements that are missing or can't be read give a missing image or
  `NA` features for that row, never an error.

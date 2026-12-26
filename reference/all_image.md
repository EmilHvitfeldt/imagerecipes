# Select image columns

`all_image()` selects all `image` columns, regardless of role.
`all_image_predictors()` selects all `image` columns that have the
`"predictor"` role.

## Usage

``` r
all_image()

all_image_predictors()
```

## Value

A selector function for use in recipe steps.

## Details

recipes types an `image` column as `"other"`, which would also match any
other list-column. These selectors match on the `image` class instead.

## See also

[`recipes::has_role()`](https://recipes.tidymodels.org/reference/has_role.html),
[`recipes::has_type()`](https://recipes.tidymodels.org/reference/has_role.html)

## Examples

``` r
library(recipes)

path <- tempfile(fileext = ".png")
magick::image_write(magick::image_read("logo:"), path, format = "png")
dat <- data.frame(y = 1, path = path)

rec <- recipe(y ~ path, data = dat) |>
  step_image_read(path) |>
  prep()

recipes_eval_select(
  rlang::quos(all_image_predictors()),
  data = bake(rec, new_data = NULL),
  info = summary(rec)
)
#>   path 
#> "path" 
```

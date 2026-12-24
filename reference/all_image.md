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

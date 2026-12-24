
<!-- README.md is generated from README.Rmd. Please edit that file -->

# imagerecipes

<!-- badges: start -->

[![R-CMD-check](https://github.com/EmilHvitfeldt/imagerecipes/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/EmilHvitfeldt/imagerecipes/actions/workflows/R-CMD-check.yaml)
[![Codecov test
coverage](https://codecov.io/gh/EmilHvitfeldt/imagerecipes/graph/badge.svg)](https://app.codecov.io/gh/EmilHvitfeldt/imagerecipes)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://lifecycle.r-lib.org/articles/stages.html#experimental)
<!-- badges: end -->

imagerecipes contains extra steps for the
[recipes](https://recipes.tidymodels.org/) package for preprocessing
image data. It is an extension package in the same vein as
[textrecipes](https://textrecipes.tidymodels.org/),
[embed](https://embed.tidymodels.org/), and
[themis](https://themis.tidymodels.org/).

Images live in a data frame column. Reading a file path only makes a
reference, and pixels are decoded one image at a time when a step needs
them.

## Installation

You can install the development version of imagerecipes from
[GitHub](https://github.com/) with:

``` r
# install.packages("pak")
pak::pak("EmilHvitfeldt/imagerecipes")
```

## Example

``` r
library(imagerecipes)
library(recipes)

path <- tempfile(fileext = ".png")
magick::image_write(magick::image_blank(64, 48, "steelblue"), path)
df <- data.frame(path = path)

rec <- recipe(~path, data = df) |>
  step_image_read(path) |>
  step_image_resize(path, width = 16, height = 16)

bake(prep(rec), new_data = NULL)
#> # A tibble: 1 × 1
#>             path
#>            <img>
#> 1 px: 16x16x3 u8
```

## Code of Conduct

Please note that the imagerecipes project is released with a
[Contributor Code of
Conduct](https://contributor-covenant.org/version/2/0/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.

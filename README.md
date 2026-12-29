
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

The goal is to turn images into features, using steps that fit into the
recipes framework, so they can be combined with other preprocessing
steps and used in modeling workflows. If you want to do “real” image
work, such as image classification or segmentation, you will likely need
a different tool, for example a deep learning framework.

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

nature <- image_example_data("nature")
table(nature$label)
#> 
#>   birds   fungi insects  plants 
#>       6       6       6       6
```

The package ships small example sets of images, see
`?image_example_data`. `image_plot()` shows images in a grid.

``` r
image_plot(nature$path, labels = nature$label, ncol = 6, max = 24)
```

<img src="man/figures/README-nature-plot-1.png" alt="" width="100%" />

Read the files, and resize them to the same size, padding the short side
with grey:

``` r
rec <- recipe(label ~ path, data = nature) |>
  step_image_read(path) |>
  step_image_resize(
    path,
    width = 32,
    height = 32,
    fit = "pad",
    background = "grey70"
  )

resized <- bake(prep(rec), new_data = NULL)
resized
#> # A tibble: 24 × 2
#>              path label
#>             <img> <fct>
#>  1 px: 32x32x3 u8 birds
#>  2 px: 32x32x3 u8 birds
#>  3 px: 32x32x3 u8 birds
#>  4 px: 32x32x3 u8 birds
#>  5 px: 32x32x3 u8 birds
#>  6 px: 32x32x3 u8 birds
#>  7 px: 32x32x3 u8 fungi
#>  8 px: 32x32x3 u8 fungi
#>  9 px: 32x32x3 u8 fungi
#> 10 px: 32x32x3 u8 fungi
#> # ℹ 14 more rows
```

``` r
image_plot(resized$path, labels = resized$label, ncol = 6, max = 24)
```

<img src="man/figures/README-resized-plot-1.png" alt="" width="100%" />

## Code of Conduct

Please note that the imagerecipes project is released with a
[Contributor Code of
Conduct](https://contributor-covenant.org/version/2/0/CODE_OF_CONDUCT.html).
By contributing to this project, you agree to abide by its terms.

# Image vectors

An `image` vector holds one element per row. Each element is either a
reference (a file path, nothing decoded) or pixels (an array with
dimensions height, width and channels, stored at its native depth). `NA`
is a missing image.

## Usage

``` r
new_image(x = list(), norm = NULL)

image_ref(x)

is_image(x)
```

## Arguments

- x:

  A list for `new_image()`, a character vector of paths for
  `image_ref()`.

## Value

An `imagerecipes_image` vector.

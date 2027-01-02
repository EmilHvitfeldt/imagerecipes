# tunable methods for imagerecipes

These functions define what parameters *can* be tuned for specific
steps. They also define the recommended objects from the `dials` package
that can be used to generate new parameter values and other
characteristics.

## Usage

``` r
# S3 method for class 'step_image_contrast'
tunable(x, ...)

# S3 method for class 'step_image_denoise'
tunable(x, ...)

# S3 method for class 'step_image_edge_map'
tunable(x, ...)

# S3 method for class 'step_image_edges'
tunable(x, ...)

# S3 method for class 'step_image_fft'
tunable(x, ...)

# S3 method for class 'step_image_gabor'
tunable(x, ...)

# S3 method for class 'step_image_glcm'
tunable(x, ...)

# S3 method for class 'step_image_hash'
tunable(x, ...)

# S3 method for class 'step_image_histogram'
tunable(x, ...)

# S3 method for class 'step_image_hog'
tunable(x, ...)

# S3 method for class 'step_image_lbp'
tunable(x, ...)

# S3 method for class 'step_image_resize'
tunable(x, ...)

# S3 method for class 'step_image_sharpen'
tunable(x, ...)
```

## Arguments

- x:

  A recipe step object

- ...:

  Not used.

## Value

A tibble object.

# S3 methods for tracking which additional packages are needed for steps.

Recipe-adjacent packages always list themselves as a required package so
that the steps can function properly within parallel processing schemes.

## Usage

``` r
# S3 method for class 'step_image_read'
required_pkgs(x, ...)

# S3 method for class 'step_image_resize'
required_pkgs(x, ...)

# S3 method for class 'step_image_normalize'
required_pkgs(x, ...)

# S3 method for class 'step_image_summary'
required_pkgs(x, ...)

# S3 method for class 'step_image_quality'
required_pkgs(x, ...)

# S3 method for class 'step_image_metadata'
required_pkgs(x, ...)

# S3 method for class 'step_image_histogram'
required_pkgs(x, ...)

# S3 method for class 'step_image_hog'
required_pkgs(x, ...)

# S3 method for class 'step_image_hash'
required_pkgs(x, ...)

# S3 method for class 'step_image_lbp'
required_pkgs(x, ...)

# S3 method for class 'step_image_glcm'
required_pkgs(x, ...)

# S3 method for class 'step_image_fft'
required_pkgs(x, ...)

# S3 method for class 'step_image_gabor'
required_pkgs(x, ...)

# S3 method for class 'step_image_edges'
required_pkgs(x, ...)

# S3 method for class 'step_image_edge_map'
required_pkgs(x, ...)

# S3 method for class 'step_image_grayscale'
required_pkgs(x, ...)

# S3 method for class 'step_image_contrast'
required_pkgs(x, ...)

# S3 method for class 'step_image_denoise'
required_pkgs(x, ...)

# S3 method for class 'step_image_sharpen'
required_pkgs(x, ...)
```

## Arguments

- x:

  A recipe step

- ...:

  Not used.

## Value

A character vector

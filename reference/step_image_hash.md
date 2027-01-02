# Perceptual hashes of images

`step_image_hash()` creates a recipe step that computes the perceptual
hash of an image: a short fingerprint that is similar for images that
look alike, even after resizing, small edits or recompression.

## Usage

``` r
step_image_hash(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  method = c("difference", "average", "perceptual", "wavelet"),
  size = 8,
  output = c("bits", "string"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_hash")
)

# S3 method for class 'step_image_hash'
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
  be assigned? Defaults to `"predictor"`.

- trained:

  A logical to indicate if the quantities for preprocessing have been
  estimated.

- method:

  The hash: `"difference"` (the default), `"average"`, `"perceptual"` or
  `"wavelet"`.

- size:

  The side of the hash in bits, a whole number from 2 to 32, so the hash
  has `size^2` bits. Defaults to 8, 64 bits. It can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html),
  see
  [`image_hash_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hash_size.md).

- output:

  What to return: `"bits"` (the default) for one 0 or 1 column for each
  bit, or `"string"` for one column with all bits as a string.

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

- keep_original_cols:

  A logical to keep the original variables in the output. Defaults to
  `FALSE`.

- skip:

  A logical. Should the step be skipped when the recipe is baked by
  [`recipes::bake()`](https://recipes.tidymodels.org/reference/bake.html)?

- id:

  A character string that is unique to this step to identify it.

- x:

  A `step_image_hash` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
name of the feature, such as `"dhash_01"`, or `"dhash"` for
`output = "string"`) and `id`.

## Details

This is not feature hashing. Steps that hash categories or words into a
fixed number of columns spread values over columns at random to save
space. A perceptual hash is computed from the content of one image, and
similar images have similar bits.

![A strip of one photo, the original first and then the 8 by 8 bits of
its difference, average, perceptual and wavelet hashes drawn as black
and white grids.](figures/step-image-hash.png)

## The algorithms

The image is converted to gray (color uses the Rec. 709 luma weights,
see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md))
and scaled by averaging the pixels it covers. Every hash has `size^2`
bits, ordered by row, and a bit is 1 only when a value is larger than
its threshold by more than a small tolerance. A constant image therefore
has all bits 0, except for the first bit of the perceptual hash, which
is 1 unless the image is all black.

- `"difference"` scales the image to `size` rows and `size + 1` columns.
  A bit is 1 where a pixel is brighter than its left neighbor. It
  follows the gradient across the image and does not change when the
  brightness or contrast is scaled by a positive factor or shifted, as
  long as the values stay in range. Inverting the image flips the
  direction of every gradient.

- `"average"` scales the image to `size` by `size` pixels. A bit is 1
  where a pixel is brighter than the mean of all pixels.

- `"perceptual"` scales the image to `4 * size` by `4 * size` pixels and
  takes its discrete cosine transform (type II, without normalization).
  The lowest `size` by `size` frequencies are kept, and a bit is 1 where
  a coefficient is larger than the median of them. The first coefficient
  is the mean brightness and is large, so it is left out of the median,
  but it still gets a bit.

- `"wavelet"` scales the image to `8 * size` by `8 * size` pixels and
  keeps the low-pass band of three levels of the Haar transform, `size`
  by `size` values. A bit is 1 where a value is larger than the median
  of them. Since the low-pass band of the Haar transform is a local
  mean, this is close to the average hash with the median as threshold.

Hashes from different `method`s are not comparable, and neither are the
hashes of other software, since the result depends on how the image is
scaled. Compare two hashes by the number of bits that differ (the
Hamming distance): the lower, the more alike the images.

## The new columns

With `output = "bits"` there are `size^2` integer columns of 0 and 1,
named `<column>_<hash>_<NN>`, for example `path_dhash_01` to
`path_dhash_64`. The hash is `ahash` for `"average"`, `dhash` for
`"difference"`, `phash` for `"perceptual"` and `whash` for `"wavelet"`,
and the number is zero-padded to the width of the number of bits.

With `output = "string"` there is one character column, named
`<column>_<hash>` such as `path_dhash`, with the bits as a string of 0s
and 1s of `size^2` characters. It is useful to find duplicates or to
join on, and keeps the role given by `role` even though it is not a
number, so change the role if it should not be a model input.

This is an extraction step: the new columns are predictors, and pixels
are decoded for the duration of the step and not stored. The images do
not need to have the same size, since each is scaled before hashing. A
missing or unreadable image gives `NA` for every new column in that row.
Images are coerced to the contract learned from the training set, see
[`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

## See also

Other image steps:
[`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
[`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
[`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
[`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
[`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
[`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
[`step_image_glcm()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md),
[`step_image_grayscale()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_grayscale.md),
[`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md),
[`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md),
[`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md),
[`step_image_metadata()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_metadata.md),
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md),
[`step_image_quality()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_quality.md),
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

tiles <- image_example_data("tiles")

# A missing path gives missing hashes
tiles$path[2] <- NA

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_hash(path, method = "average", size = 4)

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 17
#>    label       path_ahash_01 path_ahash_02 path_ahash_03 path_ahash_04
#>    <fct>               <int>         <int>         <int>         <int>
#>  1 annual_crop             1             0             1             0
#>  2 annual_crop            NA            NA            NA            NA
#>  3 annual_crop             1             0             0             0
#>  4 annual_crop             0             1             0             0
#>  5 annual_crop             0             0             0             0
#>  6 forest                  0             0             1             1
#>  7 forest                  1             1             1             0
#>  8 forest                  0             0             0             0
#>  9 forest                  1             0             0             1
#> 10 forest                  1             1             1             0
#> # ℹ 40 more rows
#> # ℹ 12 more variables: path_ahash_05 <int>, path_ahash_06 <int>,
#> #   path_ahash_07 <int>, path_ahash_08 <int>, path_ahash_09 <int>,
#> #   path_ahash_10 <int>, path_ahash_11 <int>, path_ahash_12 <int>,
#> #   path_ahash_13 <int>, path_ahash_14 <int>, path_ahash_15 <int>,
#> #   path_ahash_16 <int>

# The hash as one string, for example to find duplicates
recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_hash(path, output = "string") |>
  prep() |>
  bake(new_data = NULL)
#> # A tibble: 50 × 2
#>    label       path_dhash                                              
#>    <fct>       <chr>                                                   
#>  1 annual_crop 0001100100110001011000001011100100111011001000110111011…
#>  2 annual_crop NA                                                      
#>  3 annual_crop 0000101101000110011100000011000101100100000011001000110…
#>  4 annual_crop 0011000111010000001110001100111011100001011111000111111…
#>  5 annual_crop 1000001110000001110000011110000011100110110111001111110…
#>  6 forest      0100111010101100011111100101110101011010100111000010111…
#>  7 forest      0001100000110010010011111001011000110100001001100100111…
#>  8 forest      0100100011110011010001010101110111011010110101101100011…
#>  9 forest      1000011100010101101011000011100110100010001101010011011…
#> 10 forest      1001100011000000111010000010010101110100111001000110011…
#> # ℹ 40 more rows
```

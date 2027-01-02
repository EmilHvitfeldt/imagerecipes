# Normalize images by channel

`step_image_normalize()` creates a recipe step that records per-channel
normalization constants on an image column. It does not rewrite pixels:
the constants are stored on the column and applied when the pixels are
used, by later steps such as
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)
and by
[`image_array()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md).
The column keeps its native depth, and references stay references.

## Usage

``` r
step_image_normalize(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("channel", "image", "scale", "imagenet", "clip"),
  background = "white",
  coercion = c("silent", "warn"),
  stats = NULL,
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_normalize")
)

# S3 method for class 'step_image_normalize'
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
  be assigned? Steps that modify columns in place use `NA`.

- trained:

  A logical to indicate if the quantities for preprocessing have been
  estimated.

- method:

  How to normalize: `"channel"` (the default), `"image"`, `"scale"`,
  `"imagenet"` or `"clip"`. See the Methods section.

- background:

  The color to composite alpha channels onto, any color R knows.
  Defaults to `"white"`. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- coercion:

  What to do when images are coerced to the contract: `"silent"` (the
  default) or `"warn"` for one warning per column. See
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).

- stats:

  A list of per-column normalization constants. This is a placeholder
  and will be populated once
  [`recipes::prep()`](https://recipes.tidymodels.org/reference/prep.html)
  is used.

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

- x:

  A `step_image_normalize` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `method`,
`channel` (`"r"`, `"g"`, `"b"` or `"gray"`, and `NA` until the recipe is
trained or for `"image"`), `mean`, `sd` and `id`.

## Methods

- `"channel"` learns the mean and standard deviation of each channel
  from the training images.

- `"image"` standardizes each image by its own channel means and
  standard deviations. Nothing is learned.

- `"scale"` only scales to the unit range, which pixels already are when
  they are used. It records a mean of 0 and a standard deviation of 1.

- `"imagenet"` and `"clip"` use the constants of the encoder with that
  name. They need a color contract, so the step errors for grayscale
  images.

## Estimation

The constants of `"channel"` are computed on unit-range pixels, one
image at a time, so the training images are never held in memory
together. The variance is combined across images with a numerically
stable update. The standard deviation is the population standard
deviation. A channel with a standard deviation below `1e-6` is constant,
and it is centered but not scaled. Missing and unreadable images are
ignored.

## Where to put the step

Put this step last. Constants are computed from the pixels as they are
at this point in the recipe, and a nonlinear step after it would see the
raw pixels, not the normalized ones. A column that already has constants
can't be normalized again, and image columns with different constants
can't be combined.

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
[`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md),
[`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md),
[`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md),
[`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md),
[`step_image_metadata()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_metadata.md),
[`step_image_quality()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_quality.md),
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md),
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
[`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)

## Examples

``` r
library(recipes)

tiles <- image_example_data("tiles")

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_normalize(path)

prepped <- prep(rec)
tidy(prepped, number = 2)
#> # A tibble: 3 × 6
#>   terms method  channel  mean    sd id                   
#>   <chr> <chr>   <chr>   <dbl> <dbl> <chr>                
#> 1 path  channel r       0.347 0.195 image_normalize_mQjeF
#> 2 path  channel g       0.386 0.134 image_normalize_mQjeF
#> 3 path  channel b       0.406 0.115 image_normalize_mQjeF
bake(prepped, new_data = NULL)$path
#> <image[50]>
#> norm: mean = (0.347, 0.386, 0.406), sd = (0.195, 0.134, 0.115)
#>  [1] ref: annual_crop_00108.jpg          
#>  [2] ref: annual_crop_01764.jpg          
#>  [3] ref: annual_crop_02291.jpg          
#>  [4] ref: annual_crop_02530.jpg          
#>  [5] ref: annual_crop_02704.jpg          
#>  [6] ref: forest_01262.jpg               
#>  [7] ref: forest_01440.jpg               
#>  [8] ref: forest_01567.jpg               
#>  [9] ref: forest_02828.jpg               
#> [10] ref: forest_02976.jpg               
#> [11] ref: herbaceous_vegetation_00031.jpg
#> [12] ref: herbaceous_vegetation_00146.jpg
#> [13] ref: herbaceous_vegetation_01743.jpg
#> [14] ref: herbaceous_vegetation_02068.jpg
#> [15] ref: herbaceous_vegetation_02398.jpg
#> [16] ref: highway_00117.jpg              
#> [17] ref: highway_00611.jpg              
#> [18] ref: highway_01042.jpg              
#> [19] ref: highway_02228.jpg              
#> [20] ref: highway_02333.jpg              
#> [21] ref: industrial_00683.jpg           
#> [22] ref: industrial_01067.jpg           
#> [23] ref: industrial_01450.jpg           
#> [24] ref: industrial_01629.jpg           
#> [25] ref: industrial_01891.jpg           
#> [26] ref: pasture_00071.jpg              
#> [27] ref: pasture_00500.jpg              
#> [28] ref: pasture_00730.jpg              
#> [29] ref: pasture_01055.jpg              
#> [30] ref: pasture_01988.jpg              
#> [31] ref: permanent_crop_00793.jpg       
#> [32] ref: permanent_crop_01848.jpg       
#> [33] ref: permanent_crop_02077.jpg       
#> [34] ref: permanent_crop_02154.jpg       
#> [35] ref: permanent_crop_02262.jpg       
#> [36] ref: residential_00138.jpg          
#> [37] ref: residential_01175.jpg          
#> [38] ref: residential_01360.jpg          
#> [39] ref: residential_01503.jpg          
#> [40] ref: residential_01723.jpg          
#> [41] ref: river_00399.jpg                
#> [42] ref: river_00423.jpg                
#> [43] ref: river_00544.jpg                
#> [44] ref: river_00693.jpg                
#> [45] ref: river_02263.jpg                
#> [46] ref: sea_lake_00477.jpg             
#> [47] ref: sea_lake_00679.jpg             
#> [48] ref: sea_lake_01114.jpg             
#> [49] ref: sea_lake_02328.jpg             
#> [50] ref: sea_lake_02528.jpg             
```

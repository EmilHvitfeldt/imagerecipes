# File and EXIF metadata of images

`step_image_metadata()` creates a recipe step that extracts file and
EXIF metadata from the original image files: the size, the format, the
bit depth, the camera and the settings it used.

## Usage

``` r
step_image_metadata(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  fields = metadata_fields,
  gps = FALSE,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_metadata")
)

# S3 method for class 'step_image_metadata'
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

- fields:

  The metadata to extract, any of `"width"`, `"height"`,
  `"aspect_ratio"`, `"file_size"`, `"format"`, `"bit_depth"`,
  `"camera"`, `"iso"`, `"exposure"`, `"aperture"`, `"focal_length"` and
  `"timestamp"`. Defaults to all of them. GPS is not a field, see `gps`.

- gps:

  A logical. Should the latitude and longitude be extracted? Defaults to
  `FALSE`, see the section on GPS.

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

  A `step_image_metadata` object.

## Value

An updated version of `recipe` with the new step added to the sequence
of any existing operations. When you
[`recipes::tidy()`](https://generics.r-lib.org/reference/tidy.html) this
step, a tibble with columns `terms` (the image column), `value` (the
field, such as `"width"`, or `"latitude"` and `"longitude"` for the GPS)
and `id`.

## Details

This is an extraction step: the new columns are predictors, and the
image column is not modified.

The step reads the original file through the path of the image, so it
works whatever steps came before it, and it describes the file, not the
current pixels. A reference is its own path, and decoded pixels keep the
path they were decoded from. Pixels that did not come from a file, such
as an array given to
[`as_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md),
have no path.

The new columns are named `<column>_<field>`, for example `path_width`
and `path_iso`, in the order of `fields`, followed by the GPS columns.
The fields are:

- `"width"` and `"height"`: the size in pixels with the EXIF orientation
  applied, so they match the decoded pixels and a portrait photo stored
  sideways is taller than wide. Integers.

- `"aspect_ratio"`: the width divided by the height.

- `"file_size"`: the size of the file in bytes.

- `"format"`: the file format, such as `"PNG"` or `"JPEG"`. Character.

- `"bit_depth"`: the bits per sample, `8` or `16`, as the file is
  decoded, see
  [image](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md).
  A 16-bit file whose samples are all exactly 8-bit values is reported
  as `8`. The file is decoded to find it, so leave it out when you don't
  need it. Integer.

- `"camera"`: the make and model of the camera, such as `"Canon EOS 5D"`
  (the make is not repeated when the model already starts with it).
  Character.

- `"iso"`: the ISO speed.

- `"exposure"`: the exposure time in seconds, so 1/250 is `0.004`.

- `"aperture"`: the f-number.

- `"focal_length"`: the focal length in millimeters.

- `"timestamp"`: when the photo was taken, from `DateTimeOriginal` or
  else `CreateDate`. EXIF stores a local wall-clock time with no time
  zone, which is read as UTC. A `POSIXct` column.

The fields `"width"`, `"height"`, `"aspect_ratio"`, `"format"` and
`"bit_depth"` decode each file with magick, which is slow and uses
memory on large data sets, so leave out the ones you don't need.
`"file_size"` and the EXIF fields don't need the whole image: a JPEG is
read at its smallest scale when only these are asked for.

Most models can't use the character and date-time columns as they are,
so they usually need a later step.

The EXIF fields are read with magick, from the `exif:` attributes of the
file, so only the common tags above are available.

## GPS

The location of a photo is a privacy hazard, so it is off by default.
Use `gps = TRUE` to add the columns `<column>_latitude` and
`<column>_longitude`, in signed decimal degrees (south and west are
negative). The location is never taken from the files unless
`gps = TRUE`. Think about who sees the data before you ask for it.

## Missing values

A missing image, a path that doesn't exist or can't be read, and pixels
with no path give `NA` for every new column in that row. A field that a
file does not have, such as the camera of a PNG, is `NA` too. A file
with several frames uses the first, with a warning.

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

# A missing path gives missing metadata
tiles$path[2] <- NA

rec <- recipe(label ~ path, data = tiles) |>
  step_image_read(path) |>
  step_image_metadata(
    path,
    fields = c("width", "height", "aspect_ratio", "file_size", "format")
  )

prep(rec) |>
  bake(new_data = NULL)
#> # A tibble: 50 × 6
#>    label       path_width path_height path_aspect_ratio path_file_size
#>    <fct>            <int>       <int>             <dbl>          <dbl>
#>  1 annual_crop         64          64                 1           4023
#>  2 annual_crop         NA          NA                NA             NA
#>  3 annual_crop         64          64                 1           3429
#>  4 annual_crop         64          64                 1           3704
#>  5 annual_crop         64          64                 1           2933
#>  6 forest              64          64                 1           2258
#>  7 forest              64          64                 1           2708
#>  8 forest              64          64                 1           2752
#>  9 forest              64          64                 1           2829
#> 10 forest              64          64                 1           2941
#> # ℹ 40 more rows
#> # ℹ 1 more variable: path_format <chr>
```

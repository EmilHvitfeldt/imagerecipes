# Image vectors

An `image` vector holds one element per row of a data frame. Each
element is one of:

## Usage

``` r
image_ref(x, orient = TRUE)

as_image(x, ...)

is_image(x)

image_array(x)
```

## Arguments

- x:

  For `image_ref()`, a character vector of file paths or a factor of
  them. For `as_image()`, a character vector or factor of paths, a 3D
  array of pixels, a list whose elements are `NULL`, a path, or a 3D
  array, or an image vector, which is returned unchanged. For
  `image_array()` and `is_image()`, an image vector or any object.

- orient:

  A logical. Should the EXIF orientation flag of a file be applied when
  it is decoded? Defaults to `TRUE`, which can swap the height and width
  of the decoded pixels. Use `FALSE` to decode the stored pixels as they
  are. `as_image()` always uses the default.

- ...:

  Not used.

## Value

`image_ref()` and `as_image()` return an `imagerecipes_image` vector.
`image_array()` returns a numeric array with dimensions
`n x height x width x channels`. `is_image()` returns `TRUE` or `FALSE`.

## Details

- A reference: a file path. Nothing is decoded. A reference can carry
  decode options (`mode`, `orient` and `size`), set by
  [`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md).

- Pixels: an array with dimensions `height x width x channels`, stored
  at its native depth. 8-bit images are `raw`, 16-bit images are
  `integer`, and `double` is only used for float sources, where the
  values are already on the unit range.

- `NULL`, the missing image. [`is.na()`](https://rdrr.io/r/base/NA.html)
  is `TRUE` for it, and it prints as `NA`.

Pixels keep the path they were decoded from as the `"path"` attribute
when they came from a file.

A vector can also carry a `norm` field with normalization constants: a
list with per-channel `mean` and `sd`, or `list(per_image = TRUE)` to
standardize each image by its own channel means and standard deviations.
The constants are recorded by
[`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
and applied at use time, never to the stored pixels, so the column stays
at native depth. A channel with a standard deviation below `1e-6` is
centered but not scaled. Combining image vectors with different `norm`
fields is an error.

`image_array()` exports an image vector for model input. It decodes
references, converts pixels to unit-range doubles, applies `norm` if it
is set, and stacks the result. All images must have the same size and
number of channels, so resize first. It errors when they do not, or when
an image is missing or unreadable. It holds a full-size double copy of
every image, so call it on a resized column.

## Decoding

Files are decoded with magick, one image at a time, and the following
rules apply:

- Grayscale files are decoded to one channel and all other files to
  three. An alpha channel is composited onto a background, white by
  default. Steps have a `background` argument to change it. Use
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)
  to make a column consistent.

- The EXIF orientation flag is applied by default, so a portrait photo
  stored sideways is decoded upright. Use `image_ref(orient = FALSE)` or
  `step_image_read(orient = FALSE)` to turn this off.

- CMYK and other color spaces are converted to sRGB. The conversion is
  lossy.

- Palette (indexed) images are expanded to RGB.

- 16-bit images are kept as 16-bit `integer`. Sources that are not
  16-bit are stored as 8-bit `raw`, and so is a 16-bit image whose
  samples are all exactly 8-bit values, since nothing is lost. Float
  sources are read at the 16-bit quantum depth of ImageMagick and stored
  as 16-bit `integer`.

- Files with several frames (GIF, multi-page TIFF, animated PNG and
  WebP) use the first frame, with a warning.

- A file that is missing or can't be read gives a missing image. Steps
  do not error on it.

## Examples

``` r
x <- image_ref(c("a.png", NA))
x
#> <image[2]>
#> [1] ref: a.png NA        
is.na(x)
#> [1] FALSE  TRUE

px <- array(as.raw(c(0, 128, 255, 10)), dim = c(2, 2, 1))
as_image(list(px, "b.png"))
#> <image[2]>
#> [1] px: 2x2x1 u8 ref: b.png  
```

# Plot images in a grid

`image_plot()` draws images in a grid with base graphics, so examples,
the README and articles can show what the data and the steps produce. It
works on any image input, not only the example data, so it also shows an
image column before and after a step.

## Usage

``` r
image_plot(
  x,
  labels = NULL,
  ncol = NULL,
  max = 16,
  background = "white",
  cex = 0.8
)
```

## Arguments

- x:

  Anything
  [`as_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  accepts: a character vector of file paths, an image vector, a 3D array
  of pixels, or a list of these.

- labels:

  `NULL` for no titles, or a character vector or factor with one label
  for each image (or a single label for all of them).

- ncol:

  The number of columns of the grid. The default picks a grid that is
  close to square.

- max:

  The most images to draw. If `x` has more, the first `max` are drawn
  and a message says so.

- background:

  The color that alpha channels are composited onto. It is also the
  color of the plot area, so transparent images can be shown on a light
  or a dark background. Any color R knows.

- cex:

  The size of the labels, as in
  [`graphics::par()`](https://rdrr.io/r/graphics/par.html).

## Value

`x`, invisibly.

## Details

Images are decoded one at a time, the same way a step decodes them, and
the plot never stores pixels anywhere. Each image keeps its aspect ratio
and is centered in an equal-sized cell, so a column of mixed sizes looks
mixed and a resized column looks uniform. Images are drawn without
smoothing, so tiny images stay crisp.

- Alpha channels are composited onto `background`.

- A missing or unreadable image is drawn as an empty cell with `NA` in
  it. It is not an error.

- Normalization recorded by
  [`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
  is not applied, since it is only applied when a step uses the pixels.
  A normalized column is drawn as the images it holds.

- Only the first `max` images are drawn, with a message, so a large
  column can't take over the session by accident.

`image_plot()` does not open a device. It draws on the current one, so
it works in the console, in knitr output, and between
[`grDevices::png()`](https://rdrr.io/r/grDevices/png.html) and
[`grDevices::dev.off()`](https://rdrr.io/r/grDevices/dev.html). It
restores the graphical parameters it changes.

## Examples

``` r
px <- array(runif(8 * 12 * 3), dim = c(8, 12, 3))
gray <- array(seq(0, 1, length.out = 100), dim = c(10, 10, 1))
image_plot(list(px, gray, NULL), labels = c("color", "gray", "missing"))


# Transparent pixels show the background
rgba <- array(c(rep(c(1, 0, 0), each = 36), rep(0.5, 36)), dim = c(6, 6, 4))
image_plot(list(rgba), background = "black")
```

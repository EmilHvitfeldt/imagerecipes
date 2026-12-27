#' Plot images in a grid
#'
#' `image_plot()` draws images in a grid with base graphics, so examples, the
#' README and articles can show what the data and the steps produce. It works on
#' any image input, not only the example data, so it also shows an image column
#' before and after a step.
#'
#' Images are decoded one at a time, the same way a step decodes them, and the
#' plot never stores pixels anywhere. Each image keeps its aspect ratio and is
#' centered in an equal-sized cell, so a column of mixed sizes looks mixed and a
#' resized column looks uniform. Images are drawn without smoothing, so tiny
#' images stay crisp.
#'
#' * Alpha channels are composited onto `background`.
#' * A missing or unreadable image is drawn as an empty cell with `NA` in it.
#'   It is not an error.
#' * Normalization recorded by [step_image_normalize()] is not applied, since
#'   it is only applied when a step uses the pixels. A normalized column is
#'   drawn as the images it holds.
#' * Only the first `max` images are drawn, with a message, so a large column
#'   can't take over the session by accident.
#'
#' `image_plot()` does not open a device. It draws on the current one, so it
#' works in the console, in knitr output, and between [grDevices::png()] and
#' [grDevices::dev.off()]. It restores the graphical parameters it changes.
#'
#' @param x Anything [as_image()] accepts: a character vector of file paths, an
#'   image vector, a 3D array of pixels, or a list of these.
#' @param labels `NULL` for no titles, or a character vector or factor with one
#'   label for each image (or a single label for all of them).
#' @param ncol The number of columns of the grid. The default picks a grid that
#'   is close to square.
#' @param max The most images to draw. If `x` has more, the first `max` are
#'   drawn and a message says so.
#' @param background The color that alpha channels are composited onto. It is
#'   also the color of the plot area, so transparent images can be shown on a
#'   light or a dark background. Any color R knows.
#' @param cex The size of the labels, as in [graphics::par()].
#'
#' @return `x`, invisibly.
#'
#' @examples
#' px <- array(runif(8 * 12 * 3), dim = c(8, 12, 3))
#' gray <- array(seq(0, 1, length.out = 100), dim = c(10, 10, 1))
#' image_plot(list(px, gray, NULL), labels = c("color", "gray", "missing"))
#'
#' # Transparent pixels show the background
#' rgba <- array(c(rep(c(1, 0, 0), each = 36), rep(0.5, 36)), dim = c(6, 6, 4))
#' image_plot(list(rgba), background = "black")
#' @export
image_plot <- function(
  x,
  labels = NULL,
  ncol = NULL,
  max = 16,
  background = "white",
  cex = 0.8
) {
  input <- x
  x <- as_image(x)
  if (is.factor(labels)) {
    labels <- as.character(labels)
  }
  check_character(labels, allow_null = TRUE, allow_na = TRUE)
  check_number_whole(ncol, min = 1, allow_null = TRUE)
  check_number_whole(max, min = 1, allow_infinite = TRUE)
  check_background(background)
  check_number_decimal(cex, min = 0, allow_infinite = FALSE)
  if (length(x) == 0L) {
    cli::cli_abort("{.arg x} must contain at least one image.")
  }
  if (!is.null(labels) && !length(labels) %in% c(1L, length(x))) {
    cli::cli_abort(
      c(
        "{.arg labels} must have length 1 or the length of {.arg x}.",
        x = "{.arg labels} has length {length(labels)} and {.arg x} has length {length(x)}."
      )
    )
  }

  n_total <- length(x)
  n <- min(n_total, max)
  if (n < n_total) {
    cli::cli_inform(
      "Drawing the first {n} of {n_total} images. Use {.arg max} to draw more."
    )
  }
  elements <- vctrs::vec_data(x)[seq_len(n)]
  if (!is.null(labels)) {
    labels <- rep_len(labels, n_total)[seq_len(n)]
  }

  bg <- grDevices::rgb(t(grDevices::col2rgb(background)), maxColorValue = 255)
  rasters <- purrr::map(elements, \(el) {
    px <- image_decode_one(el, background = bg)
    if (is.null(px)) NULL else pixels_to_raster(px, bg)
  })

  grid <- plot_grid(n, ncol)
  label_h <- if (is.null(labels)) 0 else 0.2 * pmax(cex, 0.5)
  fg <- if (is_dark_color(bg)) "white" else "black"

  op <- graphics::par(mar = c(0, 0, 0, 0), bg = bg)
  on.exit(graphics::par(op), add = TRUE)
  graphics::plot.new()
  graphics::plot.window(
    xlim = c(0, grid$ncol),
    ylim = c(0, grid$nrow),
    xaxs = "i",
    yaxs = "i",
    asp = 1
  )
  usr <- graphics::par("usr")
  graphics::rect(usr[1], usr[3], usr[2], usr[4], col = bg, border = NA)

  pad <- 0.06
  for (i in seq_len(n)) {
    left <- (i - 1L) %% grid$ncol
    bottom <- grid$nrow - ((i - 1L) %/% grid$ncol) - 1L
    if (!is.null(labels) && !is.na(labels[[i]])) {
      graphics::text(
        left + 0.5,
        bottom + 1 - pad / 2,
        labels[[i]],
        adj = c(0.5, 1),
        cex = cex,
        col = fg
      )
    }
    area_w <- 1 - 2 * pad
    area_h <- 1 - 2 * pad - label_h
    centre <- c(left + 0.5, bottom + pad + area_h / 2)
    if (is.null(rasters[[i]])) {
      graphics::rect(
        centre[1] - area_w / 2,
        centre[2] - area_h / 2,
        centre[1] + area_w / 2,
        centre[2] + area_h / 2,
        border = fg,
        lty = 3
      )
      graphics::text(centre[1], centre[2], "NA", cex = cex, col = fg)
      next
    }
    size <- fit_cell(
      dim(rasters[[i]])[2],
      dim(rasters[[i]])[1],
      area_w,
      area_h
    )
    graphics::rasterImage(
      rasters[[i]],
      xleft = centre[1] - size$width / 2,
      ybottom = centre[2] - size$height / 2,
      xright = centre[1] + size$width / 2,
      ytop = centre[2] + size$height / 2,
      interpolate = FALSE
    )
  }
  invisible(input)
}

# The size of the grid for `n` images. The default is close to square.
plot_grid <- function(n, ncol = NULL) {
  ncol <- if (is.null(ncol)) ceiling(sqrt(n)) else min(ncol, n)
  list(nrow = ceiling(n / ncol), ncol = ncol)
}

# The size of an image scaled to fit in a cell, keeping its aspect ratio.
fit_cell <- function(width, height, cell_width = 1, cell_height = 1) {
  scale <- min(cell_width / width, cell_height / height)
  list(width = width * scale, height = height * scale)
}

# Pixels as a raster for drawing: unit range, alpha composited onto
# `background`, and gray replicated to three channels.
pixels_to_raster <- function(px, background) {
  px <- pixels_as_double(px)
  channels <- dim(px)[3]
  if (channels %in% c(2L, 4L)) {
    px <- composite_alpha(px, background)
    channels <- dim(px)[3]
  }
  if (channels == 1L) {
    px <- array(rep(px, 3L), dim = c(dim(px)[1:2], 3L))
  } else if (channels > 3L) {
    px <- px[,, 1:3, drop = FALSE]
  }
  px <- pmin(pmax(px, 0), 1)
  grDevices::as.raster(array(px, dim = dim(px)))
}

is_dark_color <- function(color) {
  rgb <- grDevices::col2rgb(color)[, 1] / 255
  sum(rgb * c(0.2126, 0.7152, 0.0722)) < 0.5
}

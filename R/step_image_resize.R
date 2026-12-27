#' Resize images
#'
#' `step_image_resize()` creates a recipe step that resizes images to a fixed
#' width and height. It is a transform step: it modifies the image columns in
#' place. The first transform step in a recipe decodes references (file paths)
#' one image at a time and stores the pixels at their native depth.
#'
#' \if{html}{\figure{step-image-resize.png}{options: alt='One photo of a bird,
#' the original and resized to 64 by 64 with fit distort, crop and pad.'}}
#'
#' @section Fit:
#' `fit` decides what happens when the aspect ratio of an image differs from
#' the target.
#'
#' - `"distort"` scales each side independently, so the content is stretched.
#' - `"crop"` scales the image until it covers the target, keeping the aspect
#'   ratio, and cuts away what sticks out, centered.
#' - `"pad"` scales the image until it fits inside the target, keeping the
#'   aspect ratio, and centers it on a canvas filled with `background`
#'   (letterboxing).
#'
#' When the leftover is an odd number of pixels, the extra pixel is on the
#' bottom or the right.
#'
#' @section Interpolation:
#' Resizing libraries do not agree on what a name such as "bilinear" means, in
#' particular for downscaling. This step fixes one implementation so that
#' training and inference give the same pixels. `interpolation` is one of:
#'
#' | Value | Filter |
#' |-------|--------|
#' | `"nearest"` | The source pixel at the center of each target pixel. |
#' | `"bilinear"` | Triangle filter. |
#' | `"bicubic"` | Catmull-Rom cubic filter. |
#' | `"lanczos"` | Lanczos filter with three lobes. |
#' | `"area"` | Box filter, the average of the covered source pixels. |
#'
#' When an image is made smaller, `antialias = TRUE` (the default) widens the
#' filter by the scale factor so every source pixel contributes, as ImageMagick
#' does. With `antialias = FALSE` the filter keeps its size and samples the
#' source at the center of each target pixel, which is faster and gives aliasing
#' on fine detail. `antialias` has no effect when an image is made larger, and
#' none for `"nearest"` and `"area"`.
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row. Images are
#' coerced to the contract learned from the training set, see
#' [image_contract()]. The result has the same channels and depth as the input:
#' 8-bit pixels stay 8-bit, 16-bit pixels stay 16-bit, and floating point pixels
#' stay floating point. Sizes that fall on a half pixel are rounded up. Floating
#' point pixels are limited to the range 0 to 1 and 16-bit precision, except
#' when `interpolation = "nearest"` or `antialias = FALSE` is used with a
#' non-area filter, where the values are kept as they are.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param width,height The width and height in pixels to resize to. Whole
#'   numbers of at least 1. Both default to 32. Both can be tuned with
#'   [tune::tune()], see [image_size()].
#' @param fit How to fit the image to the target size when the aspect ratios
#'   differ: `"distort"` (the default), `"crop"` or `"pad"`. See the Fit
#'   section.
#' @param interpolation The filter used to resample: `"bilinear"` (the
#'   default), `"nearest"`, `"bicubic"`, `"lanczos"` or `"area"`. See the
#'   Interpolation section.
#' @param antialias A logical. Should the filter be widened when an image is
#'   made smaller? Defaults to `TRUE`.
#' @param background The color to composite alpha channels onto, and to pad
#'   with when `fit = "pad"`, any color R knows. Defaults to `"white"`. See
#'   [image_contract()].
#' @param coercion What to do when images are coerced to the contract:
#'   `"silent"` (the default) or `"warn"` for one warning per column. See
#'   [image_contract()].
#' @param contracts A list of image contracts, one per column. This is a
#'   placeholder and will be populated once [recipes::prep()] is used. See
#'   [image_contract()].
#' @param columns A character string of the selected variable names. This
#'   field is a placeholder and will be populated once [recipes::prep()] is
#'   used.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image columns), `width`, `height`,
#'   `fit`, `interpolation`, `antialias` and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#' image_plot(nature$path, labels = nature$label, ncol = 6, max = 24)
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(
#'     path,
#'     width = 32,
#'     height = 32,
#'     fit = "pad",
#'     background = "grey70"
#'   )
#'
#' resized <- prep(rec) |>
#'   bake(new_data = NULL)
#' resized
#' image_plot(resized$path, labels = resized$label, ncol = 6, max = 24)
#' @export
step_image_resize <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  width = 32,
  height = 32,
  fit = c("distort", "crop", "pad"),
  interpolation = c("bilinear", "nearest", "bicubic", "lanczos", "area"),
  antialias = TRUE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_resize")
) {
  fit <- rlang::arg_match(fit)
  interpolation <- rlang::arg_match(interpolation)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_resize_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      width = width,
      height = height,
      fit = fit,
      interpolation = interpolation,
      antialias = antialias,
      background = background,
      coercion = coercion,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_resize_new <- function(
  terms,
  role,
  trained,
  width,
  height,
  fit,
  interpolation,
  antialias,
  background,
  coercion,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_resize",
    terms = terms,
    role = role,
    trained = trained,
    width = width,
    height = height,
    fit = fit,
    interpolation = interpolation,
    antialias = antialias,
    background = background,
    coercion = coercion,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_resize <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$width, min = 1, arg = "width")
  check_number_whole(x$height, min = 1, arg = "height")
  rlang::arg_match0(x$fit, resize_fits, arg_nm = "fit")
  rlang::arg_match0(
    x$interpolation,
    resize_interpolations,
    arg_nm = "interpolation"
  )
  check_bool(x$antialias, arg = "antialias")
  check_background(x$background, arg = "background")
  step_image_resize_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    width = as.integer(x$width),
    height = as.integer(x$height),
    fit = x$fit,
    interpolation = x$interpolation,
    antialias = x$antialias,
    background = x$background,
    coercion = x$coercion,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_resize <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    resized <- map_contract(
      new_data[[col]],
      resize_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      coercion = object$coercion,
      width = object$width,
      height = object$height,
      fit = object$fit,
      interpolation = object$interpolation,
      antialias = object$antialias,
      fill = object$background
    )
    new_data[[col]] <- new_image(resized, norm = image_norm(new_data[[col]]))
  }
  new_data
}

resize_fits <- c("distort", "crop", "pad")
resize_interpolations <- c("bilinear", "nearest", "bicubic", "lanczos", "area")

# Resizing -------------------------------------------------------------------

# Resizes one pixel array to `height` x `width`, and returns it at the depth it
# came in.
resize_one <- function(
  px,
  width,
  height,
  fit,
  interpolation,
  antialias,
  fill = "white"
) {
  d <- dim(px)
  geometry <- resize_geometry(d[1], d[2], height, width, fit)
  x <- pixels_as_double(px)
  x <- scale_pixels(x, geometry$h, geometry$w, interpolation, antialias)
  if (fit == "crop") {
    x <- x[
      geometry$top + seq_len(height),
      geometry$left + seq_len(width),
      ,
      drop = FALSE
    ]
  } else if (fit == "pad") {
    x <- pad_pixels(x, height, width, geometry$top, geometry$left, fill)
  }
  out <- pixels_from_double(x, like = px)
  attr(out, "path") <- attr(px, "path")
  out
}

# The size to scale to, and the offset of the final window. For "crop" the
# offset is where the target window starts in the scaled image. For "pad" it is
# where the scaled image starts in the target. Leftover pixels are on the bottom
# and the right.
resize_geometry <- function(src_h, src_w, height, width, fit) {
  if (fit == "distort") {
    return(list(
      h = as.integer(height),
      w = as.integer(width),
      top = 0L,
      left = 0L
    ))
  }
  scale <- c(height / src_h, width / src_w)
  if (fit == "crop") {
    s <- max(scale)
    h <- max(height, floor(src_h * s + 0.5))
    w <- max(width, floor(src_w * s + 0.5))
    list(
      h = as.integer(h),
      w = as.integer(w),
      top = as.integer((h - height) %/% 2L),
      left = as.integer((w - width) %/% 2L)
    )
  } else {
    s <- min(scale)
    h <- min(height, max(1, floor(src_h * s + 0.5)))
    w <- min(width, max(1, floor(src_w * s + 0.5)))
    list(
      h = as.integer(h),
      w = as.integer(w),
      top = as.integer((height - h) %/% 2L),
      left = as.integer((width - w) %/% 2L)
    )
  }
}

pad_pixels <- function(x, height, width, top, left, background) {
  channels <- dim(x)[3]
  fill <- as.numeric(grDevices::col2rgb(background)) / 255
  if (channels == 1L) {
    fill <- sum(fill * c(0.2126, 0.7152, 0.0722))
  }
  out <- array(
    rep(fill, each = height * width),
    dim = c(height, width, channels)
  )
  out[
    top + seq_len(dim(x)[1]),
    left + seq_len(dim(x)[2]),
  ] <- x
  out
}

# Back to the depth of `like`. Resampling can overshoot the unit range, which
# does not fit in an integer type, so it is clamped there.
pixels_from_double <- function(x, like) {
  if (is.raw(like)) {
    array(as.raw(round(pmin(pmax(x, 0), 1) * 255)), dim = dim(x))
  } else if (is.integer(like)) {
    array(as.integer(round(pmin(pmax(x, 0), 1) * 65535)), dim = dim(x))
  } else {
    array(as.numeric(x), dim = dim(x))
  }
}

# Scales unit-range doubles to `h` x `w`.
scale_pixels <- function(x, h, w, interpolation, antialias) {
  d <- dim(x)
  if (d[1] == h && d[2] == w) {
    return(x)
  }
  r_resample <- interpolation == "nearest" ||
    (!antialias && interpolation %in% c("bilinear", "bicubic", "lanczos"))
  if (r_resample) {
    return(resample_r(x, h, w, interpolation, antialias))
  }
  filter <- switch(
    interpolation,
    bilinear = "Triangle",
    bicubic = "Catrom",
    lanczos = "Lanczos",
    area = "Box"
  )
  img <- magick::image_resize(
    pixels_to_magick(x),
    paste0(w, "x", h, "!"),
    filter = filter
  )
  channels <- d[3]
  info <- magick::image_info(img)
  bytes <- magick::image_write(
    img,
    format = if (channels == 1L) "gray" else "rgb",
    depth = 16
  )
  out <- decode_rgb_bytes(bytes, info$width, info$height, channels)
  pixels_as_double(out)
}

# Separable resampling in R. Each output pixel is a weighted mean of the source
# pixels around the point it covers, with the weights of the filter evaluated
# at the pixel centers. Without `antialias` the filter keeps its size when
# shrinking.
resample_r <- function(x, h, w, interpolation, antialias) {
  d <- dim(x)
  wy <- resample_weights(d[1], h, interpolation, antialias)
  wx <- resample_weights(d[2], w, interpolation, antialias)
  out <- array(0, dim = c(h, w, d[3]))
  for (k in seq_len(d[3])) {
    out[,, k] <- wy %*% x[,, k] %*% t(wx)
  }
  out
}

resample_weights <- function(n_in, n_out, interpolation, antialias) {
  scale <- n_in / n_out
  center <- (seq_len(n_out) - 0.5) * scale - 0.5
  index <- seq_len(n_in) - 1
  if (interpolation == "nearest") {
    nearest <- pmin(pmax(floor(center + 0.5), 0), n_in - 1)
    weights <- outer(nearest, index, \(a, b) as.numeric(a == b))
    return(weights)
  }
  spread <- if (antialias) max(scale, 1) else 1
  distance <- outer(center, index, \(a, b) (b - a) / spread)
  weights <- switch(
    interpolation,
    bilinear = pmax(1 - abs(distance), 0),
    bicubic = catrom_kernel(distance),
    lanczos = lanczos_kernel(distance, 3)
  )
  weights / rowSums(weights)
}

catrom_kernel <- function(t) {
  a <- abs(t)
  ifelse(
    a < 1,
    1.5 * a^3 - 2.5 * a^2 + 1,
    ifelse(a < 2, -0.5 * a^3 + 2.5 * a^2 - 4 * a + 2, 0)
  )
}

lanczos_kernel <- function(t, lobes) {
  a <- abs(t)
  pit <- pi * a
  ifelse(
    a < 1e-12,
    1,
    ifelse(a < lobes, lobes * sin(pit) * sin(pit / lobes) / pit^2, 0)
  )
}

#' @export
print.step_image_resize <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Resizing images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_resize
#' @param x A `step_image_resize` object.
#' @export
tidy.step_image_resize <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    width = rep(x$width, n),
    height = rep(x$height, n),
    fit = rep(x$fit, n),
    interpolation = rep(x$interpolation, n),
    antialias = rep(x$antialias, n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_resize <- function(x, ...) {
  tibble::tibble(
    name = c("width", "height"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_size"),
      list(pkg = "imagerecipes", fun = "image_size")
    ),
    source = "recipe",
    component = "step_image_resize",
    component_id = x$id
  )
}

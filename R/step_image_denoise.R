#' Smooth and denoise images
#'
#' `step_image_denoise()` creates a recipe step that smooths images with a
#' Gaussian, median or bilateral filter.
#'
#' It is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels at their native depth.
#'
#' \if{html}{\figure{step-image-denoise.png}{options: alt='One noisy photo of a
#' bird, the original and smoothed with a Gaussian, median and bilateral
#' filter.'}}
#'
#' @section Methods:
#' `method` chooses the filter. All of them look at the window of
#' `2 * radius + 1` pixels on each side of a pixel, and pixels past the border
#' take the value of the nearest pixel inside the image. Arguments that a method
#' does not use are ignored.
#'
#' | Value | Description | Arguments |
#' |-------|-------------|-----------|
#' | `"gaussian"` | Weighted mean with weights that fall off with the distance to the pixel. Blurs edges. | `radius`, `sigma` |
#' | `"median"` | The median of the window of each channel. Removes salt and pepper noise and keeps edges. | `radius` |
#' | `"bilateral"` | Weighted mean with weights that fall off with the distance to the pixel and with the difference in color. Smooths flat areas and keeps edges. | `radius`, `sigma`, `sigma_color` |
#'
#' `sigma` is the standard deviation of the distance weights in pixels, and
#' defaults to half of `radius`. `sigma_color` is the standard deviation of the
#' color weights, on the scale 0 to 1 of the pixel values, and the distance is
#' taken over all channels together. A small `sigma_color` keeps more edges.
#'
#' All filters are written in base R and need no extra package. The bilateral
#' and median filters visit every pixel of the window, so their cost grows with
#' the square of `radius`, and they are slow for large images and large radii.
#'
#' @section Channels:
#' The result has the channels and the depth of the input: 8-bit pixels stay
#' 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay floating
#' point. An alpha channel is composited onto `background` first.
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row.
#'
#' @inheritParams step_image_contrast
#' @param method The filter: `"gaussian"` (the default), `"median"` or
#'   `"bilateral"`. See the Methods section.
#' @param radius The half-width of the window in pixels, a whole number of at
#'   least 1. Defaults to 1. It can be tuned with [tune::tune()], see
#'   [image_radius()].
#' @param sigma For `"gaussian"` and `"bilateral"`, the standard deviation of the
#'   distance weights in pixels, a number greater than 0. `NULL` (the default)
#'   uses `radius / 2`.
#' @param sigma_color For `"bilateral"`, the standard deviation of the color
#'   weights on the scale 0 to 1, a number greater than 0. Defaults to 0.1.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image columns), `method`, `radius`,
#'   `sigma` (`NA` for the default), `sigma_color` and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 32, height = 32) |>
#'   step_image_denoise(path, method = "median")
#'
#' smoothed <- prep(rec) |>
#'   bake(new_data = NULL)
#' smoothed
#' image_plot(smoothed$path, labels = smoothed$label, ncol = 6, max = 24)
#' @export
step_image_denoise <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("gaussian", "median", "bilateral"),
  radius = 1,
  sigma = NULL,
  sigma_color = 0.1,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_denoise")
) {
  method <- arg_match_tunable(method, c("gaussian", "median", "bilateral"))
  add_step(
    recipe,
    step_image_denoise_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      radius = radius,
      sigma = sigma,
      sigma_color = sigma_color,
      background = background,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_denoise_new <- function(
  terms,
  role,
  trained,
  method,
  radius,
  sigma,
  sigma_color,
  background,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_denoise",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    radius = radius,
    sigma = sigma,
    sigma_color = sigma_color,
    background = background,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_denoise <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$radius, min = 1, arg = "radius")
  check_positive_number(x$sigma, allow_null = TRUE, arg = "sigma")
  check_positive_number(x$sigma_color, arg = "sigma_color")
  check_background(x$background, arg = "background")
  step_image_denoise_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    radius = as.integer(x$radius),
    sigma = x$sigma,
    sigma_color = x$sigma_color,
    background = x$background,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_denoise <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  sigma <- if (is.null(object$sigma)) NA_real_ else object$sigma
  for (col in col_names) {
    smoothed <- map_contract(
      new_data[[col]],
      denoise_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      method = object$method,
      radius = object$radius,
      sigma = sigma,
      sigma_color = object$sigma_color
    )
    new_data[[col]] <- new_image(smoothed, norm = image_norm(new_data[[col]]))
  }
  new_data
}

#' @export
print.step_image_denoise <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Denoising images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_denoise
#' @param x A `step_image_denoise` object.
#' @export
tidy.step_image_denoise <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  sigma <- if (is.null(x$sigma)) NA_real_ else x$sigma
  tibble::tibble(
    terms = terms,
    method = rep(x$method, n),
    radius = rep(as.integer(x$radius), n),
    sigma = rep(sigma, n),
    sigma_color = rep(x$sigma_color, n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_denoise <- function(x, ...) {
  tibble::tibble(
    name = c("method", "radius"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_denoise_method"),
      list(pkg = "imagerecipes", fun = "image_radius")
    ),
    source = "recipe",
    component = "step_image_denoise",
    component_id = x$id
  )
}

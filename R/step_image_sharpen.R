#' Sharpen images
#'
#' `step_image_sharpen()` creates a recipe step that sharpens images with an
#' unsharp mask: the difference between an image and a Gaussian blur of it is
#' scaled and added back to the image.
#'
#' It is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels at their native depth.
#'
#' \if{html}{\figure{step-image-sharpen.png}{options: alt='One photo of a bird,
#' the original and sharpened with amounts 1, 2 and 4.'}}
#'
#' @section Unsharp mask:
#' The blur is Gaussian with a standard deviation of `radius` pixels, over a
#' window of 3 times `radius` pixels on each side, and pixels past the border
#' take the value of the nearest pixel inside the image. The detail, the image
#' minus the blur, is set to 0 where its size is below `threshold`, then
#' multiplied by `amount` and added to the image, and the result is clipped to
#' the range of the pixel values. An `amount` of 0 does not change the image.
#'
#' @section Color:
#' The sharpening is applied to the lightness of the image and the color is kept,
#' so there are no color fringes at edges. Color images are converted to CIE Lab
#' (D65), the lightness channel is sharpened, and the image is converted back.
#' Grayscale images are sharpened directly. An alpha channel is composited onto
#' `background` first.
#'
#' @section Channels:
#' The result has the channels and the depth of the input: 8-bit pixels stay
#' 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay floating
#' point.
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row.
#'
#' @inheritParams step_image_contrast
#' @param amount How much of the detail to add back, a number of at least 0.
#'   Defaults to 1.
#' @param radius The standard deviation of the blur in pixels, a number greater
#'   than 0. Defaults to 1. It can be tuned with [tune::tune()], see
#'   [image_radius()].
#' @param threshold The smallest detail that is sharpened, on the scale 0 to 1
#'   of the lightness. A number of at least 0, defaults to 0, which sharpens all
#'   detail.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image columns), `amount`, `radius`,
#'   `threshold` and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 32, height = 32) |>
#'   step_image_sharpen(path, amount = 2)
#'
#' sharpened <- prep(rec) |>
#'   bake(new_data = NULL)
#' sharpened
#' image_plot(sharpened$path, labels = sharpened$label, ncol = 6, max = 24)
#' @export
step_image_sharpen <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  amount = 1,
  radius = 1,
  threshold = 0,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_sharpen")
) {
  add_step(
    recipe,
    step_image_sharpen_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      amount = amount,
      radius = radius,
      threshold = threshold,
      background = background,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_sharpen_new <- function(
  terms,
  role,
  trained,
  amount,
  radius,
  threshold,
  background,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_sharpen",
    terms = terms,
    role = role,
    trained = trained,
    amount = amount,
    radius = radius,
    threshold = threshold,
    background = background,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_sharpen <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_decimal(
    x$amount,
    min = 0,
    allow_infinite = FALSE,
    arg = "amount"
  )
  check_positive_number(x$radius, arg = "radius")
  check_number_decimal(
    x$threshold,
    min = 0,
    allow_infinite = FALSE,
    arg = "threshold"
  )
  check_background(x$background, arg = "background")
  step_image_sharpen_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    amount = x$amount,
    radius = x$radius,
    threshold = x$threshold,
    background = x$background,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_sharpen <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    sharpened <- map_contract(
      new_data[[col]],
      sharpen_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      amount = object$amount,
      radius = object$radius,
      threshold = object$threshold
    )
    new_data[[col]] <- new_image(sharpened, norm = image_norm(new_data[[col]]))
  }
  new_data
}

#' @export
print.step_image_sharpen <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Sharpening images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_sharpen
#' @param x A `step_image_sharpen` object.
#' @export
tidy.step_image_sharpen <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    amount = rep(x$amount, n),
    radius = rep(x$radius, n),
    threshold = rep(x$threshold, n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_sharpen <- function(x, ...) {
  tibble::tibble(
    name = "radius",
    call_info = list(list(pkg = "imagerecipes", fun = "image_radius")),
    source = "recipe",
    component = "step_image_sharpen",
    component_id = x$id
  )
}

#' Morphological operations on images
#'
#' `step_image_morphology()` creates a recipe step that erodes, dilates, opens
#' or closes images. Erosion shrinks bright regions, dilation grows them,
#' opening removes small bright specks and closing fills small dark holes.
#'
#' It is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels at their native depth. It is meant for the black
#' and white images of [step_image_threshold()], and works on gray and color
#' images too.
#'
#' \if{html}{\figure{step-image-morphology.png}{options: alt='A strip of one black and white photo, the original first and then its erosion, dilation, opening and closing.'}}
#'
#' @section Operations:
#' Each pixel is compared with the pixels of the structuring element around it,
#' set by `shape` and `radius`. Channels are processed one at a time.
#'
#' | Value | Description |
#' |-------|-------------|
#' | `"erode"` | The minimum of the element. |
#' | `"dilate"` | The maximum of the element. |
#' | `"open"` | Erosion followed by dilation. |
#' | `"close"` | Dilation followed by erosion. |
#'
#' The element is the square of `2 * radius + 1` pixels on each side for
#' `"square"`, its middle row and column for `"cross"`, and the pixels within
#' `radius` of the middle for `"disk"`. Pixels past the border of the image take
#' the value of the nearest pixel inside it. With `iterations` above 1 each
#' erosion and dilation is repeated. The cost grows with the square of
#' `radius`.
#'
#' @section Channels:
#' The result has the depth of the input: 8-bit pixels stay 8-bit, 16-bit
#' pixels stay 16-bit, and floating point pixels stay floating point. An alpha
#' channel is composited onto `background` first and dropped, so the result has
#' one channel (gray) or three (color).
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row.
#'
#' @inheritParams step_image_contrast
#' @param operation The operation: `"erode"` (the default), `"dilate"`,
#'   `"open"` or `"close"`. See the Operations section. It can be tuned with
#'   [tune::tune()], see [image_morphology_operation()].
#' @param shape The structuring element: `"square"` (the default), `"cross"` or
#'   `"disk"`.
#' @param radius The half-width of the element in pixels, a whole number of at
#'   least 1. Defaults to 1. It can be tuned with [tune::tune()], see
#'   [image_radius()].
#' @param iterations How many times each erosion and dilation is repeated, a
#'   whole number of at least 1. Defaults to 1.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image columns), `operation`, `shape`,
#'   `radius`, `iterations` and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 64, height = 64) |>
#'   step_image_threshold(path, method = "otsu") |>
#'   step_image_morphology(path, operation = "open", shape = "disk", radius = 2)
#'
#' cleaned <- prep(rec) |>
#'   bake(new_data = NULL)
#' cleaned
#' image_plot(cleaned$path, labels = cleaned$label, ncol = 6, max = 24)
#' @export
step_image_morphology <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  operation = c("erode", "dilate", "open", "close"),
  shape = c("square", "cross", "disk"),
  radius = 1,
  iterations = 1,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_morphology")
) {
  operation <- arg_match_tunable(
    operation,
    c("erode", "dilate", "open", "close")
  )
  shape <- rlang::arg_match(shape)
  add_step(
    recipe,
    step_image_morphology_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      operation = operation,
      shape = shape,
      radius = radius,
      iterations = iterations,
      background = background,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_morphology_new <- function(
  terms,
  role,
  trained,
  operation,
  shape,
  radius,
  iterations,
  background,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_morphology",
    terms = terms,
    role = role,
    trained = trained,
    operation = operation,
    shape = shape,
    radius = radius,
    iterations = iterations,
    background = background,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_morphology <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$radius, min = 1, arg = "radius")
  check_number_whole(x$iterations, min = 1, arg = "iterations")
  check_background(x$background, arg = "background")
  step_image_morphology_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    operation = x$operation,
    shape = x$shape,
    radius = as.integer(x$radius),
    iterations = as.integer(x$iterations),
    background = x$background,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_morphology <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    shaped <- map_contract(
      new_data[[col]],
      morphology_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      operation = object$operation,
      shape = object$shape,
      radius = object$radius,
      iterations = object$iterations
    )
    norm <- image_norm(new_data[[col]])
    shaped_channels <- purrr::map_int(shaped, \(px) {
      if (is.null(px)) NA_integer_ else dim(px)[3]
    })
    shaped_channels <- shaped_channels[!is.na(shaped_channels)]
    if (length(shaped_channels) > 0) {
      check_norm_channels(
        norm,
        col,
        channels = shaped_channels[[1]],
        action = "apply morphology to {.field {column}} after compositing alpha",
        step = "step_image_morphology"
      )
    }
    new_data[[col]] <- new_image(shaped, norm = norm)
  }
  new_data
}

#' @export
print.step_image_morphology <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Morphology on images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_morphology
#' @param x A `step_image_morphology` object.
#' @export
tidy.step_image_morphology <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    operation = rep(x$operation, n),
    shape = rep(x$shape, n),
    radius = rep(tidy_whole(x$radius), n),
    iterations = rep(tidy_whole(x$iterations), n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_morphology <- function(x, ...) {
  tibble::tibble(
    name = c("operation", "radius"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_morphology_operation"),
      list(pkg = "imagerecipes", fun = "image_radius")
    ),
    source = "recipe",
    component = "step_image_morphology",
    component_id = x$id
  )
}

#' Adjust the contrast of images
#'
#' `step_image_contrast()` creates a recipe step that changes the contrast of
#' images with histogram equalization, contrast limited adaptive histogram
#' equalization (CLAHE) or a gamma correction.
#'
#' It is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels at their native depth.
#'
#' \if{html}{\figure{step-image-contrast.png}{options: alt='One photo of a bird,
#' the original and adjusted with histogram equalization, CLAHE and a gamma of
#' 0.5.'}}
#'
#' @section Methods:
#' `method` chooses the adjustment. Arguments that a method does not use are
#' ignored.
#'
#' | Value | Description | Arguments |
#' |-------|-------------|-----------|
#' | `"equalize"` | Histogram equalization over the whole image. | None |
#' | `"clahe"` | Histogram equalization in a grid of tiles, with the histograms clipped and the results interpolated between tiles. | `clip_limit`, `tiles` |
#' | `"gamma"` | A power law, `x^gamma`. Values above 1 darken and values below 1 brighten. | `gamma` |
#'
#' The image is quantized to 256 levels to build histograms. `tiles` is reduced
#' to the height or width of an image that is smaller than the grid.
#'
#' @section Color:
#' The adjustment is applied to the lightness of the image and the color is
#' kept. Color images are converted to CIE Lab (D65), the lightness channel is
#' adjusted, and the image is converted back, so the hues do not shift the way
#' they do when the red, green and blue channels are adjusted one at a time.
#' Grayscale images are adjusted directly. An alpha channel is composited onto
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
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param method The adjustment: `"equalize"` (the default), `"clahe"` or
#'   `"gamma"`. See the Methods section.
#' @param gamma The exponent for `method = "gamma"`, a number greater than 0.
#'   Defaults to 1, which does not change the image.
#' @param clip_limit For `method = "clahe"`, how far a bin of a tile histogram
#'   may rise above the average bin, as a multiple of it. A number of at least
#'   1, defaults to 2.
#' @param tiles For `method = "clahe"`, the number of tiles along each side of
#'   the grid. A whole number of at least 1, defaults to 8.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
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
#'   a tibble with columns `terms` (the image columns), `method`, `gamma`,
#'   `clip_limit`, `tiles` and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 32, height = 32) |>
#'   step_image_contrast(path, method = "clahe")
#'
#' adjusted <- prep(rec) |>
#'   bake(new_data = NULL)
#' adjusted
#' image_plot(adjusted$path, labels = adjusted$label, ncol = 6, max = 24)
#' @export
step_image_contrast <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("equalize", "clahe", "gamma"),
  gamma = 1,
  clip_limit = 2,
  tiles = 8,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_contrast")
) {
  method <- arg_match_tunable(method, c("equalize", "clahe", "gamma"))
  add_step(
    recipe,
    step_image_contrast_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      gamma = gamma,
      clip_limit = clip_limit,
      tiles = tiles,
      background = background,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_contrast_new <- function(
  terms,
  role,
  trained,
  method,
  gamma,
  clip_limit,
  tiles,
  background,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_contrast",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    gamma = gamma,
    clip_limit = clip_limit,
    tiles = tiles,
    background = background,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_contrast <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_positive_number(x$gamma, arg = "gamma")
  check_number_decimal(
    x$clip_limit,
    min = 1,
    allow_infinite = FALSE,
    arg = "clip_limit"
  )
  check_number_whole(x$tiles, min = 1, arg = "tiles")
  check_background(x$background, arg = "background")
  step_image_contrast_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    gamma = x$gamma,
    clip_limit = x$clip_limit,
    tiles = as.integer(x$tiles),
    background = x$background,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_contrast <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    adjusted <- map_contract(
      new_data[[col]],
      contrast_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      method = object$method,
      gamma = object$gamma,
      clip_limit = object$clip_limit,
      tiles = object$tiles
    )
    new_data[[col]] <- new_image(adjusted, norm = image_norm(new_data[[col]]))
  }
  new_data
}

#' @export
print.step_image_contrast <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Adjusting image contrast "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_contrast
#' @param x A `step_image_contrast` object.
#' @export
tidy.step_image_contrast <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    method = rep(x$method, n),
    gamma = rep(x$gamma, n),
    clip_limit = rep(x$clip_limit, n),
    tiles = rep(as.integer(x$tiles), n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_contrast <- function(x, ...) {
  tibble::tibble(
    name = "method",
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_contrast_method")
    ),
    source = "recipe",
    component = "step_image_contrast",
    component_id = x$id
  )
}

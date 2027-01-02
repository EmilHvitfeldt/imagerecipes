#' Threshold images to black and white
#'
#' `step_image_threshold()` creates a recipe step that turns each image into a
#' black and white image: a pixel becomes white when it is brighter than a
#' threshold and black otherwise. The threshold can be fixed, found with
#' Otsu's method, or computed from the neighborhood of each pixel.
#'
#' It is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels at their native depth.
#'
#' \if{html}{\figure{step-image-threshold.png}{options: alt='A strip of one photo, the original first and then the black and white images from a fixed level, Otsu&#39;s method and an adaptive Gaussian threshold.'}}
#'
#' @section Methods:
#' The image is converted to gray first (color uses the Rec. 709 luma weights,
#' see [image_contract()]), with alpha composited onto `background`. Arguments
#' that a method does not use are ignored.
#'
#' | Value | Description | Arguments |
#' |-------|-------------|-----------|
#' | `"fixed"` | One threshold, `level`, for the whole image. | `level` |
#' | `"otsu"` | The threshold that best separates the dark and bright pixels of the image (Otsu, 1979), found from the histogram of its 256 gray levels. It is found for each image. | |
#' | `"adaptive_mean"` | The threshold of a pixel is the mean of the `block_size` by `block_size` window around it, minus `offset`. | `block_size`, `offset` |
#' | `"adaptive_gaussian"` | As `"adaptive_mean"`, with a Gaussian weighted mean (standard deviation `(block_size - 1) / 4` pixels). | `block_size`, `offset` |
#'
#' Pixels past the border of the image take the value of the nearest pixel
#' inside it. The adaptive methods are written in base R, and their cost grows
#' with `block_size`.
#'
#' @section Channels:
#' The result has one channel and the same height and width as the input, and
#' is stored as 8-bit pixels with the values 0 (black) and 255 (white) whatever
#' the depth of the input.
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row, and so
#' does an image with a missing pixel.
#'
#' @inheritParams step_image_contrast
#' @param method The threshold: `"fixed"`, `"otsu"` (the default),
#'   `"adaptive_mean"` or `"adaptive_gaussian"`. See the Methods section. It can
#'   be tuned with [tune::tune()], see [image_threshold_method()].
#' @param level For `"fixed"`, the threshold as a number from 0 to 1.
#'   Defaults to 0.5. It can be tuned with [tune::tune()], see
#'   [image_threshold_level()].
#' @param block_size For the adaptive methods, the width of the window in
#'   pixels, an odd whole number of at least 3. Defaults to 11. A window larger
#'   than the image is clamped at the border, so the threshold approaches the
#'   mean of the whole image.
#' @param offset For the adaptive methods, a number from 0 to 1 that is
#'   subtracted from the local threshold, so a larger value gives more white
#'   pixels. Flat regions equal their local mean, so they come out white for
#'   any offset above 0 and black for an offset of 0. Defaults to 0.02.
#' @param invert A logical. Should black and white be swapped? Defaults to
#'   `FALSE`.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image columns), `method`, `level`,
#'   `block_size`, `offset`, `invert` and `id`.
#' @references Otsu, N. (1979). A threshold selection method from gray-level
#'   histograms. IEEE Transactions on Systems, Man, and Cybernetics, 9(1),
#'   62-66.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 64, height = 64) |>
#'   step_image_threshold(path, method = "otsu")
#'
#' binary <- prep(rec) |>
#'   bake(new_data = NULL)
#' binary
#' image_plot(binary$path, labels = binary$label, ncol = 6, max = 24)
#' @export
step_image_threshold <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("otsu", "fixed", "adaptive_mean", "adaptive_gaussian"),
  level = 0.5,
  block_size = 11,
  offset = 0.02,
  invert = FALSE,
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_threshold")
) {
  method <- arg_match_tunable(
    method,
    c("otsu", "fixed", "adaptive_mean", "adaptive_gaussian")
  )
  add_step(
    recipe,
    step_image_threshold_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      level = level,
      block_size = block_size,
      offset = offset,
      invert = invert,
      background = background,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_threshold_new <- function(
  terms,
  role,
  trained,
  method,
  level,
  block_size,
  offset,
  invert,
  background,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_threshold",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    level = level,
    block_size = block_size,
    offset = offset,
    invert = invert,
    background = background,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_threshold <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  if (x$method == "fixed") {
    check_number_decimal(x$level, min = 0, max = 1, arg = "level")
  }
  if (x$method %in% c("adaptive_mean", "adaptive_gaussian")) {
    check_number_whole(x$block_size, min = 3, arg = "block_size")
    if (x$block_size %% 2 == 0) {
      cli::cli_abort("{.arg block_size} must be an odd number.")
    }
    check_number_decimal(x$offset, min = 0, max = 1, arg = "offset")
  }
  check_bool(x$invert, arg = "invert")
  check_background(x$background, arg = "background")
  step_image_threshold_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    level = as.numeric(x$level),
    block_size = as.integer(x$block_size),
    offset = as.numeric(x$offset),
    invert = x$invert,
    background = x$background,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_threshold <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    norm <- image_norm(new_data[[col]])
    check_norm_channels(
      norm,
      col,
      action = "threshold {.field {column}}",
      step = "step_image_threshold"
    )
    binary <- map_contract(
      new_data[[col]],
      threshold_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      method = object$method,
      level = object$level,
      block_size = object$block_size,
      offset = object$offset,
      invert = object$invert
    )
    new_data[[col]] <- new_image(binary, norm = norm)
  }
  new_data
}

#' @export
print.step_image_threshold <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Thresholding images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_threshold
#' @param x A `step_image_threshold` object.
#' @export
tidy.step_image_threshold <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    method = rep(x$method, n),
    level = rep(x$level, n),
    block_size = rep(tidy_whole(x$block_size), n),
    offset = rep(x$offset, n),
    invert = rep(x$invert, n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_threshold <- function(x, ...) {
  tibble::tibble(
    name = c("method", "level"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_threshold_method"),
      list(pkg = "imagerecipes", fun = "image_threshold_level")
    ),
    source = "recipe",
    component = "step_image_threshold",
    component_id = x$id
  )
}

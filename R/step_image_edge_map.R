#' Edge maps of images
#'
#' `step_image_edge_map()` creates a recipe step that replaces each image with
#' its edge map, a gray image that is bright where the image has edges.
#'
#' This is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels. To get numbers that summarize the edges instead
#' of an image, see [step_image_edges()].
#'
#' \if{html}{\figure{step-image-edge-map.png}{options: alt='A strip of one photo, the original first and then its edge map with the Sobel operator and with the Canny detector at the thresholds 0.05 and 0.15. The Sobel map is a gray image that is brightest on the outline of the bird, and the Canny maps are black images with thin white lines that are fewer as the threshold grows.'}}
#'
#' @section Methods:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]) first.
#'
#' * `"sobel"` gives the gradient magnitude of the Sobel operator, from 0 (black)
#'   for flat areas to 1 (white) for the sharpest possible change, with
#'   the image extended at its borders by repeating the outermost pixels. It is
#'   not thresholded, so `threshold` is not used. See [step_image_edges()] for
#'   the formula.
#' * `"canny"` gives the edges of the Canny detector (Canny, 1986) as
#'   implemented in ImageMagick, thin lines drawn white on black. The high
#'   threshold is `threshold` and the low threshold is `0.4 * threshold`, as a
#'   proportion of the strongest gradient as ImageMagick measures it. See
#'   [step_image_edges()] for the steps of the detector.
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row. Images are
#' coerced to the contract learned from the training set, see
#' [image_contract()]. The result has one channel and the same height and width
#' as the input, and is stored as 8-bit pixels whatever the depth of the input,
#' so floating point images are rounded to 256 levels. An image with a missing
#' pixel gives a missing image.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param method The edge map: `"sobel"` (the default) or `"canny"`. See the
#'   Methods section.
#' @param threshold A number from 0 to 1, the high threshold of `"canny"`, and
#'   not used by `"sobel"`. Defaults to 0.1. It can be tuned with
#'   [tune::tune()], see [image_edge_threshold()].
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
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
#'   a tibble with columns `terms` (the image columns), `method`, `threshold`
#'   and `id`.
#' @references Canny, J. (1986). A computational approach to edge detection.
#'   IEEE Transactions on Pattern Analysis and Machine Intelligence, 8(6),
#'   679-698.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 64, height = 64) |>
#'   step_image_edge_map(path, method = "canny")
#'
#' edges <- prep(rec) |>
#'   bake(new_data = NULL)
#' image_plot(edges$path, labels = edges$label, ncol = 6, max = 24)
#' @export
step_image_edge_map <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("sobel", "canny"),
  threshold = 0.1,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_edge_map")
) {
  method <- rlang::arg_match(method)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_edge_map_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      threshold = threshold,
      background = background,
      coercion = coercion,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_edge_map_new <- function(
  terms,
  role,
  trained,
  method,
  threshold,
  background,
  coercion,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_edge_map",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    threshold = threshold,
    background = background,
    coercion = coercion,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_edge_map <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_decimal(x$threshold, min = 0, max = 1, arg = "threshold")
  check_background(x$background, arg = "background")
  step_image_edge_map_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    threshold = as.numeric(x$threshold),
    background = x$background,
    coercion = x$coercion,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_edge_map <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    maps <- map_contract(
      new_data[[col]],
      edge_map_pixels,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      coercion = object$coercion,
      method = object$method,
      threshold = object$threshold
    )
    new_data[[col]] <- new_image(maps, norm = image_norm(new_data[[col]]))
  }
  new_data
}

#' @export
print.step_image_edge_map <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Edge maps of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_edge_map
#' @param x A `step_image_edge_map` object.
#' @export
tidy.step_image_edge_map <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    method = rep(x$method, n),
    threshold = rep(x$threshold, n),
    id = rep(x$id, n)
  )
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_edge_map <- function(x, ...) {
  tibble::tibble(
    name = "threshold",
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_edge_threshold")
    ),
    source = "recipe",
    component = "step_image_edge_map",
    component_id = x$id
  )
}

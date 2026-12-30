#' Local binary pattern histogram of images
#'
#' `step_image_lbp()` creates a recipe step that computes the histogram of the
#' local binary patterns (LBP) of an image, a descriptor of its texture.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
#'
#' \if{html}{\figure{step-image-lbp.png}{options: alt='A strip of one photo, the original first and then three versions drawn with the local binary pattern of each pixel, for radius 1, 2 and 4.'}}
#'
#' @section The algorithm:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]). Each pixel is compared with `points` neighbors on a
#' circle of `radius` pixels around it. Neighbor 1 is to the right of the pixel
#' and the others follow counterclockwise. The value of a neighbor is linearly
#' interpolated from the four pixels around its position. A neighbor that is at
#' least as bright as the pixel gives a bit of 1 and a darker one a bit of 0, so
#' each pixel has a pattern of `points` bits. "At least as bright" allows a
#' tolerance of `1e-9` on the unit scale, so that rounding in the interpolation
#' of a flat area does not change a bit. It is far below the step of 8-bit and
#' 16-bit data.
#'
#' Only pixels with all their neighbors inside the image are used, so the
#' `ceiling(radius)` outermost rows and columns on each side are left out. The
#' features are the proportion of those pixels in each bin of the histogram of
#' their patterns, so they sum to 1 and do not depend on the size of the image.
#'
#' The `method` chooses the bins:
#'
#' * `"uniform"` gives each uniform pattern its own bin. A pattern is uniform
#'   when it has at most two changes between 0 and 1 going around the circle,
#'   such as a bright arc on a dark ground (the edges, corners and flat areas
#'   of an image). The bins are ordered by the number of 1s, then by the
#'   neighbor where the run of 1s starts. The patterns of 0s only and 1s only
#'   are the first and the one before last, and all other patterns share the last
#'   bin. There are `points * (points - 1) + 3` bins.
#' * `"riu2"` is the rotation invariant version: a uniform pattern gives its
#'   number of 1s, so patterns that differ by a rotation are in one bin, and all
#'   other patterns share one bin. There are `points + 2` bins.
#' * `"default"` gives each of the `2^points` patterns a bin, ordered by the
#'   number `sum(bit * 2^(neighbor - 1))`. This gives many columns: 256 for 8
#'   points, 4096 for 12 and 65536 for 16, so keep `points` low with this
#'   method.
#'
#' @section Columns:
#' The number of columns depends on `points` and `method` only, and not on the
#' size of the images. The new columns are named `<column>_lbp_<NNN>`, for
#' example `path_lbp_01` and `path_lbp_59`, zero-padded to the width of the
#' number of columns, and are ordered by bin.
#'
#' A missing or unreadable image gives `NA` for every new column in that row, and
#' so does an image that is too small to have a pixel with all its neighbors
#' inside, that is, no larger than `2 * ceiling(radius)` pixels in height or
#' width. Images are coerced to the contract learned from the training set, see
#' [image_contract()].
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Defaults to `"predictor"`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param points The number of neighbors of each pixel, a whole number from 4 to
#'   16. Defaults to 8. It can be tuned with [tune::tune()], see
#'   [image_lbp_points()].
#' @param radius The radius of the circle of neighbors in pixels, a number of at
#'   least 1. Defaults to 1. It can be tuned with [tune::tune()], see
#'   [image_lbp_radius()].
#' @param method The bins of the histogram: `"uniform"` (the default),
#'   `"riu2"` or `"default"`. See the section on the algorithm.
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
#' @param keep_original_cols A logical to keep the original variables in the
#'   output. Defaults to `FALSE`.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image column), `value` (the name of the
#'   feature, such as `"lbp_01"`) and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' tiles <- image_example_data("tiles")
#'
#' # A missing path gives missing features
#' tiles$path[2] <- NA
#'
#' rec <- recipe(label ~ path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_lbp(path, points = 8, radius = 1, method = "riu2")
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_lbp <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  points = 8,
  radius = 1,
  method = c("uniform", "riu2", "default"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_lbp")
) {
  method <- rlang::arg_match(method)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_lbp_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      points = points,
      radius = radius,
      method = method,
      background = background,
      coercion = coercion,
      contracts = contracts,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  )
}

step_image_lbp_new <- function(
  terms,
  role,
  trained,
  points,
  radius,
  method,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_lbp",
    terms = terms,
    role = role,
    trained = trained,
    points = points,
    radius = radius,
    method = method,
    background = background,
    coercion = coercion,
    contracts = contracts,
    columns = columns,
    keep_original_cols = keep_original_cols,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_lbp <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(
    x$points,
    min = lbp_min_points,
    max = lbp_max_points,
    arg = "points"
  )
  check_number_decimal(x$radius, min = 1, arg = "radius")
  check_background(x$background, arg = "background")
  step_image_lbp_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    points = as.integer(x$points),
    radius = as.numeric(x$radius),
    method = x$method,
    background = x$background,
    coercion = x$coercion,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_lbp <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) lbp_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named `<column>_lbp_<NNN>`.
lbp_for_column <- function(new_data, col, object) {
  n <- lbp_nbins(object$points, object$method)
  values <- map_contract(
    new_data[[col]],
    lbp_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    points = object$points,
    radius = object$radius,
    method = object$method
  )
  values <- purrr::map(values, \(v) if (is.null(v)) rep(NA_real_, n) else v)
  res <- matrix(
    as.numeric(unlist(values)),
    nrow = length(values),
    ncol = n,
    byrow = TRUE
  )
  res <- as.data.frame(res)
  names(res) <- lbp_names(col, n)
  as.list(res)
}

#' @export
print.step_image_lbp <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "LBP features of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_lbp
#' @param x A `step_image_lbp` object.
#' @export
tidy.step_image_lbp <- function(x, ...) {
  # Untrained steps may hold `tune()`, which has no number of features to list.
  known <- is_trained(x) || lbp_points_known(x$points)
  features <- if (known) {
    lbp_labels(lbp_nbins(x$points, x$method))
  } else {
    character()
  }
  selected <- unname(if (is_trained(x)) x$columns else sel2char(x$terms))
  res <- tibble::tibble(
    terms = rep(selected, each = length(features)),
    value = rep(features, times = length(selected))
  )
  res$id <- rep(x$id, nrow(res))
  res
}

lbp_points_known <- function(points) {
  is.numeric(points) &&
    length(points) == 1L &&
    !is.na(points) &&
    points == round(points) &&
    points >= lbp_min_points &&
    points <= lbp_max_points
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_lbp <- function(x, ...) {
  tibble::tibble(
    name = c("points", "radius"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_lbp_points"),
      list(pkg = "imagerecipes", fun = "image_lbp_radius")
    ),
    source = "recipe",
    component = "step_image_lbp",
    component_id = x$id
  )
}

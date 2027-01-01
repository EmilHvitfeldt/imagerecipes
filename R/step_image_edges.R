#' Edge and gradient features of images
#'
#' `step_image_edges()` creates a recipe step that computes the gradient
#' magnitude of an image, the strength of its edges, and summarizes it with
#' statistics such as its mean and the share of pixels that are on an edge.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored. To keep the edge map as
#' an image, see [step_image_edge_map()].
#'
#' @section The algorithm:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]). The gradient is found with the Sobel operator, with the
#' image extended at its borders by repeating the outermost pixels. At each
#' pixel the horizontal and vertical responses `gx` and `gy` are the weighted
#' differences of the 3 by 3 neighborhood with weights `1, 2, 1`, and the
#' magnitude is `sqrt(gx^2 + gy^2)` divided by `sqrt(20)`, the largest magnitude
#' that pixels in the range 0 to 1 can give. The magnitude is therefore always
#' from 0 to 1, a constant image gives 0, and a sharp black to white straight
#' edge gives `4 / sqrt(20)`, about 0.89.
#'
#' The `statistics` are of the magnitude over the pixels of the image: the
#' `"mean"`, the `"sd"` (standard deviation), the `"max"`, the `"median"` and
#' the 90th percentile `"q90"`. The `"density"` is the proportion of the pixels
#' that are on an edge, which depends on `method`:
#'
#' * `"sobel"` calls a pixel an edge when its magnitude is at least `threshold`.
#' * `"canny"` uses the Canny detector (Canny, 1986) as implemented in
#'   ImageMagick: a Gaussian blur with a standard deviation of 1 pixel, the
#'   gradient, thinning to one pixel wide lines, and hysteresis, where a pixel
#'   above the high threshold starts an edge that continues through pixels above
#'   the low threshold. The high threshold is `threshold` and the low one is
#'   `0.4 * threshold`, both as a proportion of the strongest gradient as
#'   ImageMagick measures it, which is not the scale of the Sobel magnitude
#'   above, so the same `threshold` does not give the same edges for the two
#'   methods.
#'
#' The other statistics are always those of the Sobel magnitude.
#'
#' @section Columns:
#' There are `length(statistics)` columns per image column, named
#' `<column>_edges_<statistic>`, for example `path_edges_mean`, in the order of
#' the statistics above. They are proportions or magnitudes, and do not depend
#' on the size of the images, but edges get thinner and denser as an image is
#' made smaller, so use [step_image_resize()] to give the images one size.
#'
#' A missing or unreadable image gives `NA` for every new column in that row.
#' The `"sd"` of an image of a single pixel is `NA`. Images are coerced to the
#' contract learned from the training set, see [image_contract()].
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Defaults to `"predictor"`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param method How the `"density"` of edges is found: `"sobel"` (the default)
#'   or `"canny"`. See the section on the algorithm.
#' @param threshold A number from 0 to 1. For `"sobel"`, the magnitude from
#'   which a pixel is an edge, and for `"canny"`, the high threshold. Defaults
#'   to 0.1. It can be tuned with [tune::tune()], see [image_edge_threshold()].
#' @param statistics The statistics of the gradient magnitude to compute,
#'   `"mean"`, `"sd"`, `"max"`, `"median"`, `"q90"` and `"density"`. Defaults to
#'   all of them.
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
#'   feature, such as `"edges_mean"`) and `id`.
#' @references Canny, J. (1986). A computational approach to edge detection.
#'   IEEE Transactions on Pattern Analysis and Machine Intelligence, 8(6),
#'   679-698.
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
#'   step_image_resize(path, width = 64, height = 64) |>
#'   step_image_edges(path, statistics = c("mean", "density"))
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_edges <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  method = c("sobel", "canny"),
  threshold = 0.1,
  statistics = c("mean", "sd", "max", "median", "q90", "density"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_edges")
) {
  method <- rlang::arg_match(method)
  statistics <- match_edge_statistics(statistics)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_edges_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      threshold = threshold,
      statistics = statistics,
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

step_image_edges_new <- function(
  terms,
  role,
  trained,
  method,
  threshold,
  statistics,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_edges",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    threshold = threshold,
    statistics = statistics,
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
prep.step_image_edges <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_decimal(x$threshold, min = 0, max = 1, arg = "threshold")
  statistics <- match_edge_statistics(x$statistics, arg = "statistics")
  check_background(x$background, arg = "background")
  step_image_edges_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    threshold = as.numeric(x$threshold),
    statistics = statistics,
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
bake.step_image_edges <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) edges_for_column(new_data, col, object)
  )
}

edges_for_column <- function(new_data, col, object) {
  out_names <- edge_names(col, object$statistics)
  values <- map_contract(
    new_data[[col]],
    edges_pixels,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    method = object$method,
    threshold = object$threshold,
    statistics = object$statistics
  )
  values <- purrr::map(values, \(v) {
    if (is.null(v)) rep(NA_real_, length(out_names)) else v
  })
  res <- matrix(
    as.numeric(unlist(values)),
    nrow = length(values),
    ncol = length(out_names),
    byrow = TRUE
  )
  rlang::set_names(lapply(seq_len(ncol(res)), \(i) res[, i]), out_names)
}

#' @export
print.step_image_edges <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Edge features of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_edges
#' @param x A `step_image_edges` object.
#' @export
tidy.step_image_edges <- function(x, ...) {
  features <- if (edge_statistics_known(x$statistics)) {
    edge_labels(x$statistics)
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

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_edges <- function(x, ...) {
  tibble::tibble(
    name = "threshold",
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_edge_threshold")
    ),
    source = "recipe",
    component = "step_image_edges",
    component_id = x$id
  )
}

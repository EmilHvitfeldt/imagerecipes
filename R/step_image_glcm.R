#' Gray-level co-occurrence matrix features of images
#'
#' `step_image_glcm()` creates a recipe step that computes Haralick texture
#' features from the gray-level co-occurrence matrix (GLCM) of an image: how
#' often pairs of pixels at a given distance have each pair of gray levels.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
#'
#' @section The algorithm:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]) and the gray values, from 0 to 1, are quantized to
#' `levels` equal-width levels. The last level includes 1.
#'
#' For each of the four angles 0, 45, 90 and 135 degrees, every pair of pixels
#' `distance` pixels apart in that direction is counted by its two levels. The
#' counts are made symmetric by also counting each pair the other way round, and
#' divided by their sum, so the matrix `p[i, j]` is the proportion of pairs with
#' the levels `i` and `j`. The features are computed for each angle and then
#' averaged over the four, so they describe the texture whatever its direction.
#' An angle without any pair of pixels at `distance` (an image smaller than
#' `distance` in the direction) is left out of the average.
#'
#' The `features` are, with `i` and `j` the levels from 0:
#'
#' * `"contrast"`: `sum(p * (i - j)^2)`, large for strong local variation.
#' * `"dissimilarity"`: `sum(p * abs(i - j))`.
#' * `"homogeneity"`: `sum(p / (1 + (i - j)^2))`, large when neighboring pixels
#'   are alike.
#' * `"asm"`: the angular second moment, `sum(p^2)`, large for a regular
#'   texture.
#' * `"energy"`: the square root of `"asm"`.
#' * `"correlation"`: the correlation of the levels of a pair, from -1 to 1. It
#'   is 1 for an image where the level does not vary, such as a constant image,
#'   since the levels of every pair are then equal.
#' * `"entropy"`: `-sum(p * log2(p))`, in bits.
#'
#' @section Columns:
#' The new columns are named `<column>_glcm_<feature>`, for example
#' `path_glcm_contrast`, in the order above. The number of columns depends on
#' `features` only, and not on the size of the images.
#'
#' A missing or unreadable image gives `NA` for every new column in that row, and
#' so does an image with no pair of pixels at `distance` in any direction.
#' Images are coerced to the contract learned from the training set, see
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
#' @param levels The number of gray levels, a whole number from 2 to 256.
#'   Defaults to 16. It can be tuned with [tune::tune()], see
#'   [image_glcm_levels()].
#' @param distance The distance in pixels between the two pixels of a pair, a
#'   whole number of at least 1. Defaults to 1. It can be tuned with
#'   [tune::tune()], see [image_glcm_distance()].
#' @param features The features to compute, any of `"contrast"`,
#'   `"dissimilarity"`, `"homogeneity"`, `"asm"`, `"energy"`, `"correlation"` and
#'   `"entropy"`. Defaults to all of them. The columns are always in the order
#'   of the list, whatever the order of `features`.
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
#'   feature, such as `"glcm_contrast"`) and `id`.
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
#'   step_image_glcm(path, levels = 8, features = c("contrast", "homogeneity"))
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_glcm <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  levels = 16,
  distance = 1,
  features = c(
    "contrast",
    "dissimilarity",
    "homogeneity",
    "asm",
    "energy",
    "correlation",
    "entropy"
  ),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_glcm")
) {
  features <- match_glcm_features(features)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_glcm_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      levels = levels,
      distance = distance,
      features = features,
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

step_image_glcm_new <- function(
  terms,
  role,
  trained,
  levels,
  distance,
  features,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_glcm",
    terms = terms,
    role = role,
    trained = trained,
    levels = levels,
    distance = distance,
    features = features,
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
prep.step_image_glcm <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$levels, min = 2, max = 256, arg = "levels")
  check_number_whole(x$distance, min = 1, arg = "distance")
  features <- match_glcm_features(x$features, arg = "features")
  check_background(x$background, arg = "background")
  step_image_glcm_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    levels = as.integer(x$levels),
    distance = as.integer(x$distance),
    features = features,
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
bake.step_image_glcm <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) glcm_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named `<column>_glcm_<feature>`.
glcm_for_column <- function(new_data, col, object) {
  out_names <- glcm_names(col, object$features)
  values <- map_contract(
    new_data[[col]],
    glcm_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    levels = object$levels,
    distance = object$distance,
    features = object$features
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
print.step_image_glcm <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "GLCM features of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_glcm
#' @param x A `step_image_glcm` object.
#' @export
tidy.step_image_glcm <- function(x, ...) {
  features <- paste0("glcm_", x$features)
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
tunable.step_image_glcm <- function(x, ...) {
  tibble::tibble(
    name = c("levels", "distance"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_glcm_levels"),
      list(pkg = "imagerecipes", fun = "image_glcm_distance")
    ),
    source = "recipe",
    component = "step_image_glcm",
    component_id = x$id
  )
}

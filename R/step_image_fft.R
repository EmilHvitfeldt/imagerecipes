#' Fourier spectrum features of images
#'
#' `step_image_fft()` creates a recipe step that computes features from the
#' two-dimensional Fourier transform of an image: either the mean power in
#' bands of spatial frequency (a radial power spectrum) or the magnitudes of the
#' lowest spatial frequencies.
#'
#' \if{html}{\figure{step-image-fft.png}{options: alt='A strip of one photo, the original first, then its centered log power spectrum, and then the photo filtered to each of 4 radial bands of frequency, from the coarse shapes of band 1 to the fine edges of band 4.'}}
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
#'
#' @section The algorithm:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]), the gray values are put on a scale from 0 to 255 and
#' their mean is subtracted, so the zero frequency does not dominate. The
#' Fourier transform is computed with [stats::fft()] and divided by the number
#' of pixels.
#'
#' With `type = "radial"`, the power (the squared magnitude) of every frequency
#' is assigned to one of `bins` bands by its distance from the zero frequency.
#' The distance is measured in cycles per pixel and divided by the highest
#' frequency along an axis, 0.5 cycles per pixel, so the bands cover the same
#' relative frequencies in images of any size. The bands have equal width from 0
#' to 1, and the corners of the spectrum, further out than 1, belong to the last
#' band. The features are the mean power in each band, from the lowest to the
#' highest frequencies. Rotating an image by a quarter turn does not change
#' them. A band that no frequency falls in, which happens for images of a few
#' pixels, is `NA`.
#'
#' With `type = "coefficients"`, the features are the magnitudes of the
#' frequencies `(u, v)` for `u` and `v` from 0 to `size - 1` cycles per image,
#' vertically and horizontally, without the zero frequency `(0, 0)`. This is
#' `size^2 - 1` features. A frequency higher than an axis of the image can hold
#' is `NA`.
#'
#' With `log = TRUE`, every feature `x` is replaced by `log1p(x)`.
#'
#' @section Columns:
#' With `type = "radial"` the new columns are named `<column>_fft_radial_<NN>`,
#' for example `path_fft_radial_1`, and with `type = "coefficients"` they are
#' named `<column>_fft_coef_<u>_<v>`. The number of columns depends on `type`,
#' `bins` and `size` only, and not on the size of the images.
#'
#' A missing or unreadable image gives `NA` for every new column in that row.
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
#' @param type The features to compute, `"radial"` (the default) for the mean
#'   power in `bins` bands of frequency, or `"coefficients"` for the magnitudes
#'   of the `size` lowest frequencies along each axis.
#' @param bins The number of bands for `type = "radial"`, a whole number of at
#'   least 1. Defaults to 8. It can be tuned with [tune::tune()], see
#'   [image_fft_bins()].
#' @param size The number of frequencies along each axis for
#'   `type = "coefficients"`, a whole number of at least 2. Defaults to 4. It
#'   can be tuned with [tune::tune()], see [image_fft_size()].
#' @param log A logical. Should `log1p()` be applied to the features? Defaults
#'   to `TRUE`.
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
#'   feature, such as `"fft_radial_1"`) and `id`.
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
#'   step_image_fft(path, bins = 4)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_fft <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  type = c("radial", "coefficients"),
  bins = 8,
  size = 4,
  log = TRUE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_fft")
) {
  type <- rlang::arg_match(type)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_fft_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      type = type,
      bins = bins,
      size = size,
      log = log,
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

step_image_fft_new <- function(
  terms,
  role,
  trained,
  type,
  bins,
  size,
  log,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_fft",
    terms = terms,
    role = role,
    trained = trained,
    type = type,
    bins = bins,
    size = size,
    log = log,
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
prep.step_image_fft <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$bins, min = 1, arg = "bins")
  check_number_whole(x$size, min = 2, arg = "size")
  check_bool(x$log, arg = "log")
  check_background(x$background, arg = "background")
  step_image_fft_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    type = x$type,
    bins = as.integer(x$bins),
    size = as.integer(x$size),
    log = x$log,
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
bake.step_image_fft <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) fft_for_column(new_data, col, object)
  )
}

fft_for_column <- function(new_data, col, object) {
  out_names <- fft_names(col, object$type, object$bins, object$size)
  values <- map_contract(
    new_data[[col]],
    fft_pixels,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    type = object$type,
    bins = object$bins,
    size = object$size,
    log = object$log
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
print.step_image_fft <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Fourier spectrum features of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_fft
#' @param x A `step_image_fft` object.
#' @export
tidy.step_image_fft <- function(x, ...) {
  param <- if (x$type == "radial") x$bins else x$size
  features <- if (is_trained(x) || is_whole_number(param)) {
    fft_labels(x$type, x$bins, x$size)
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
tunable.step_image_fft <- function(x, ...) {
  radial <- x$type == "radial"
  tibble::tibble(
    name = if (radial) "bins" else "size",
    call_info = list(list(
      pkg = "imagerecipes",
      fun = if (radial) "image_fft_bins" else "image_fft_size"
    )),
    source = "recipe",
    component = "step_image_fft",
    component_id = x$id
  )
}

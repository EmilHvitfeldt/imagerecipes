#' Gabor filter bank features of images
#'
#' `step_image_gabor()` creates a recipe step that filters an image with a bank
#' of Gabor filters of several frequencies (scales) and orientations, and
#' summarizes how strongly each filter responds, a descriptor of its texture.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
#'
#' \if{html}{\figure{step-image-gabor.png}{options: alt='A strip of one photo, the original first and then four gray images of the response of a Gabor filter at one scale to it, for the orientations 0, 45, 90 and 135 degrees. The vertical cable in the photo responds most at 0 degrees, and the bird at the diagonal angles.'}}
#'
#' @section The algorithm:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]) and its mean is removed, so a constant image gives no
#' response. The filters are applied in the frequency domain, with the image
#' mirrored at its edges so that the filtering does not wrap around.
#'
#' A filter is a Gaussian in frequency, centered at the frequency `W` along an
#' angle and elongated across it, with its peak scaled to 1:
#' `exp(-((u' - W)^2 / sigma_u^2 + v'^2 / sigma_v^2) / 2)`, where `u'` and `v'`
#' are the frequencies along and across the angle. Only the Gaussian at `W` is
#' used, and not its mirror image at `-W`, so the response is complex and its
#' magnitude is the local strength of the pattern at that frequency and angle,
#' and not its sign or phase. In the image, the filter is a cosine wave of
#' frequency `W` along the angle, under a Gaussian window.
#'
#' The bank follows Manjunath and Ma (1996). There are `scales` center
#' frequencies from `min_frequency` to `max_frequency` cycles per pixel, each a
#' factor `a = (max_frequency / min_frequency)^(1 / (scales - 1))` above the one
#' before, and `orientations` angles `n * 180 / orientations` degrees, `n` from
#' 0, counterclockwise from the horizontal axis. The angle is the direction the
#' wave changes in, so 0 degrees responds to vertical stripes and 90 degrees to
#' horizontal stripes. With `a`, the widths of the highest filter are
#'
#' `sigma_u = (a - 1) * max_frequency / ((a + 1) * sqrt(2 * log(2)))`
#'
#' `sigma_v = tan(pi / (2 * orientations)) * sqrt(max_frequency^2 / (2 * log(2))
#' - sigma_u^2)`
#'
#' and those of the other scales are in proportion to their center frequency.
#' These are chosen so that the contours where neighboring filters drop to half
#' their peak touch, in frequency and in angle, so the bank covers the plane of
#' frequencies with little overlap. A bank with one scale has no neighbor in
#' frequency, and uses `a = 2`.
#'
#' The `statistics` of the magnitude of the response, over the pixels of the
#' image, are the features: the mean, the strength of the pattern, and the
#' standard deviation, how much it varies over the image.
#'
#' @section Columns:
#' There are `scales * orientations * length(statistics)` columns, named
#' `<column>_gabor_s<scale>_o<orientation>_<statistic>`, for example
#' `path_gabor_s1_o1_mean`. Scale 1 is the lowest frequency, and the numbers are
#' zero-padded to the width of the largest. The columns are ordered by scale,
#' then orientation, then statistic. They depend on the arguments only, and not
#' on the size of the images.
#'
#' A frequency of 0.05 cycles per pixel needs 20 pixels for one cycle, so a
#' small image has no real information at low frequencies. Use
#' [step_image_resize()] to give the images a size that fits the frequencies,
#' for example 64 pixels or more for the defaults.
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
#' @param scales The number of center frequencies, a whole number of at least 1.
#'   Defaults to 4. It can be tuned with [tune::tune()], see
#'   [image_gabor_scales()].
#' @param orientations The number of angles, a whole number of at least 2.
#'   Defaults to 6. It can be tuned with [tune::tune()], see
#'   [image_gabor_orientations()].
#' @param min_frequency The lowest center frequency in cycles per pixel, a number
#'   from 0.001 to 0.5. It must be smaller than `max_frequency` when there is more
#'   than one scale, and is not used with one scale. Defaults to 0.05.
#' @param max_frequency The highest center frequency in cycles per pixel, a number
#'   from 0.001 to 0.5. Defaults to 0.4. It can be tuned with [tune::tune()], see
#'   [image_gabor_max_frequency()].
#' @param statistics The statistics of the magnitude of the response to compute,
#'   `"mean"` and `"sd"`. Defaults to both.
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
#'   feature, such as `"gabor_s1_o1_mean"`) and `id`.
#' @references Manjunath, B. S. and Ma, W. Y. (1996). Texture features for
#'   browsing and retrieval of image data. IEEE Transactions on Pattern Analysis
#'   and Machine Intelligence, 18(8), 837-842.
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
#'   step_image_gabor(path, scales = 2, orientations = 4)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_gabor <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  scales = 4,
  orientations = 6,
  min_frequency = 0.05,
  max_frequency = 0.4,
  statistics = c("mean", "sd"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_gabor")
) {
  statistics <- match_gabor_statistics(statistics)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_gabor_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      scales = scales,
      orientations = orientations,
      min_frequency = min_frequency,
      max_frequency = max_frequency,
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

step_image_gabor_new <- function(
  terms,
  role,
  trained,
  scales,
  orientations,
  min_frequency,
  max_frequency,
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
    subclass = "image_gabor",
    terms = terms,
    role = role,
    trained = trained,
    scales = scales,
    orientations = orientations,
    min_frequency = min_frequency,
    max_frequency = max_frequency,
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
prep.step_image_gabor <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$scales, min = 1, arg = "scales")
  check_number_whole(x$orientations, min = 2, arg = "orientations")
  check_number_decimal(
    x$min_frequency,
    min = 0.001,
    max = 0.5,
    arg = "min_frequency"
  )
  check_number_decimal(
    x$max_frequency,
    min = 0.001,
    max = 0.5,
    arg = "max_frequency"
  )
  check_gabor_frequencies(x$scales, x$min_frequency, x$max_frequency)
  statistics <- match_gabor_statistics(x$statistics, arg = "statistics")
  check_background(x$background, arg = "background")
  step_image_gabor_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    scales = as.integer(x$scales),
    orientations = as.integer(x$orientations),
    min_frequency = as.numeric(x$min_frequency),
    max_frequency = as.numeric(x$max_frequency),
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

# The lowest frequency must be below the highest when there is more than one
# scale, and must not be above it with one.
check_gabor_frequencies <- function(
  scales,
  min_frequency,
  max_frequency,
  call = rlang::caller_env()
) {
  if (scales > 1 && min_frequency >= max_frequency) {
    cli::cli_abort(
      c(
        "{.arg min_frequency} must be smaller than {.arg max_frequency} when {.arg scales} is more than 1.",
        x = "{.arg min_frequency} is {min_frequency} and {.arg max_frequency} is {max_frequency}."
      ),
      call = call
    )
  }
  invisible(NULL)
}

#' @export
bake.step_image_gabor <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) gabor_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named
# `<column>_gabor_s<scale>_o<orientation>_<statistic>`.
gabor_for_column <- function(new_data, col, object) {
  out_names <- gabor_names(
    col,
    object$scales,
    object$orientations,
    object$statistics
  )
  values <- map_contract(
    new_data[[col]],
    gabor_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    scales = object$scales,
    orientations = object$orientations,
    min_frequency = object$min_frequency,
    max_frequency = object$max_frequency,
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
print.step_image_gabor <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Gabor features of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_gabor
#' @param x A `step_image_gabor` object.
#' @export
tidy.step_image_gabor <- function(x, ...) {
  # Untrained steps may hold `tune()`, which has no number of features to list.
  known <- is_trained(x) ||
    (gabor_count_known(x$scales, 1) && gabor_count_known(x$orientations, 2))
  features <- if (known) {
    gabor_labels(x$scales, x$orientations, x$statistics)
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

gabor_count_known <- function(x, min) {
  is.numeric(x) && length(x) == 1L && !is.na(x) && x == round(x) && x >= min
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_gabor <- function(x, ...) {
  tibble::tibble(
    name = c("scales", "orientations", "max_frequency"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_gabor_scales"),
      list(pkg = "imagerecipes", fun = "image_gabor_orientations"),
      list(pkg = "imagerecipes", fun = "image_gabor_max_frequency")
    ),
    source = "recipe",
    component = "step_image_gabor",
    component_id = x$id
  )
}

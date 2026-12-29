#' Quality measures of images
#'
#' `step_image_quality()` creates a recipe step that measures the technical
#' quality of an image: how sharp, bright, contrasty, noisy, colorful and
#' saturated it is, and how much information it holds.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
#'
#' The new columns are named `<column>_<measure>`, for example `path_blur` and
#' `path_brightness`, and are ordered as in `measures`'s default, whatever order
#' they were given in. There is one value per image, not one per channel.
#'
#' The measures are computed on unit-range pixel values of the image as it is
#' at this point of the recipe. A normalization recorded by
#' [step_image_normalize()] is not applied, because it would change what the
#' measures describe. The luminance is the weighted sum of the channels with the
#' Rec. 709 weights (0.2126, 0.7152 and 0.0722), and the channel itself for a
#' grayscale contract.
#'
#' * `"blur"`: the variance of the response of the luminance to the 3 x 3
#'   Laplacian kernel, over the pixels that have all eight neighbors. A sharp
#'   image has strong edges and a high value, a blurry image a low one.
#' * `"brightness"`: the mean of the luminance.
#' * `"contrast"`: the standard deviation of the luminance (the RMS contrast).
#' * `"noise"`: the estimate of the standard deviation of the noise by Immerkaer
#'   (1996), from the luminance convolved with a Laplacian-difference mask.
#' * `"colorfulness"`: the measure of Hasler and Suesstrunk (2003) on unit-range
#'   values, `sqrt(sd_rg^2 + sd_yb^2) + 0.3 * sqrt(mean_rg^2 + mean_yb^2)`, where
#'   `rg = R - G` and `yb = 0.5 * (R + G) - B`.
#' * `"entropy"`: the Shannon entropy in bits of a 256-bin histogram of the
#'   luminance. The bins span the minimum and maximum of the luminance in that
#'   image, and a constant image has an entropy of 0.
#' * `"saturation"`: the mean of the HSV saturation of the pixels,
#'   `(max - min) / max`, which is 0 for black pixels.
#'
#' A grayscale image has no color, so its `"colorfulness"` and `"saturation"`
#' are 0. The standard deviations and the variance are population values. The
#' `"blur"` and `"noise"` measures need an image of at least 3 x 3 pixels and
#' are `NA` for a smaller one.
#'
#' A missing or unreadable image gives `NA` for every new column in that row.
#' Images are coerced to the contract learned from the training set, see
#' [image_contract()].
#'
#' The measures are computed at full resolution, and `"blur"` and `"noise"`
#' hold several image-sized matrices in memory at once. For large photos, use
#' [step_image_resize()] first.
#'
#' The measures can be used as features, or to find images that are unusable.
#' This step does not drop rows. Follow it with [recipes::step_filter()], or
#' filter the baked data, as in the example.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Defaults to `"predictor"`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param measures The measures to compute, any of `"blur"`, `"brightness"`,
#'   `"contrast"`, `"noise"`, `"colorfulness"`, `"entropy"` and `"saturation"`.
#'   Defaults to all seven.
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
#'   a tibble with columns `terms` (the image column), `value` (the measure,
#'   such as `"blur"`) and `id`.
#' @references Immerkaer, J. (1996). Fast noise variance estimation. Computer
#'   Vision and Image Understanding, 64(2), 300-302.
#'
#'   Hasler, D. and Suesstrunk, S. (2003). Measuring colorfulness in natural
#'   images. Human Vision and Electronic Imaging VIII, SPIE 5007.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' tiles <- image_example_data("tiles")
#'
#' rec <- recipe(label ~ path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_quality(path, measures = c("blur", "brightness"))
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#'
#' # Drop images that are too blurry to use
#' rec |>
#'   step_filter(path_blur > 0.001, skip = TRUE) |>
#'   prep() |>
#'   bake(new_data = NULL)
#' @export
step_image_quality <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  measures = quality_measures,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_quality")
) {
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_quality_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      measures = measures,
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

step_image_quality_new <- function(
  terms,
  role,
  trained,
  measures,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_quality",
    terms = terms,
    role = role,
    trained = trained,
    measures = measures,
    background = background,
    coercion = coercion,
    contracts = contracts,
    columns = columns,
    keep_original_cols = keep_original_cols,
    skip = skip,
    id = id
  )
}

quality_measures <- c(
  "blur",
  "brightness",
  "contrast",
  "noise",
  "colorfulness",
  "entropy",
  "saturation"
)

# Matches `measures` against the measures, keeping at least one, in the order of
# `quality_measures`.
match_quality_measures <- function(
  measures,
  arg = rlang::caller_arg(measures),
  call = rlang::caller_env()
) {
  if (length(measures) == 0L) {
    cli::cli_abort(
      "{.arg {arg}} must have at least one measure, not an empty vector.",
      call = call
    )
  }
  # `arg_match()` needs a symbol, so `measures` is matched under its own name.
  measures <- rlang::arg_match(
    measures,
    values = quality_measures,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
  quality_measures[quality_measures %in% measures]
}

#' @export
prep.step_image_quality <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_background(x$background, arg = "background")
  measures <- match_quality_measures(x$measures, arg = "measures")
  step_image_quality_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    measures = measures,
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
bake.step_image_quality <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) quality_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named `<column>_<measure>`.
quality_for_column <- function(new_data, col, object) {
  out_names <- paste0(col, "_", object$measures)
  values <- map_contract(
    new_data[[col]],
    quality_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    measures = object$measures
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

# The measures of one image, in the order of `measures`.
quality_one <- function(px, measures) {
  px <- pixels_as_double(px)
  d <- dim(px)
  # Contracts only give 1 (gray) or 3 (color) channels.
  stopifnot(d[3] %in% c(1L, 3L))
  lum <- image_luminance(px)
  rgb <- if (d[3] == 3L) {
    list(r = px[,, 1], g = px[,, 2], b = px[,, 3])
  }
  values <- purrr::map_dbl(measures, \(m) {
    switch(
      m,
      blur = image_blur(lum),
      brightness = mean(lum),
      contrast = pop_sd(lum),
      noise = image_noise(lum),
      colorfulness = image_colorfulness(rgb),
      entropy = channel_entropy(lum),
      saturation = image_saturation(rgb)
    )
  })
  values
}

# The Rec. 709 luminance as a height x width matrix.
image_luminance <- function(px) {
  d <- dim(px)
  if (d[3] == 1L) {
    return(matrix(px, nrow = d[1], ncol = d[2]))
  }
  0.2126 * px[,, 1] + 0.7152 * px[,, 2] + 0.0722 * px[,, 3]
}

pop_var <- function(x) {
  mean((x - mean(x))^2)
}

pop_sd <- function(x) {
  sqrt(pop_var(x))
}

# Convolution with a 3 x 3 kernel over the pixels that have all eight
# neighbors. The kernels used are symmetric, so there is no need to flip them.
conv3 <- function(m, kernel) {
  h <- nrow(m)
  w <- ncol(m)
  out <- matrix(0, nrow = h - 2L, ncol = w - 2L)
  for (i in 0:2) {
    for (j in 0:2) {
      if (kernel[i + 1L, j + 1L] != 0) {
        out <- out +
          kernel[i + 1L, j + 1L] * m[(1:(h - 2L)) + i, (1:(w - 2L)) + j]
      }
    }
  }
  out
}

laplacian_kernel <- matrix(c(0, 1, 0, 1, -4, 1, 0, 1, 0), nrow = 3)
noise_kernel <- matrix(c(1, -2, 1, -2, 4, -2, 1, -2, 1), nrow = 3)

has_3x3 <- function(m) {
  nrow(m) >= 3L && ncol(m) >= 3L
}

image_blur <- function(lum) {
  if (!has_3x3(lum)) {
    return(NA_real_)
  }
  pop_var(conv3(lum, laplacian_kernel))
}

# Immerkaer's estimate of the standard deviation of the noise.
image_noise <- function(lum) {
  if (!has_3x3(lum)) {
    return(NA_real_)
  }
  resp <- conv3(lum, noise_kernel)
  sqrt(pi / 2) * sum(abs(resp)) / (6 * length(resp))
}

# Hasler and Suesstrunk's colorfulness. A grayscale image has none.
image_colorfulness <- function(rgb) {
  if (is.null(rgb)) {
    return(0)
  }
  rg <- rgb$r - rgb$g
  yb <- 0.5 * (rgb$r + rgb$g) - rgb$b
  sqrt(pop_var(rg) + pop_var(yb)) + 0.3 * sqrt(mean(rg)^2 + mean(yb)^2)
}

image_saturation <- function(rgb) {
  if (is.null(rgb)) {
    return(0)
  }
  hi <- pmax(rgb$r, rgb$g, rgb$b)
  lo <- pmin(rgb$r, rgb$g, rgb$b)
  mean(ifelse(hi == 0, 0, (hi - lo) / hi))
}

#' @export
print.step_image_quality <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Measuring image quality of "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_quality
#' @param x A `step_image_quality` object.
#' @export
tidy.step_image_quality <- function(x, ...) {
  cols <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  measures <- match_quality_measures(x$measures, arg = "measures")
  res <- tibble::tibble(
    terms = rep(cols, each = length(measures)),
    value = rep(measures, times = length(cols))
  )
  res$id <- rep(x$id, nrow(res))
  res
}

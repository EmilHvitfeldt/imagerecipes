#' Summary statistics of image channels
#'
#' `step_image_summary()` creates a recipe step that computes summary statistics
#' of each color channel of an image: the mean, the standard deviation,
#' percentiles and the entropy. It is an extraction step: the new columns are
#' predictors, and pixels are decoded for the duration of the step and not
#' stored.
#'
#' The new columns are named `<column>_<channel>_<feature>`, for example
#' `path_r_mean`, `path_g_p50` and `path_b_entropy`. The channel is `r`, `g` and
#' `b` for a color contract and `gray` for a grayscale contract, see
#' [image_contract()]. Percentiles are named by their percent, zero-padded to
#' the same width (`p05`, `p50`), and a fractional percent uses an underscore
#' (`p2_5`). The columns are ordered by channel, then by feature: mean,
#' standard deviation, percentiles from low to high, and entropy.
#'
#' All statistics are computed on unit-range pixel values, with the
#' normalization recorded by [step_image_normalize()] applied when there is one.
#' The standard deviation is the sample standard deviation, so it is `NA` for
#' an image with a single pixel. Percentiles use [stats::quantile()] with its
#' default type 7. The entropy is the Shannon entropy in bits of a 256-bin
#' histogram of the channel. The bins span the minimum and maximum of that
#' channel in that image, so it does not change with a normalization, and a
#' constant channel has an entropy of 0.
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
#' @param stats The statistics to compute, any of `"mean"`, `"sd"`,
#'   `"percentile"` and `"entropy"`. Defaults to all four.
#' @param probs The probabilities of the percentiles, numbers between 0 and 1
#'   without duplicates. Defaults to `c(0.1, 0.5, 0.9)`. Only used when `stats`
#'   includes `"percentile"`.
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
#'   a tibble with columns `terms` (the image column), `value` (the statistic,
#'   such as `"mean"` or `"p50"`), `channel` (`"r"`, `"g"`, `"b"` or `"gray"`,
#'   and `NA` until the recipe is trained) and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' paths <- tempfile(fileext = c(".png", ".png"))
#' magick::image_write(magick::image_blank(8, 6, color = "tomato"), paths[[1]])
#' magick::image_write(magick::image_blank(8, 6, color = "steelblue"), paths[[2]])
#' dat <- data.frame(path = c(paths, NA), y = 1:3)
#'
#' rec <- recipe(y ~ path, data = dat) |>
#'   step_image_read(path) |>
#'   step_image_summary(path, stats = c("mean", "percentile"), probs = 0.5)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_summary <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  stats = c("mean", "sd", "percentile", "entropy"),
  probs = c(0.1, 0.5, 0.9),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_summary")
) {
  stats <- match_summary_stats(stats)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_summary_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      stats = stats,
      probs = probs,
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

step_image_summary_new <- function(
  terms,
  role,
  trained,
  stats,
  probs,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_summary",
    terms = terms,
    role = role,
    trained = trained,
    stats = stats,
    probs = probs,
    background = background,
    coercion = coercion,
    contracts = contracts,
    columns = columns,
    keep_original_cols = keep_original_cols,
    skip = skip,
    id = id
  )
}

summary_stats <- c("mean", "sd", "percentile", "entropy")

# Matches `stats` against the statistics, keeping at least one.
match_summary_stats <- function(
  stats,
  arg = rlang::caller_arg(stats),
  call = rlang::caller_env()
) {
  if (length(stats) == 0L) {
    cli::cli_abort(
      "{.arg {arg}} must have at least one statistic, not an empty vector.",
      call = call
    )
  }
  # `arg_match()` needs a symbol, so `stats` is matched under its own name.
  rlang::arg_match(
    stats,
    values = summary_stats,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
}

#' @export
prep.step_image_summary <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_background(x$background, arg = "background")
  stats <- match_summary_stats(x$stats, arg = "stats")
  check_probs(x$probs, arg = "probs")
  step_image_summary_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    stats = stats,
    probs = sort(x$probs),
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
bake.step_image_summary <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    channels <- contract_channels(object$contracts[[col]])
    out_names <- summary_names(col, channels, object$stats, object$probs)
    values <- map_contract(
      new_data[[col]],
      summary_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      coercion = object$coercion,
      norm = image_norm(new_data[[col]]),
      stats = object$stats,
      probs = object$probs
    )
    values <- purrr::map(values, \(v) {
      if (is.null(v)) rep(NA_real_, length(out_names)) else v
    })
    res <- matrix(
      as.numeric(unlist(values)),
      nrow = length(values),
      ncol = length(out_names),
      byrow = TRUE,
      dimnames = list(NULL, out_names)
    )
    new_data <- vctrs::vec_cbind(
      new_data,
      tibble::as_tibble(res),
      .name_repair = "minimal"
    )
  }
  recipes::remove_original_cols(new_data, object, col_names)
}

# The number of channels of a contract. A contract learned from a column with
# no readable images has none, and is treated as color.
contract_channels <- function(contract) {
  channels <- contract$channels
  if (is.na(channels)) 3L else channels
}

summary_channels <- function(channels) {
  if (channels == 1L) "gray" else c("r", "g", "b")
}

# The percentile names, such as "p05" and "p50". The integer part of the percent
# is zero-padded to the same width, and a fractional part follows an underscore.
percentile_names <- function(probs) {
  if (length(probs) == 0L) {
    return(character())
  }
  percent <- format(
    round(sort(probs) * 100, 6),
    scientific = FALSE,
    trim = TRUE,
    drop0trailing = TRUE
  )
  parts <- strsplit(percent, ".", fixed = TRUE)
  whole <- purrr::map_chr(parts, 1L)
  whole <- paste0(strrep("0", max(nchar(whole)) - nchar(whole)), whole)
  fraction <- purrr::map_chr(parts, \(p) {
    if (length(p) > 1L) paste0("_", p[[2]]) else ""
  })
  paste0("p", whole, fraction)
}

# The statistics of one channel, in the order of the columns.
summary_features <- function(stats, probs) {
  c(
    if ("mean" %in% stats) "mean",
    if ("sd" %in% stats) "sd",
    if ("percentile" %in% stats) percentile_names(probs),
    if ("entropy" %in% stats) "entropy"
  )
}

summary_names <- function(column, channels, stats, probs) {
  features <- summary_features(stats, probs)
  channel <- summary_channels(channels)
  paste0(
    column,
    "_",
    rep(channel, each = length(features)),
    "_",
    rep(features, times = length(channel))
  )
}

summary_one <- function(px, norm = NULL, stats, probs) {
  px <- pixels_for_use(px, norm)
  m <- matrix(px, ncol = dim(px)[3])
  probs <- sort(probs)
  values <- purrr::map(seq_len(ncol(m)), \(j) {
    x <- m[, j]
    c(
      if ("mean" %in% stats) mean(x),
      if ("sd" %in% stats) stats::sd(x),
      if ("percentile" %in% stats) {
        stats::quantile(x, probs, names = FALSE, type = 7)
      },
      if ("entropy" %in% stats) channel_entropy(x)
    )
  })
  unlist(values)
}

# Shannon entropy in bits of a histogram with equal-width bins between the
# minimum and the maximum of `x`.
channel_entropy <- function(x, bins = 256L) {
  range <- range(x)
  if (range[[1]] == range[[2]]) {
    return(0)
  }
  bin <- pmin(
    floor((x - range[[1]]) / (range[[2]] - range[[1]]) * bins),
    bins - 1
  )
  p <- tabulate(bin + 1, nbins = bins)
  p <- p[p > 0] / length(x)
  -sum(p * log2(p))
}

check_probs <- function(
  probs,
  arg = rlang::caller_arg(probs),
  call = rlang::caller_env()
) {
  valid <- is.numeric(probs) &&
    length(probs) >= 1L &&
    !anyNA(probs) &&
    all(is.finite(probs)) &&
    all(probs >= 0 & probs <= 1) &&
    !anyDuplicated(probs)
  if (!valid) {
    cli::cli_abort(
      "{.arg {arg}} must be a numeric vector of unique probabilities between 0 and 1.",
      call = call
    )
  }
  invisible(NULL)
}

#' @export
print.step_image_summary <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Summarizing images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_summary
#' @param x A `step_image_summary` object.
#' @export
tidy.step_image_summary <- function(x, ...) {
  if (is_trained(x)) {
    rows <- purrr::map(x$columns, \(col) {
      features <- summary_features(x$stats, x$probs)
      channel <- summary_channels(contract_channels(x$contracts[[col]]))
      tibble::tibble(
        terms = col,
        value = rep(features, times = length(channel)),
        channel = rep(channel, each = length(features))
      )
    })
  } else {
    selected <- sel2char(x$terms)
    features <- summary_features(x$stats, x$probs)
    rows <- list(
      tibble::tibble(
        terms = rep(selected, each = length(features)),
        value = rep(features, times = length(selected)),
        channel = rep(NA_character_, length(selected) * length(features))
      )
    )
  }
  res <- vctrs::vec_rbind(
    !!!rows,
    .ptype = tibble::tibble(
      terms = character(),
      value = character(),
      channel = character()
    )
  )
  res$id <- rep(x$id, nrow(res))
  res
}

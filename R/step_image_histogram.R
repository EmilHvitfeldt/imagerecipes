#' Color histograms of image channels
#'
#' `step_image_histogram()` creates a recipe step that computes a binned
#' histogram of each color channel of an image.
#'
#' The new columns are named `<column>_<channel>_bin<NN>`, for example
#' `path_r_bin01` and `path_b_bin16`. The channel is `r`, `g` and `b` for a
#' color contract and `gray` for a grayscale contract, see [image_contract()].
#' The bin number is zero-padded to the same width, and the columns are ordered
#' by channel, then by bin from dark to bright.
#'
#' The `bins` bins have equal width and span the fixed range 0 to 1 of the
#' unit-range pixel values, so the histograms of different images are
#' comparable. The last bin includes the value 1. Each value is the proportion
#' of the pixels of the channel in that bin, so the values of a channel sum to
#' 1. The histogram is of the pixel intensities themselves: a normalization
#' recorded by [step_image_normalize()] is not applied, because it moves the
#' values out of the range 0 to 1.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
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
#' @param bins The number of bins of each channel, a whole number from 1 to
#'   256. Defaults to 16. It can be tuned with [tune::tune()], see
#'   [image_bins()].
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
#'   a tibble with columns `terms` (the image column), `value` (the bin, such
#'   as `"bin01"`), `channel` (`"r"`, `"g"`, `"b"` or `"gray"`, and `NA` until
#'   the recipe is trained) and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' tiles <- image_example_data("tiles")
#'
#' # A missing path gives missing histograms
#' tiles$path[2] <- NA
#'
#' rec <- recipe(label ~ path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_histogram(path, bins = 4)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_histogram <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  bins = 16,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_histogram")
) {
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_histogram_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      bins = bins,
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

step_image_histogram_new <- function(
  terms,
  role,
  trained,
  bins,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_histogram",
    terms = terms,
    role = role,
    trained = trained,
    bins = bins,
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
prep.step_image_histogram <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$bins, min = 1, max = 256, arg = "bins")
  check_background(x$background, arg = "background")
  step_image_histogram_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    bins = as.integer(x$bins),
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
bake.step_image_histogram <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) histogram_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named `<column>_<channel>_bin<NN>`.
histogram_for_column <- function(new_data, col, object) {
  channels <- contract_channels(object$contracts[[col]])
  out_names <- histogram_names(col, channels, object$bins)
  values <- map_contract(
    new_data[[col]],
    histogram_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    bins = object$bins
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

# The bin labels, such as "bin01" to "bin16". The number is zero-padded to the
# width of the number of bins.
histogram_bins <- function(bins) {
  bins <- as.integer(bins)
  paste0("bin", formatC(seq_len(bins), width = nchar(bins), flag = "0"))
}

histogram_names <- function(column, channels, bins) {
  features <- histogram_bins(bins)
  channel <- summary_channels(channels)
  paste0(
    column,
    "_",
    rep(channel, each = length(features)),
    "_",
    rep(features, times = length(channel))
  )
}

# The proportion of pixels in each of `bins` equal-width bins over 0 to 1, for
# each channel in turn. The last bin includes 1. Values outside 0 to 1 go in the
# first or last bin, and `NaN` is left out of the counts and the denominator.
# The small offset keeps values on a bin edge, such as 29 / 255 * 100, from
# falling into the lower bin through floating point error.
histogram_one <- function(px, bins) {
  px <- pixels_as_double(px)
  m <- matrix(px, ncol = dim(px)[3])
  values <- purrr::map(seq_len(ncol(m)), \(j) {
    x <- m[, j]
    x <- x[!is.na(x)]
    if (length(x) == 0) {
      return(rep(NA_real_, bins))
    }
    bin <- pmin(pmax(floor(x * bins + 1e-9), 0), bins - 1) + 1
    tabulate(bin, nbins = bins) / length(x)
  })
  unlist(values)
}

#' @export
print.step_image_histogram <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Histograms of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_histogram
#' @param x A `step_image_histogram` object.
#' @export
tidy.step_image_histogram <- function(x, ...) {
  # Untrained steps may hold `tune()`, which has no bins to list.
  features <- if (is_trained(x) || is_whole_number(x$bins)) {
    histogram_bins(x$bins)
  } else {
    character()
  }
  if (is_trained(x)) {
    rows <- purrr::map(x$columns, \(col) {
      channel <- summary_channels(contract_channels(x$contracts[[col]]))
      tibble::tibble(
        terms = col,
        value = rep(features, times = length(channel)),
        channel = rep(channel, each = length(features))
      )
    })
  } else {
    selected <- sel2char(x$terms)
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

is_whole_number <- function(x) {
  is.numeric(x) && length(x) == 1L && !is.na(x) && x >= 1 && x == round(x)
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_histogram <- function(x, ...) {
  tibble::tibble(
    name = "bins",
    call_info = list(list(pkg = "imagerecipes", fun = "image_bins")),
    source = "recipe",
    component = "step_image_histogram",
    component_id = x$id
  )
}

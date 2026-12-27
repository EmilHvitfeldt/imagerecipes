#' Normalize images by channel
#'
#' `step_image_normalize()` creates a recipe step that records per-channel
#' normalization constants on an image column. It does not rewrite pixels: the
#' constants are stored on the column and applied when the pixels are used, by
#' later steps such as [step_image_summary()] and by [image_array()]. The column
#' keeps its native depth, and references stay references.
#'
#' @section Methods:
#' * `"channel"` learns the mean and standard deviation of each channel from the
#'   training images.
#' * `"image"` standardizes each image by its own channel means and standard
#'   deviations. Nothing is learned.
#' * `"scale"` only scales to the unit range, which pixels already are when
#'   they are used. It records a mean of 0 and a standard deviation of 1.
#' * `"imagenet"` and `"clip"` use the constants of the encoder with that name.
#'   They need a color contract, so the step errors for grayscale images.
#'
#' @section Estimation:
#' The constants of `"channel"` are computed on unit-range pixels, one image at
#' a time, so the training images are never held in memory together. The
#' variance is combined across images with a numerically stable update. The
#' standard deviation is the population standard deviation. A channel with a
#' standard deviation below `1e-6` is constant, and it is centered but not
#' scaled. Missing and unreadable images are ignored.
#'
#' @section Where to put the step:
#' Put this step last. Constants are computed from the pixels as they are at
#' this point in the recipe, and a nonlinear step after it would see the raw
#' pixels, not the normalized ones. A column that already has constants can't be
#' normalized again, and image columns with different constants can't be
#' combined.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param method How to normalize: `"channel"` (the default), `"image"`,
#'   `"scale"`, `"imagenet"` or `"clip"`. See the Methods section.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
#' @param coercion What to do when images are coerced to the contract:
#'   `"silent"` (the default) or `"warn"` for one warning per column. See
#'   [image_contract()].
#' @param stats A list of per-column normalization constants. This is a
#'   placeholder and will be populated once [recipes::prep()] is used.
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
#'   a tibble with columns `terms` (the image column), `method`, `channel`
#'   (`"r"`, `"g"`, `"b"` or `"gray"`, and `NA` until the recipe is trained or
#'   for `"image"`), `mean`, `sd` and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' paths <- tempfile(fileext = c(".png", ".png"))
#' magick::image_write(magick::image_blank(8, 6, color = "tomato"), paths[[1]])
#' magick::image_write(magick::image_blank(8, 6, color = "steelblue"), paths[[2]])
#' dat <- data.frame(path = paths, y = 1:2)
#'
#' rec <- recipe(y ~ path, data = dat) |>
#'   step_image_read(path) |>
#'   step_image_normalize(path)
#'
#' prepped <- prep(rec)
#' tidy(prepped, number = 2)
#' bake(prepped, new_data = NULL)$path
#' @export
step_image_normalize <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  method = c("channel", "image", "scale", "imagenet", "clip"),
  background = "white",
  coercion = c("silent", "warn"),
  stats = NULL,
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_normalize")
) {
  method <- rlang::arg_match(method)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_normalize_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      background = background,
      coercion = coercion,
      stats = stats,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_normalize_new <- function(
  terms,
  role,
  trained,
  method,
  background,
  coercion,
  stats,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_normalize",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    background = background,
    coercion = coercion,
    stats = stats,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_normalize <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_background(x$background, arg = "background")
  contracts <- image_contracts(training, col_names, x$background)
  stats <- purrr::map(col_names, \(col) {
    normalize_stats(
      x$method,
      training[[col]],
      contracts[[col]],
      column = col,
      background = x$background,
      coercion = x$coercion
    )
  })
  names(stats) <- col_names
  step_image_normalize_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    background = x$background,
    coercion = x$coercion,
    stats = stats,
    contracts = contracts,
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

# The `norm` field to record on one column.
normalize_stats <- function(
  method,
  x,
  contract,
  column,
  background,
  coercion,
  call = rlang::caller_env()
) {
  channels <- contract_channels(contract)
  switch(
    method,
    image = list(per_image = TRUE),
    scale = list(mean = rep(0, channels), sd = rep(1, channels)),
    channel = channel_stats(x, contract, column, background, coercion),
    {
      preset <- norm_presets()[[method]]
      if (channels != length(preset$mean)) {
        cli::cli_abort(
          c(
            "{.val {method}} needs color images, but {.field {column}} is grayscale.",
            i = "Use {.code method = \"channel\"} or a color image contract."
          ),
          call = call
        )
      }
      preset
    }
  )
}

# Streams one image at a time and merges the per-image moments, so the variance
# stays stable and every image is decoded once.
channel_stats <- function(x, contract, column, background, coercion) {
  channels <- contract_channels(contract)
  moments <- map_contract(
    x,
    channel_moments,
    contract = contract,
    column = column,
    background = background,
    coercion = coercion
  )
  moments <- purrr::compact(moments)
  total <- Reduce(
    merge_moments,
    moments,
    list(n = 0, mean = rep(0, channels), m2 = rep(0, channels))
  )
  sd <- if (total$n > 0) sqrt(total$m2 / total$n) else rep(1, channels)
  list(mean = total$mean, sd = safe_sd(sd))
}

channel_moments <- function(px) {
  m <- matrix(pixels_as_double(px), ncol = dim(px)[3])
  mean <- colMeans(m)
  list(
    n = nrow(m),
    mean = mean,
    m2 = colSums(sweep(m, 2, mean, "-")^2)
  )
}

# Chan et al.'s update for combining the count, mean and centered sum of squares
# of two groups.
merge_moments <- function(a, b) {
  n <- a$n + b$n
  delta <- b$mean - a$mean
  list(
    n = n,
    mean = a$mean + delta * b$n / n,
    m2 = a$m2 + b$m2 + delta^2 * a$n * b$n / n
  )
}

#' @export
bake.step_image_normalize <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    if (!is.null(image_norm(new_data[[col]]))) {
      cli::cli_abort(
        c(
          "{.field {col}} is already normalized.",
          x = "It has norm: {format_norm(image_norm(new_data[[col]]))}.",
          i = "Use one {.fn step_image_normalize} per column."
        ),
        class = "imagerecipes_norm_exists"
      )
    }
    # Only records the constants on the column. Nothing is decoded or rewritten,
    # so references stay references and pixels stay at native depth.
    new_data[[col]] <- new_image(
      vctrs::vec_data(new_data[[col]]),
      norm = object$stats[[col]]
    )
  }
  new_data
}

#' @export
print.step_image_normalize <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Normalizing images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_normalize
#' @param x A `step_image_normalize` object.
#' @export
tidy.step_image_normalize <- function(x, ...) {
  if (is_trained(x)) {
    rows <- purrr::map(x$columns, \(col) {
      norm <- x$stats[[col]]
      if (isTRUE(norm$per_image)) {
        return(tibble::tibble(
          terms = col,
          channel = NA_character_,
          mean = NA_real_,
          sd = NA_real_
        ))
      }
      tibble::tibble(
        terms = col,
        channel = summary_channels(length(norm$mean)),
        mean = norm$mean,
        sd = norm$sd
      )
    })
    res <- vctrs::vec_rbind(
      !!!rows,
      .ptype = tibble::tibble(
        terms = character(),
        channel = character(),
        mean = double(),
        sd = double()
      )
    )
  } else {
    terms <- sel2char(x$terms)
    res <- tibble::tibble(
      terms = terms,
      channel = rep(NA_character_, length(terms)),
      mean = rep(NA_real_, length(terms)),
      sd = rep(NA_real_, length(terms))
    )
  }
  res <- tibble::add_column(res, method = rep(x$method, nrow(res)), .after = 1)
  res$id <- rep(x$id, nrow(res))
  res
}

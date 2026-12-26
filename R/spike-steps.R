# SPIKE: throwaway prototypes of the four step kinds, used to test the `image`
# class inside recipes. To be replaced by the real steps (step 2 and 3 of the
# sequencing in the plan) and deleted.

# Creation ---------------------------------------------------------------------

#' Read images from file paths
#'
#' `step_image_read()` creates a recipe step that turns a column of file
#' paths into an `image` column. The files are not decoded: each element is a
#' reference to the file, and pixels are only read by later steps.
#'
#' A path that is missing or can't be read does not cause an error. It gives
#' a missing image for that row.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param columns A character string of the selected variable names. This
#'   field is a placeholder and will be populated once [recipes::prep()] is
#'   used.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations.
#' @family image steps
#' @export
step_image_read <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_read")
) {
  add_step(
    recipe,
    step_image_read_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_read_new <- function(terms, role, trained, columns, skip, id) {
  step(
    subclass = "image_read",
    terms = terms,
    role = role,
    trained = trained,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_read <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  # prep() turns strings into factors by default (strings_as_factors = TRUE),
  # so the path column arrives as a factor and must be accepted.
  recipes::check_type(training[, col_names], types = c("string", "factor"))
  step_image_read_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_read <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    new_data[[col]] <- image_ref(new_data[[col]])
  }
  new_data
}

# Transform --------------------------------------------------------------------

#' Resize images
#'
#' `step_image_resize()` creates a recipe step that resizes images to a fixed
#' size. The aspect ratio is not preserved.
#'
#' A missing or unreadable image gives a missing image for that row. Images
#' are coerced to the contract learned from the training set, see
#' [image_contract()].
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param columns A character string of the selected variable names. This
#'   field is a placeholder and will be populated once [recipes::prep()] is
#'   used.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @param width,height The width and height in pixels to resize to.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
#' @param coercion What to do when images are coerced to the contract:
#'   `"silent"` (the default) or `"warn"` for one warning per column. See
#'   [image_contract()].
#' @param contracts A list of image contracts, one per column. This is a
#'   placeholder and will be populated once [recipes::prep()] is used. See
#'   [image_contract()].
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations.
#' @family image steps
#' @export
step_image_resize <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  width = 32,
  height = 32,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_resize")
) {
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_resize_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      width = width,
      height = height,
      background = background,
      coercion = coercion,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_resize_new <- function(
  terms,
  role,
  trained,
  width,
  height,
  background,
  coercion,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_resize",
    terms = terms,
    role = role,
    trained = trained,
    width = width,
    height = height,
    background = background,
    coercion = coercion,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_resize <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_background(x$background, arg = "background")
  step_image_resize_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    width = x$width,
    height = x$height,
    background = x$background,
    coercion = x$coercion,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

resize_one <- function(px, width, height) {
  img <- magick::image_resize(
    pixels_to_magick(px),
    paste0(width, "x", height, "!")
  )
  magick_to_pixels(img, path = attr(px, "path"))
}

#' @export
bake.step_image_resize <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    resized <- map_contract(
      new_data[[col]],
      resize_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      coercion = object$coercion,
      width = object$width,
      height = object$height
    )
    new_data[[col]] <- new_image(resized, norm = image_norm(new_data[[col]]))
  }
  new_data
}

# Transform, trained -----------------------------------------------------------

#' Normalize images by channel
#'
#' `step_image_normalize()` creates a recipe step that learns the mean and
#' standard deviation of each color channel from the training set. The
#' constants are recorded on the column and applied when the pixels are used
#' by later steps. A constant channel is centered but not scaled.
#'
#' Missing or unreadable images are ignored when estimating the constants. The
#' constants have one value per channel of the contract learned from the
#' training set, see [image_contract()].
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param columns A character string of the selected variable names. This
#'   field is a placeholder and will be populated once [recipes::prep()] is
#'   used.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @param stats A list of per-column means and standard deviations. This is
#'   a placeholder and will be populated once [recipes::prep()] is used.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
#' @param coercion What to do when images are coerced to the contract:
#'   `"silent"` (the default) or `"warn"` for one warning per column. See
#'   [image_contract()].
#' @param contracts A list of image contracts, one per column. This is a
#'   placeholder and will be populated once [recipes::prep()] is used. See
#'   [image_contract()].
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations.
#' @family image steps
#' @export
step_image_normalize <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  background = "white",
  coercion = c("silent", "warn"),
  stats = NULL,
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_normalize")
) {
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_normalize_new(
      terms = enquos(...),
      role = role,
      trained = trained,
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
  stats <- lapply(col_names, \(col) {
    # Stream one image at a time, keep running sums per channel.
    sums <- map_contract(
      training[[col]],
      \(px) {
        m <- matrix(pixels_as_double(px), ncol = dim(px)[3])
        list(n = nrow(m), s = colSums(m), ss = colSums(m^2))
      },
      contract = contracts[[col]],
      column = col,
      background = x$background,
      coercion = x$coercion
    )
    sums <- purrr::compact(sums)
    channels <- contracts[[col]]$channels
    if (is.na(channels)) {
      channels <- 3L
    }
    n <- sum(purrr::map_dbl(sums, "n"))
    s <- Reduce(`+`, purrr::map(sums, "s"), rep(0, channels))
    ss <- Reduce(`+`, purrr::map(sums, "ss"), rep(0, channels))
    mean <- s / n
    # The one-pass variance can come out slightly negative for constant
    # channels, so clamp it.
    sd <- sqrt(pmax(ss / n - mean^2, 0))
    # A constant channel is centered but not scaled. Rounding leaves a constant
    # channel with an sd around 1e-8 rather than 0, so use a tolerance.
    sd[sd < 1e-6] <- 1
    list(mean = mean, sd = sd)
  })
  names(stats) <- col_names
  step_image_normalize_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    background = x$background,
    coercion = x$coercion,
    stats = stats,
    contracts = contracts,
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_normalize <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  # Only records the constants on the column. Nothing is decoded or rewritten,
  # so references stay references and pixels stay at native depth.
  for (col in col_names) {
    new_data[[col]] <- new_image(
      vctrs::vec_data(new_data[[col]]),
      norm = object$stats[[col]]
    )
  }
  new_data
}

# Extraction -------------------------------------------------------------------

#' Mean color of images
#'
#' `step_image_summary()` creates a recipe step that computes the mean of the
#' red, green and blue channels of each image.
#'
#' The new columns are named `<column>_mean_r`, `<column>_mean_g` and
#' `<column>_mean_b`, or just `<column>_mean_gray` when the contract learned
#' from the training set is grayscale, see [image_contract()]. A missing or
#' unreadable image gives `NA` for that row.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Defaults to `"predictor"`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param columns A character string of the selected variable names. This
#'   field is a placeholder and will be populated once [recipes::prep()] is
#'   used.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
#' @param coercion What to do when images are coerced to the contract:
#'   `"silent"` (the default) or `"warn"` for one warning per column. See
#'   [image_contract()].
#' @param contracts A list of image contracts, one per column. This is a
#'   placeholder and will be populated once [recipes::prep()] is used. See
#'   [image_contract()].
#' @param keep_original_cols A logical to keep the original variables in the
#'   output. Defaults to `TRUE`.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations.
#' @family image steps
#' @export
step_image_summary <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = TRUE,
  skip = FALSE,
  id = rand_id("image_summary")
) {
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_summary_new(
      terms = enquos(...),
      role = role,
      trained = trained,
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
prep.step_image_summary <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_background(x$background, arg = "background")
  step_image_summary_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    background = x$background,
    coercion = x$coercion,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

summary_one <- function(px, norm = NULL) {
  px <- pixels_for_use(px, norm)
  colMeans(matrix(px, ncol = dim(px)[3]))
}

#' @export
bake.step_image_summary <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    channels <- object$contracts[[col]]$channels
    if (is.na(channels)) {
      channels <- 3L
    }
    means <- map_contract(
      new_data[[col]],
      summary_one,
      contract = object$contracts[[col]],
      column = col,
      background = object$background,
      coercion = object$coercion,
      norm = image_norm(new_data[[col]])
    )
    means <- purrr::map(means, \(m) {
      if (is.null(m)) rep(NA_real_, channels) else m
    })
    res <- tibble::as_tibble(do.call(rbind, means), .name_repair = "minimal")
    names(res) <- paste0(
      col,
      "_mean_",
      if (channels == 1L) "gray" else c("r", "g", "b")
    )
    new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  }
  recipes::remove_original_cols(new_data, object, col_names)
}

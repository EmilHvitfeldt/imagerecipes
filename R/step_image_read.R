#' Read images from file paths
#'
#' `step_image_read()` creates a recipe step that turns a column of file paths
#' into an `image` column. The files are not decoded: each element is a
#' reference to the file, and pixels are only read by later steps.
#'
#' The decode options `mode`, `orient` and `size` are stored on each reference,
#' so whichever step decodes the file first applies them. See [image] for how
#' files are decoded.
#'
#' With `mode = "rgb"` or `mode = "gray"`, every image has the same number of
#' channels, so the contract learned by later steps (see [image_contract()])
#' follows `mode` and there is no vote between differing images. With
#' `mode = "asis"`, grayscale files stay grayscale and all others are color.
#'
#' A path that is `NA`, missing or can't be opened gives a missing image for
#' that row, and later steps pass it through. `on_error = "error"` is the
#' exception: it errors instead, and lists the rows and paths.
#'
#' This step only checks that the file exists and is readable, so the files are
#' not decoded. Two cases are therefore not covered by `on_error = "error"`,
#' and give a missing image when a later step decodes them:
#'
#' * URLs (`http://`, `https://` and `ftp://`) are not checked, so an
#'   unreachable URL is only found at that point.
#' * A file that exists but is corrupt or not an image is only found at that
#'   point.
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
#' @param mode How to treat the channels of the files: `"asis"` (the default)
#'   keeps grayscale files as one channel and makes all others three channels,
#'   `"rgb"` makes every image three channels and `"gray"` makes every image one
#'   channel, see [image_contract()] for the weights.
#' @param orient A logical. Should the EXIF orientation flag of a file be
#'   applied when it is decoded? Defaults to `TRUE`.
#' @param size `NULL` (the default), or the width and height in pixels to resize
#'   to as soon as a file is decoded. A single number is used for both. The
#'   aspect ratio is not preserved.
#' @param on_error What to do with a path that is `NA`, missing or can't be
#'   read: `"na"` (the default) gives a missing image, and `"error"` errors.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the selectors or variables selected),
#'   `mode`, `orient`, `size` (as `"<width>x<height>"`, or `NA`) and `id`.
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
#'   step_image_read(path, mode = "gray", size = 4)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_read <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  mode = c("asis", "rgb", "gray"),
  orient = TRUE,
  size = NULL,
  on_error = c("na", "error"),
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_read")
) {
  mode <- rlang::arg_match(mode)
  on_error <- rlang::arg_match(on_error)
  add_step(
    recipe,
    step_image_read_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      mode = mode,
      orient = orient,
      size = size,
      on_error = on_error,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_read_new <- function(
  terms,
  role,
  trained,
  mode,
  orient,
  size,
  on_error,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_read",
    terms = terms,
    role = role,
    trained = trained,
    mode = mode,
    orient = orient,
    size = size,
    on_error = on_error,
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
  rlang::arg_match0(x$mode, c("asis", "rgb", "gray"), arg_nm = "mode")
  rlang::arg_match0(x$on_error, c("na", "error"), arg_nm = "on_error")
  check_bool(x$orient, arg = "orient")
  check_image_size(x$size, arg = "size")
  step_image_read_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    mode = x$mode,
    orient = x$orient,
    size = x$size,
    on_error = x$on_error,
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_read <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  size <- image_size_vec(object$size)
  for (col in col_names) {
    refs <- new_refs(
      new_data[[col]],
      mode = object$mode,
      orient = object$orient,
      size = size
    )
    new_data[[col]] <- check_references(
      refs,
      new_data[[col]],
      column = col,
      on_error = object$on_error
    )
  }
  new_data
}

# Checks that every reference points at a file that exists and is readable,
# without opening it. An `NA` path, or one that can't be opened, becomes a
# missing image, or an error with `on_error = "error"`.
check_references <- function(
  refs,
  paths,
  column,
  on_error,
  call = rlang::caller_env()
) {
  elements <- vctrs::vec_data(refs)
  paths <- as.character(paths)
  bad <- vapply(
    seq_along(elements),
    \(i) {
      is.null(elements[[i]]) || !can_open(ref_path(elements[[i]]))
    },
    logical(1)
  )
  if (!any(bad)) {
    return(refs)
  }
  if (identical(on_error, "error")) {
    abort_read(paths, which(bad), column, call = call)
  }
  elements[bad] <- list(NULL)
  new_image(elements)
}

can_open <- function(path) {
  if (grepl("^(https?|ftp)://", path)) {
    return(TRUE)
  }
  file.exists(path) && !dir.exists(path) && file.access(path, 4L) == 0L
}

abort_read <- function(paths, rows, column, call = rlang::caller_env()) {
  shown <- utils::head(rows, 10L)
  msg <- c(
    "Can't read {length(rows)} image{?s} in {.field {column}}.",
    x = "Rows: {shown}.",
    x = "Paths: {.val {paths[shown]}}."
  )
  if (length(rows) > length(shown)) {
    msg <- c(msg, i = "Showing the first {length(shown)} of {length(rows)}.")
  }
  cli::cli_abort(msg, class = "imagerecipes_read_error", call = call)
}

# The size as c(width, height), or NULL. A single number is used for both.
image_size_vec <- function(size) {
  if (is.null(size)) {
    return(NULL)
  }
  as.integer(rep_len(size, 2L))
}

check_image_size <- function(
  size,
  arg = rlang::caller_arg(size),
  call = rlang::caller_env()
) {
  if (is.null(size)) {
    return(invisible(size))
  }
  valid <- is.numeric(size) &&
    length(size) %in% 1:2 &&
    !anyNA(size) &&
    all(is.finite(size)) &&
    all(size >= 1) &&
    all(size <= .Machine$integer.max) &&
    all(size == round(size))
  if (!valid) {
    cli::cli_abort(
      paste0(
        "{.arg {arg}} must be {.code NULL} or one or two whole numbers of ",
        "at least 1, not {.obj_type_friendly {size}}."
      ),
      call = call
    )
  }
  invisible(size)
}

format_image_size <- function(size) {
  if (is.null(size)) {
    return(NA_character_)
  }
  if (!is.numeric(size) || length(size) < 1L || anyNA(size)) {
    return(format(size)[[1]])
  }
  size <- rep_len(size, 2L)
  paste0(format(size[[1]], trim = TRUE), "x", format(size[[2]], trim = TRUE))
}

# The options that differ from the defaults, as " (mode = gray, size = 4x4)".
# Empty when all are at their defaults.
format_read_options <- function(x) {
  opts <- character()
  if (!identical(x$mode, "asis")) {
    opts <- c(opts, paste0("mode = ", x$mode))
  }
  if (!isTRUE(x$orient)) {
    opts <- c(opts, "orient = FALSE")
  }
  if (!is.null(x$size)) {
    opts <- c(opts, paste0("size = ", format_image_size(x$size)))
  }
  if (!identical(x$on_error, "na")) {
    opts <- c(opts, paste0("on_error = ", x$on_error))
  }
  if (length(opts) == 0L) {
    return("")
  }
  paste0(" (", paste(opts, collapse = ", "), ")")
}

#' @export
print.step_image_read <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- paste0("Reading images", format_read_options(x), " from ")
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_read
#' @param x A `step_image_read` object.
#' @export
tidy.step_image_read <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  tibble::tibble(
    terms = terms,
    mode = x$mode,
    orient = x$orient,
    size = format_image_size(x$size),
    id = x$id
  )
}

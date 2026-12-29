#' Perceptual hashes of images
#'
#' `step_image_hash()` creates a recipe step that computes the perceptual hash
#' of an image: a short fingerprint that is similar for images that look alike,
#' even after resizing, small edits or recompression.
#'
#' This is not feature hashing. Steps that hash categories or words into a fixed
#' number of columns spread values over columns at random to save space. A
#' perceptual hash is computed from the content of one image, and similar images
#' have similar bits.
#'
#' \if{html}{\figure{step-image-hash.png}{options: alt='A strip of one photo, the original first and then the 8 by 8 bits of its difference, average, perceptual and wavelet hashes drawn as black and white grids.'}}
#'
#' @section The algorithms:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]) and scaled by averaging the pixels it covers. Every hash
#' has `size^2` bits, ordered by row, and a bit is 1 only when a value is larger
#' than its threshold by more than a small tolerance. A constant image therefore
#' has all bits 0, except for the first bit of the perceptual hash, which is 1
#' unless the image is all black.
#'
#' * `"difference"` scales the image to `size` rows and `size + 1` columns. A bit
#'   is 1 where a pixel is brighter than its left neighbor. It follows the
#'   gradient across the image and does not change when the brightness or
#'   contrast is scaled by a positive factor or shifted, as long as the values
#'   stay in range. Inverting the image flips the direction of every gradient.
#' * `"average"` scales the image to `size` by `size` pixels. A bit is 1 where a
#'   pixel is brighter than the mean of all pixels.
#' * `"perceptual"` scales the image to `4 * size` by `4 * size` pixels and takes
#'   its discrete cosine transform (type II, without normalization). The lowest
#'   `size` by `size` frequencies are kept, and a bit is 1 where a coefficient is
#'   larger than the median of them. The first coefficient is the mean brightness
#'   and is large, so it is left out of the median, but it still gets a bit.
#' * `"wavelet"` scales the image to `8 * size` by `8 * size` pixels and keeps
#'   the low-pass band of three levels of the Haar transform, `size` by `size`
#'   values. A bit is 1 where a value is larger than the median of them. Since
#'   the low-pass band of the Haar transform is a local mean, this is close to
#'   the average hash with the median as threshold.
#'
#' Hashes from different `method`s are not comparable, and neither are the
#' hashes of other software, since the result depends on how the image is
#' scaled. Compare two hashes by the number of bits that differ (the Hamming
#' distance): the lower, the more alike the images.
#'
#' @section The new columns:
#' With `output = "bits"` there are `size^2` integer columns of 0 and 1, named
#' `<column>_<hash>_<NN>`, for example `path_dhash_01` to `path_dhash_64`. The
#' hash is `ahash` for `"average"`, `dhash` for `"difference"`, `phash` for
#' `"perceptual"` and `whash` for `"wavelet"`, and the number is zero-padded to
#' the width of the number of bits.
#'
#' With `output = "string"` there is one character column, named
#' `<column>_<hash>` such as `path_dhash`, with the bits as a string of 0s and 1s
#' of `size^2` characters. It is useful to find duplicates or to join on, and
#' keeps the role given by `role` even though it is not a number, so change the
#' role if it should not be a model input.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored. The images do not need
#' to have the same size, since each is scaled before hashing. A missing or
#' unreadable image gives `NA` for every new column in that row. Images are
#' coerced to the contract learned from the training set, see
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
#' @param method The hash: `"difference"` (the default), `"average"`,
#'   `"perceptual"` or `"wavelet"`.
#' @param size The side of the hash in bits, a whole number from 2 to 32, so the
#'   hash has `size^2` bits. Defaults to 8, 64 bits. It can be tuned with
#'   [tune::tune()], see [image_hash_size()].
#' @param output What to return: `"bits"` (the default) for one 0 or 1 column for
#'   each bit, or `"string"` for one column with all bits as a string.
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
#'   feature, such as `"dhash_01"`, or `"dhash"` for `output = "string"`) and
#'   `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' tiles <- image_example_data("tiles")
#'
#' # A missing path gives missing hashes
#' tiles$path[2] <- NA
#'
#' rec <- recipe(label ~ path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_hash(path, method = "average", size = 4)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#'
#' # The hash as one string, for example to find duplicates
#' recipe(label ~ path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_hash(path, output = "string") |>
#'   prep() |>
#'   bake(new_data = NULL)
#' @export
step_image_hash <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  method = c("difference", "average", "perceptual", "wavelet"),
  size = 8,
  output = c("bits", "string"),
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_hash")
) {
  method <- rlang::arg_match(method)
  output <- rlang::arg_match(output)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_hash_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      method = method,
      size = size,
      output = output,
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

step_image_hash_new <- function(
  terms,
  role,
  trained,
  method,
  size,
  output,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_hash",
    terms = terms,
    role = role,
    trained = trained,
    method = method,
    size = size,
    output = output,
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
prep.step_image_hash <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  rlang::arg_match0(x$method, hash_methods, arg_nm = "method")
  check_number_whole(x$size, min = 2, max = 32, arg = "size")
  rlang::arg_match0(x$output, hash_outputs, arg_nm = "output")
  check_background(x$background, arg = "background")
  step_image_hash_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    method = x$method,
    size = as.integer(x$size),
    output = x$output,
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
bake.step_image_hash <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) hash_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named `<column>_<hash>_<NN>` or
# `<column>_<hash>`.
hash_for_column <- function(new_data, col, object) {
  out_names <- hash_names(col, object$method, object$size, object$output)
  values <- map_contract(
    new_data[[col]],
    hash_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    method = object$method,
    size = object$size,
    output = object$output
  )
  if (identical(object$output, "string")) {
    res <- vapply(
      values,
      \(v) if (is.null(v)) NA_character_ else v,
      character(1)
    )
    return(rlang::set_names(list(res), out_names))
  }
  n <- object$size^2
  values <- purrr::map(values, \(v) if (is.null(v)) rep(NA_integer_, n) else v)
  res <- matrix(
    as.integer(unlist(values)),
    nrow = length(values),
    ncol = n,
    byrow = TRUE
  )
  rlang::set_names(lapply(seq_len(n), \(i) res[, i]), out_names)
}

#' @export
print.step_image_hash <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Perceptual hashes of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_hash
#' @param x A `step_image_hash` object.
#' @export
tidy.step_image_hash <- function(x, ...) {
  # Untrained steps may hold `tune()`, which has no size to list.
  features <- if (is_whole_number(x$size) && x$size >= 2) {
    hash_labels(x$method, x$size, x$output)
  } else {
    character()
  }
  selected <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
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
tunable.step_image_hash <- function(x, ...) {
  tibble::tibble(
    name = "size",
    call_info = list(list(pkg = "imagerecipes", fun = "image_hash_size")),
    source = "recipe",
    component = "step_image_hash",
    component_id = x$id
  )
}

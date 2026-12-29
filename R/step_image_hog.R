#' Histogram of oriented gradients of images
#'
#' `step_image_hog()` creates a recipe step that computes the histogram of
#' oriented gradients (HOG) of an image, a descriptor of the local shape and edge
#' structure.
#'
#' This is an extraction step: the new columns are predictors, and pixels are
#' decoded for the duration of the step and not stored.
#'
#' \if{html}{\figure{step-image-hog.png}{options: alt='A strip of one photo, the original first and then three versions drawn with the dominant gradient direction of each cell, for cell sizes 32, 16 and 8.'}}
#'
#' @section The algorithm:
#' The image is converted to gray (color uses the Rec. 709 luma weights, see
#' [image_contract()]) and its gradients are taken with centered differences,
#' `[-1, 0, 1]`, in x and y. The first and last row and column have no neighbor
#' on both sides and get a gradient of 0. The orientation of each gradient is
#' folded into 0 to 180 degrees, or 0 to 360 degrees with `signed = TRUE`.
#'
#' The image is divided into square cells of `cell_size` pixels. Each cell has a
#' histogram of `orientations` bins, where each pixel votes with its gradient
#' magnitude, split between the two nearest bin centers in proportion to how
#' close it is. There is no interpolation between neighboring cells.
#'
#' Blocks of `block_size` by `block_size` cells slide over the cells with a
#' stride of one cell. The histograms of a block are joined and normalized with
#' `norm`, so the features do not change with the contrast of the image. A block
#' without any gradient stays 0, so a constant image gives all zeros.
#'
#' @section Number of columns:
#' All images in a column must have the same size, and the width and height must
#' be divisible by `cell_size`. Use [step_image_resize()] first to make them so.
#' For an image of `width` by `height` pixels there are `width / cell_size` by
#' `height / cell_size` cells and `(cells_x - block_size + 1) * (cells_y -
#' block_size + 1)` blocks, and the number of columns is
#'
#' `blocks * block_size^2 * orientations`
#'
#' With the defaults, an image of 64 by 128 pixels has 8 by 16 cells, 7 by 15 =
#' 105 blocks and `105 * 2^2 * 9 = 3780` columns, the layout of the original
#' paper. Smaller `cell_size` or larger images give many columns, so the
#' features are best used with a model that handles many predictors.
#'
#' The new columns are named `<column>_hog_<NNN>`, for example `path_hog_0001`
#' and `path_hog_3780`, zero-padded to the width of the number of columns. They
#' are ordered by block row, then block column, and within a block by cell row,
#' cell column and orientation bin.
#'
#' A missing or unreadable image gives `NA` for every new column in that row. A
#' column where no image is readable when the recipe is trained has no size to
#' learn, so the step adds no columns for it.
#' Images are coerced to the contract learned from the training set, see
#' [image_contract()]. The step errors when the training images are not all of
#' one size, when the number of columns would be more than 10 million, and when
#' a new image has a different size than the training images.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Defaults to `"predictor"`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param cell_size The side of a cell in pixels, a whole number of at least 2.
#'   Defaults to 8. It can be tuned with [tune::tune()], see [image_cell_size()].
#' @param block_size The side of a block in cells, a whole number of at least 1.
#'   Defaults to 2. It can be tuned with [tune::tune()], see
#'   [image_block_size()].
#' @param orientations The number of orientation bins of each cell, a whole
#'   number from 2 to 180. Defaults to 9. It can be tuned with [tune::tune()],
#'   see [image_orientations()].
#' @param norm The normalization of each block: `"L2-Hys"` (the default) is the
#'   L2 norm, clipped at 0.2 and normalized again, `"L2"` is the L2 norm and
#'   `"L1"` divides by the sum of the absolute values.
#' @param signed A logical. Use the direction of the gradient (0 to 360 degrees)
#'   instead of only its axis (0 to 180 degrees)? Defaults to `FALSE`.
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
#'   feature, such as `"hog_0001"`) and `id`. It has no rows until the recipe is
#'   trained, since the number of features depends on the size of the images.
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
#'   step_image_resize(path, width = 32, height = 32) |>
#'   step_image_hog(path, cell_size = 8)
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_hog <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  cell_size = 8,
  block_size = 2,
  orientations = 9,
  norm = c("L2-Hys", "L2", "L1"),
  signed = FALSE,
  background = "white",
  coercion = c("silent", "warn"),
  contracts = NULL,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_hog")
) {
  norm <- rlang::arg_match(norm)
  coercion <- rlang::arg_match(coercion)
  add_step(
    recipe,
    step_image_hog_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      cell_size = cell_size,
      block_size = block_size,
      orientations = orientations,
      norm = norm,
      signed = signed,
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

step_image_hog_new <- function(
  terms,
  role,
  trained,
  cell_size,
  block_size,
  orientations,
  norm,
  signed,
  background,
  coercion,
  contracts,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_hog",
    terms = terms,
    role = role,
    trained = trained,
    cell_size = cell_size,
    block_size = block_size,
    orientations = orientations,
    norm = norm,
    signed = signed,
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
prep.step_image_hog <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_number_whole(x$cell_size, min = 2, arg = "cell_size")
  check_number_whole(x$block_size, min = 1, arg = "block_size")
  check_number_whole(x$orientations, min = 2, max = 180, arg = "orientations")
  rlang::arg_match0(x$norm, hog_norms, arg_nm = "norm")
  check_bool(x$signed, arg = "signed")
  check_background(x$background, arg = "background")
  cell_size <- as.integer(x$cell_size)
  block_size <- as.integer(x$block_size)
  contracts <- list()
  for (col in col_names) {
    check_image_arg(training[[col]], arg = col)
    heads <- image_headers(training[[col]], x$background)
    check_hog_size(
      heads,
      col,
      cell_size,
      block_size,
      as.integer(x$orientations)
    )
    contracts[[col]] <- contract_from_heads(heads, size = TRUE, arg = col)
  }
  step_image_hog_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    cell_size = cell_size,
    block_size = block_size,
    orientations = as.integer(x$orientations),
    norm = x$norm,
    signed = x$signed,
    background = x$background,
    coercion = x$coercion,
    contracts = contracts,
    columns = col_names,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

# Errors unless the image headers `heads` all have one size that fits the cells
# and blocks. Missing and unreadable images have no header and are skipped, and
# a column without any readable image is not an error: it has no features.
check_hog_size <- function(
  heads,
  column,
  cell_size,
  block_size,
  orientations,
  call = rlang::caller_env()
) {
  sizes <- unique(purrr::map_chr(heads, \(h) paste0(h$size[2], "x", h$size[1])))
  if (length(sizes) == 0L) {
    return(invisible(heads))
  }
  if (length(sizes) > 1L) {
    cli::cli_abort(
      c(
        "The images in {.field {column}} must all have the same size.",
        x = "Found {length(sizes)} sizes: {.val {sizes}}.",
        i = "Use {.fn step_image_resize} before {.fn step_image_hog} to give them one size."
      ),
      class = "imagerecipes_hog_size",
      call = call
    )
  }
  size <- heads[[1]]$size
  if (size[2] %% cell_size != 0L || size[1] %% cell_size != 0L) {
    cli::cli_abort(
      c(
        "The size of the images in {.field {column}} must be divisible by {.arg cell_size}.",
        x = "The images are {sizes}, and {.arg cell_size} is {cell_size}.",
        i = "Use {.fn step_image_resize} before {.fn step_image_hog} to resize to a multiple of {cell_size}."
      ),
      class = "imagerecipes_hog_size",
      call = call
    )
  }
  layout <- hog_layout(size[2], size[1], cell_size, block_size)
  if (any(layout$blocks < 1L)) {
    cli::cli_abort(
      c(
        "{.arg block_size} must not be larger than the number of cells.",
        x = "The images in {.field {column}} have {layout$cells[['x']]} by {layout$cells[['y']]} cells, and {.arg block_size} is {block_size}.",
        i = "Use a smaller {.arg block_size} or {.arg cell_size}, or larger images."
      ),
      class = "imagerecipes_hog_size",
      call = call
    )
  }
  n <- hog_ncols(size[2], size[1], cell_size, block_size, orientations)
  if (n > hog_max_ncols) {
    cli::cli_abort(
      c(
        "The images in {.field {column}} would give too many features.",
        x = "{format(n, big.mark = ',', scientific = FALSE)} features per image is more than the limit of {format(hog_max_ncols, big.mark = ',', scientific = FALSE)}.",
        i = "Use a larger {.arg cell_size} or {.arg block_size}, fewer {.arg orientations}, or smaller images."
      ),
      class = "imagerecipes_hog_size",
      call = call
    )
  }
  invisible(heads)
}

#' @export
bake.step_image_hog <- function(object, new_data, ...) {
  if (length(object$columns) == 0) {
    return(new_data)
  }
  check_new_data(object$columns, object, new_data)

  bake_new_columns(
    new_data,
    object,
    \(col) hog_for_column(new_data, col, object)
  )
}

# The new columns of one image column, named `<column>_hog_<NNN>`.
hog_for_column <- function(new_data, col, object) {
  n <- hog_ncols_contract(object$contracts[[col]], object)
  if (n == 0) {
    return(list())
  }
  values <- map_contract(
    new_data[[col]],
    hog_one,
    contract = object$contracts[[col]],
    column = col,
    background = object$background,
    coercion = object$coercion,
    cell_size = object$cell_size,
    block_size = object$block_size,
    orientations = object$orientations,
    norm = object$norm,
    signed = object$signed
  )
  values <- purrr::map(values, \(v) if (is.null(v)) rep(NA_real_, n) else v)
  res <- matrix(
    as.numeric(unlist(values)),
    nrow = length(values),
    ncol = n,
    byrow = TRUE
  )
  res <- as.data.frame(res)
  names(res) <- hog_names(col, n)
  as.list(res)
}

#' @export
print.step_image_hog <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "HOG features of images "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_hog
#' @param x A `step_image_hog` object.
#' @export
tidy.step_image_hog <- function(x, ...) {
  if (!is_trained(x)) {
    return(tibble::tibble(
      terms = character(),
      value = character(),
      id = character()
    ))
  }
  rows <- purrr::map(x$columns, \(col) {
    n <- hog_ncols_contract(x$contracts[[col]], x)
    tibble::tibble(terms = rep(col, n), value = hog_labels(n))
  })
  res <- vctrs::vec_rbind(
    !!!rows,
    .ptype = tibble::tibble(terms = character(), value = character())
  )
  res$id <- rep(x$id, nrow(res))
  res
}

#' @rdname tunable_imagerecipes
#' @include tunable.R
#' @export
tunable.step_image_hog <- function(x, ...) {
  tibble::tibble(
    name = c("cell_size", "block_size", "orientations"),
    call_info = list(
      list(pkg = "imagerecipes", fun = "image_cell_size"),
      list(pkg = "imagerecipes", fun = "image_block_size"),
      list(pkg = "imagerecipes", fun = "image_orientations")
    ),
    source = "recipe",
    component = "step_image_hog",
    component_id = x$id
  )
}

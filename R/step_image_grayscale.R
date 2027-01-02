#' Convert images to grayscale
#'
#' `step_image_grayscale()` creates a recipe step that converts color images to
#' one gray channel, as a weighted sum of the red, green and blue channels.
#'
#' It is a transform step: it modifies the image columns in place. The first
#' transform step in a recipe decodes references (file paths) one image at a
#' time and stores the pixels at their native depth.
#'
#' \if{html}{\figure{step-image-grayscale.png}{options: alt='One photo of a bird,
#' the original and converted to grayscale with the rec709, rec601 and mean
#' weights.'}}
#'
#' @section Weights:
#' `weights` is the name of a preset, or three numbers for the red, green and
#' blue channels.
#'
#' | Value | Weights (R, G, B) |
#' |-------|-------------------|
#' | `"rec709"` | 0.2126, 0.7152, 0.0722 (the default) |
#' | `"rec601"` | 0.299, 0.587, 0.114 |
#' | `"rec2020"` | 0.2627, 0.678, 0.0593 |
#' | `"mean"` | One third each, the plain average of the channels. |
#'
#' Numbers must be finite and not negative, and are divided by their sum, so
#' `c(1, 1, 1)` is the same as `"mean"`. The weights are applied to the pixel
#' values as they are stored, without converting from sRGB to linear light
#' first, like the Rec. 709 weights of the image contract, see
#' [image_contract()].
#'
#' The weights apply to every color image. The step does not use the contract
#' to convert the channels, so `weights` is used also when most of the training
#' images are grayscale.
#'
#' @section Channels:
#' The result has one channel, and the depth of the input: 8-bit pixels stay
#' 8-bit, 16-bit pixels stay 16-bit, and floating point pixels stay floating
#' point. Images that are already grayscale are not changed. An alpha channel is
#' composited onto `background` first. Because the images of the column have one
#' channel afterwards, later steps learn a grayscale image contract.
#'
#' @section Missing images:
#' A missing or unreadable image gives a missing image for that row.
#'
#' @section Where to put the step:
#' A column that has been normalized by [step_image_normalize()] with
#' constants for three channels can't be converted, and the step errors. Put
#' [step_image_normalize()] last.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Steps that modify columns in place use `NA`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param weights The luma weights: `"rec709"` (the default), `"rec601"`,
#'   `"rec2020"` or `"mean"`, or three non-negative numbers for the red, green
#'   and blue channels, which are scaled to sum to 1. See the Weights section.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Defaults to `"white"`. See [image_contract()].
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
#'   a tibble with columns `terms` (the image columns), `weights` (the name of
#'   the preset, or the scaled weights as text) and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' nature <- image_example_data("nature")
#'
#' rec <- recipe(label ~ path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 32, height = 32) |>
#'   step_image_grayscale(path, weights = "rec601")
#'
#' gray <- prep(rec) |>
#'   bake(new_data = NULL)
#' gray
#' image_plot(gray$path, labels = gray$label, ncol = 6, max = 24)
#' @export
step_image_grayscale <- function(
  recipe,
  ...,
  role = NA,
  trained = FALSE,
  weights = "rec709",
  background = "white",
  contracts = NULL,
  columns = NULL,
  skip = FALSE,
  id = rand_id("image_grayscale")
) {
  add_step(
    recipe,
    step_image_grayscale_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      weights = weights,
      background = background,
      contracts = contracts,
      columns = columns,
      skip = skip,
      id = id
    )
  )
}

step_image_grayscale_new <- function(
  terms,
  role,
  trained,
  weights,
  background,
  contracts,
  columns,
  skip,
  id
) {
  step(
    subclass = "image_grayscale",
    terms = terms,
    role = role,
    trained = trained,
    weights = weights,
    background = background,
    contracts = contracts,
    columns = columns,
    skip = skip,
    id = id
  )
}

#' @export
prep.step_image_grayscale <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_luma_weights(x$weights, arg = "weights")
  check_background(x$background, arg = "background")
  step_image_grayscale_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    weights = x$weights,
    background = x$background,
    contracts = image_contracts(training, col_names, x$background),
    columns = col_names,
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_grayscale <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  weights <- luma_weights(object$weights)
  for (col in col_names) {
    norm <- image_norm(new_data[[col]])
    check_norm_channels(norm, col)
    contract <- object$contracts[[col]]
    contract$channels <- NA_integer_
    contract$depth <- NA_character_
    gray <- map_contract(
      new_data[[col]],
      gray_one,
      contract = contract,
      column = col,
      background = object$background,
      weights = weights
    )
    new_data[[col]] <- new_image(gray, norm = norm)
  }
  new_data
}

check_norm_channels <- function(
  norm,
  column,
  channels = 1L,
  action = "convert {.field {column}} to grayscale",
  step = "step_image_grayscale",
  call = rlang::caller_env()
) {
  if (
    is.null(norm) ||
      isTRUE(norm$per_image) ||
      length(norm$mean) == channels
  ) {
    return(invisible(NULL))
  }
  what <- cli::format_inline(action)
  cli::cli_abort(
    c(
      "Can't {what}.",
      x = "It is normalized with constants for {length(norm$mean)} channels.",
      i = "Put {.fn step_image_normalize} after {.fn {step}}."
    ),
    class = "imagerecipes_norm_channels",
    call = call
  )
}

#' @export
print.step_image_grayscale <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Converting images to grayscale "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_grayscale
#' @param x A `step_image_grayscale` object.
#' @export
tidy.step_image_grayscale <- function(x, ...) {
  terms <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  n <- length(terms)
  tibble::tibble(
    terms = terms,
    weights = rep(format_luma_weights(x$weights), n),
    id = rep(x$id, n)
  )
}

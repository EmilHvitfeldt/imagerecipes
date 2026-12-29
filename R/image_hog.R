#' Histogram of oriented gradients parameters
#'
#' The cell size, block size and number of orientations used by
#' [step_image_hog()], for use with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_hog()]
#' @name image_hog_params
#' @examples
#' image_cell_size()
#' image_block_size()
#' image_orientations()
NULL

#' @rdname image_hog_params
#' @export
image_cell_size <- function(range = c(4L, 16L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_cell_size = "HOG cell size"),
    finalize = NULL
  )
}

#' @rdname image_hog_params
#' @export
image_block_size <- function(range = c(1L, 4L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_block_size = "HOG block size"),
    finalize = NULL
  )
}

#' @rdname image_hog_params
#' @export
image_orientations <- function(range = c(6L, 18L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_orientations = "HOG orientations"),
    finalize = NULL
  )
}

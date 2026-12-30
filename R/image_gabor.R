#' Gabor filter bank parameters
#'
#' The number of scales, the number of orientations and the highest center
#' frequency of the filters used by [step_image_gabor()], for use with
#' [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_gabor()]
#' @name image_gabor_params
#' @examples
#' image_gabor_scales()
#' image_gabor_orientations()
#' image_gabor_max_frequency()
NULL

#' @rdname image_gabor_params
#' @export
image_gabor_scales <- function(range = c(2L, 6L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_gabor_scales = "Gabor scales"),
    finalize = NULL
  )
}

#' @rdname image_gabor_params
#' @export
image_gabor_orientations <- function(range = c(2L, 8L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_gabor_orientations = "Gabor orientations"),
    finalize = NULL
  )
}

#' @rdname image_gabor_params
#' @export
image_gabor_max_frequency <- function(range = c(0.2, 0.5), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "double",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_gabor_max_frequency = "Gabor highest frequency"),
    finalize = NULL
  )
}

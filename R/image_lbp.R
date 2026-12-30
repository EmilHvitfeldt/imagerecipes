#' Local binary pattern parameters
#'
#' The number of neighbors and the radius of the circle of neighbors used by
#' [step_image_lbp()], for use with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_lbp()]
#' @name image_lbp_params
#' @examples
#' image_lbp_points()
#' image_lbp_radius()
NULL

#' @rdname image_lbp_params
#' @export
image_lbp_points <- function(range = c(4L, 12L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_lbp_points = "LBP neighbors"),
    finalize = NULL
  )
}

#' @rdname image_lbp_params
#' @export
image_lbp_radius <- function(range = c(1, 4), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "double",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_lbp_radius = "LBP radius"),
    finalize = NULL
  )
}

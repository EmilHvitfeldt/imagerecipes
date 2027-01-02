#' Threshold level
#'
#' The `level` of [step_image_threshold()] with `method = "fixed"`, on the scale
#' 0 to 1, for use with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_threshold()]
#' @export
#' @examples
#' image_threshold_level()
image_threshold_level <- function(range = c(0.1, 0.9), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "double",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_threshold_level = "Threshold level"),
    finalize = NULL
  )
}

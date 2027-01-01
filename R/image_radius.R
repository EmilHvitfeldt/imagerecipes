#' Filter radius
#'
#' The `radius` of [step_image_denoise()] and [step_image_sharpen()], the
#' half-width of the filter window in pixels, for use with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_denoise()], [step_image_sharpen()]
#' @export
#' @examples
#' image_radius()
image_radius <- function(range = c(1L, 5L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_radius = "Filter radius"),
    finalize = NULL
  )
}

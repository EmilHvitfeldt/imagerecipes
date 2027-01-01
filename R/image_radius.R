#' Filter radius
#'
<<<<<<< HEAD
#' The `radius` of [step_image_denoise()] and [step_image_sharpen()], in pixels,
#' for use with [tune::tune()]. It is the half-width of the filter window of the
#' first, and the standard deviation of the blur of the second.
=======
#' The `radius` of [step_image_denoise()], the half-width of the filter window in
#' pixels, for use with [tune::tune()].
>>>>>>> denoise-step
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_denoise()]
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

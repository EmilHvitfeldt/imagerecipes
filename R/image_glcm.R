#' Gray-level co-occurrence matrix parameters
#'
#' The number of gray levels and the distance of the pairs of pixels used by
#' [step_image_glcm()], for use with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_glcm()]
#' @name image_glcm_params
#' @examples
#' image_glcm_levels()
#' image_glcm_distance()
NULL

#' @rdname image_glcm_params
#' @export
image_glcm_levels <- function(range = c(4L, 64L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_glcm_levels = "GLCM gray levels"),
    finalize = NULL
  )
}

#' @rdname image_glcm_params
#' @export
image_glcm_distance <- function(range = c(1L, 5L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_glcm_distance = "GLCM distance"),
    finalize = NULL
  )
}

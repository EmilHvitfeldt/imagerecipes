#' Image size
#'
#' The side length in pixels used by [step_image_resize()], for use with
#' [tune::tune()]. It is used for both `width` and `height`, which can be tuned
#' together or separately.
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_resize()]
#' @export
#' @examples
#' image_size()
image_size <- function(range = c(16L, 224L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_size = "Image size"),
    finalize = NULL
  )
}

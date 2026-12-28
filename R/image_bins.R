#' Number of histogram bins
#'
#' The number of bins of each channel used by [step_image_histogram()], for use
#' with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_histogram()]
#' @export
#' @examples
#' image_bins()
image_bins <- function(range = c(4L, 64L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_bins = "Histogram bins"),
    finalize = NULL
  )
}

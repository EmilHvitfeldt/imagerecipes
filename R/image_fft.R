#' Fourier spectrum parameters
#'
#' The number of radial bands and the size of the block of coefficients used by
#' [step_image_fft()], for use with [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_fft()]
#' @name image_fft_params
#' @examples
#' image_fft_bins()
#' image_fft_size()
NULL

#' @rdname image_fft_params
#' @export
image_fft_bins <- function(range = c(4L, 32L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_fft_bins = "FFT radial bands"),
    finalize = NULL
  )
}

#' @rdname image_fft_params
#' @export
image_fft_size <- function(range = c(2L, 8L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_fft_size = "FFT coefficient block size"),
    finalize = NULL
  )
}

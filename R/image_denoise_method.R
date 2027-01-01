#' Denoise method
#'
#' The `method` of [step_image_denoise()], for use with [tune::tune()].
#'
#' @param values A character vector of methods, a subset of `"gaussian"`,
#'   `"median"` and `"bilateral"`.
#' @return A dials qualitative parameter object.
#' @seealso [step_image_denoise()]
#' @export
#' @examples
#' image_denoise_method()
image_denoise_method <- function(values = denoise_methods) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_qual_param(
    type = "character",
    values = values,
    label = c(image_denoise_method = "Denoise method"),
    finalize = NULL
  )
}

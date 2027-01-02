#' Threshold method
#'
#' The `method` of [step_image_threshold()], for use with [tune::tune()].
#'
#' @param values A character vector of methods, a subset of `"fixed"`,
#'   `"otsu"`, `"adaptive_mean"` and `"adaptive_gaussian"`.
#' @return A dials qualitative parameter object.
#' @seealso [step_image_threshold()]
#' @export
#' @examples
#' image_threshold_method()
image_threshold_method <- function(values = threshold_methods) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_qual_param(
    type = "character",
    values = values,
    label = c(image_threshold_method = "Threshold method"),
    finalize = NULL
  )
}

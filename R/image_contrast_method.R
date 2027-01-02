#' Contrast method
#'
#' The `method` of [step_image_contrast()], for use with [tune::tune()].
#'
#' @param values A character vector of methods, a subset of `"equalize"`,
#'   `"clahe"` and `"gamma"`.
#' @return A dials qualitative parameter object.
#' @seealso [step_image_contrast()]
#' @export
#' @examples
#' image_contrast_method()
image_contrast_method <- function(values = contrast_methods) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_qual_param(
    type = "character",
    values = values,
    label = c(image_contrast_method = "Contrast method"),
    finalize = NULL
  )
}

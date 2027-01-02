#' Morphology operation
#'
#' The `operation` of [step_image_morphology()], for use with [tune::tune()].
#'
#' @param values A character vector of operations, a subset of `"erode"`,
#'   `"dilate"`, `"open"` and `"close"`.
#' @return A dials qualitative parameter object.
#' @seealso [step_image_morphology()]
#' @export
#' @examples
#' image_morphology_operation()
image_morphology_operation <- function(values = morphology_operations) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_qual_param(
    type = "character",
    values = values,
    label = c(image_morphology_operation = "Morphology operation"),
    finalize = NULL
  )
}

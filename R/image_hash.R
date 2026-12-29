#' Perceptual hash size
#'
#' The side of the hash in bits used by [step_image_hash()], for use with
#' [tune::tune()]. A hash has the size squared bits.
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_hash()]
#' @export
#' @examples
#' image_hash_size()
image_hash_size <- function(range = c(4L, 16L), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "integer",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_hash_size = "Hash size"),
    finalize = NULL
  )
}

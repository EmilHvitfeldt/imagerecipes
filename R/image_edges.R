#' Edge threshold parameter
#'
#' The threshold on the gradient magnitude that makes a pixel an edge, used by
#' [step_image_edges()] and [step_image_edge_map()], for use with
#' [tune::tune()].
#'
#' @inheritParams dials::Laplace
#' @param range A two-element vector holding the _defaults_ for the smallest and
#'   largest possible values, respectively.
#' @return A dials quantitative parameter object.
#' @seealso [step_image_edges()], [step_image_edge_map()]
#' @examples
#' image_edge_threshold()
#' @export
image_edge_threshold <- function(range = c(0.02, 0.5), trans = NULL) {
  rlang::check_installed("dials", reason = "to create tuning parameters.")
  dials::new_quant_param(
    type = "double",
    range = range,
    inclusive = c(TRUE, TRUE),
    trans = trans,
    label = c(image_edge_threshold = "Edge threshold"),
    finalize = NULL
  )
}

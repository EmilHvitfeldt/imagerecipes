#' S3 methods for tracking which additional packages are needed for steps.
#'
#' Recipe-adjacent packages always list themselves as a required package so that
#' the steps can function properly within parallel processing schemes.
#' @param x A recipe step
#' @param ... Not used.
#' @return A character vector
#' @name required_pkgs.imagerecipes
#' @keywords internal
NULL

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_read <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_resize <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_normalize <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_summary <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_quality <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_metadata <- function(x, ...) {
  fields <- tryCatch(
    match_metadata_fields(x$fields),
    error = \(e) c(file_fields, exif_fields)
  )
  c(
    "imagerecipes",
    if (any(fields %in% decoded_fields) || needs_exif(fields, x$gps)) "magick"
  )
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_histogram <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_hog <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_hash <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_lbp <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_glcm <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_fft <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_gabor <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_edges <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_edge_map <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_grayscale <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_contrast <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_denoise <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_sharpen <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_threshold <- function(x, ...) {
  c("imagerecipes", "magick")
}

#' @rdname required_pkgs.imagerecipes
#' @export
required_pkgs.step_image_morphology <- function(x, ...) {
  c("imagerecipes", "magick")
}

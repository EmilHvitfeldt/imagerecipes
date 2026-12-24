#' Image vectors
#'
#' An `image` vector holds one element per row. Each element is either a
#' reference (a file path, nothing decoded) or pixels (an array with dimensions
#' height, width and channels, stored at its native depth). `NA` is a missing
#' image.
#'
#' @param x A list for `new_image()`, a character vector of paths for
#'   `image_ref()`.
#'
#' @return An `imagerecipes_image` vector.
#' @name image
#' @keywords internal
NULL

#' @rdname image
#' @export
new_image <- function(x = list(), norm = NULL) {
  vctrs::new_vctr(
    x,
    norm = norm,
    class = "imagerecipes_image",
    inherit_base_type = TRUE
  )
}

# The per-channel constants recorded by a normalization step, or NULL. They
# belong to the whole vector, and are applied at use time (see
# `pixels_for_use()`), never to the stored pixels.
image_norm <- function(x) {
  attr(x, "norm", exact = TRUE)
}

#' @rdname image
#' @export
image_ref <- function(x) {
  x <- as.character(x)
  # vctrs treats NULL as the missing element of a list vector
  new_image(lapply(x, \(p) if (is.na(p)) NULL else p))
}

#' @rdname image
#' @export
is_image <- function(x) {
  inherits(x, "imagerecipes_image")
}

#' @export
vec_ptype_abbr.imagerecipes_image <- function(x, ...) "img"

#' @export
vec_ptype_full.imagerecipes_image <- function(x, ...) "image"

#' @export
vec_ptype2.imagerecipes_image.imagerecipes_image <- function(x, y, ...) {
  if (!identical(image_norm(x), image_norm(y))) {
    cli::cli_abort(
      "Can't combine image vectors with different normalizations.",
      class = "imagerecipes_norm_mismatch"
    )
  }
  new_image(norm = image_norm(x))
}

#' @export
vec_cast.imagerecipes_image.imagerecipes_image <- function(x, to, ...) {
  if (!identical(image_norm(x), image_norm(to))) {
    cli::cli_abort(
      "Can't combine image vectors with different normalizations.",
      class = "imagerecipes_norm_mismatch"
    )
  }
  x
}

#' @export
vec_cast.imagerecipes_image.character <- function(x, to, ...) {
  image_ref(x)
}

#' @export
format.imagerecipes_image <- function(x, ...) {
  vapply(vctrs::vec_data(x), format_image_element, character(1))
}

format_image_element <- function(el) {
  if (is.null(el)) {
    return(NA_character_)
  }
  if (is.character(el)) {
    return(paste0("ref: ", basename(el)))
  }
  d <- dim(el)
  type <- switch(typeof(el), raw = "u8", integer = "i16", double = "f64", "?")
  paste0("px: ", d[2], "x", d[1], "x", d[3], " ", type)
}

# Decoding -------------------------------------------------------------------

# Returns pixels at native depth with dim c(height, width, channels), or NULL
# when the file cannot be read. Pixels pass through untouched.
image_decode_one <- function(el) {
  if (!is.character(el)) {
    return(el)
  }
  out <- tryCatch(
    {
      img <- magick::image_read(el)[1]
      data <- magick::image_data(img, channels = "rgb")
      px <- aperm(unclass(data), c(3, 2, 1))
      attr(px, "path") <- el
      px
    },
    error = \(e) NULL
  )
  out
}

# Pixels as unit-range doubles for arithmetic.
pixels_as_double <- function(px) {
  if (is.raw(px)) {
    out <- array(as.numeric(as.integer(px)) / 255, dim = dim(px))
  } else {
    out <- px
    storage.mode(out) <- "double"
  }
  attr(out, "path") <- attr(px, "path")
  out
}

# Pixels as a step uses them: unit-range doubles, with the recorded
# normalization (if any) applied. This is the only place normalization is
# applied, so the stored column stays at native depth.
pixels_for_use <- function(px, norm = NULL) {
  px <- pixels_as_double(px)
  if (is.null(norm)) {
    return(px)
  }
  d <- dim(px)
  m <- matrix(px, ncol = d[3])
  m <- sweep(m, 2, norm$mean, "-")
  m <- sweep(m, 2, norm$sd, "/")
  out <- array(m, dim = d)
  attr(out, "path") <- attr(px, "path")
  out
}

# Back to native 8-bit storage.
pixels_as_raw <- function(px) {
  out <- array(as.raw(round(pmin(pmax(px, 0), 1) * 255)), dim = dim(px))
  attr(out, "path") <- attr(px, "path")
  out
}

pixels_to_magick <- function(px) {
  if (is.raw(px)) {
    px <- pixels_as_double(px)
  }
  magick::image_read(px)
}

magick_to_pixels <- function(img, path = NULL) {
  data <- magick::image_data(img, channels = "rgb")
  px <- aperm(unclass(data), c(3, 2, 1))
  attr(px, "path") <- path
  px
}

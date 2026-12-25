#' Image vectors
#'
#' An `image` vector holds one element per row of a data frame. Each element
#' is one of:
#'
#' * A reference: a file path. Nothing is decoded.
#' * Pixels: an array with dimensions `height x width x channels`, stored at its
#'   native depth. 8-bit images are `raw`, 16-bit images are `integer`, and
#'   `double` is only used for float sources, where the values are already on
#'   the unit range.
#' * `NULL`, the missing image. `is.na()` is `TRUE` for it, and it prints as
#'   `NA`.
#'
#' Pixels keep the path they were decoded from as the `"path"` attribute when
#' they came from a file.
#'
#' A vector can also carry a `norm` field with normalization constants: a list
#' with per-channel `mean` and `sd`. The constants are recorded by
#' normalization steps and applied at use time, never to the stored pixels, so
#' the column stays at native depth. Combining image vectors with different
#' `norm` fields is an error of class `imagerecipes_norm_mismatch`.
#'
#' @section Decoding:
#' Files are decoded with magick, one image at a time, and the following
#' rules apply:
#'
#' * Pixels are decoded to three channels. Grayscale is replicated to three
#'   channels and any alpha channel is dropped.
#' * CMYK and other color spaces are converted to sRGB. The conversion is lossy.
#' * Palette (indexed) images are expanded to RGB.
#' * 16-bit images are kept as 16-bit `integer`. Sources that are not 16-bit
#'   are stored as 8-bit `raw`. Float sources are read at the 16-bit quantum
#'   depth of ImageMagick and stored as 16-bit `integer`.
#' * Files with several frames (GIF, multi-page TIFF, animated PNG and WebP)
#'   use the first frame, with a warning of class `imagerecipes_multiframe`.
#' * A file that is missing or can't be read gives a missing image. Steps do
#'   not error on it.
#'
#' @param x For `image_ref()`, a character vector of file paths or a factor of
#'   them. For `as_image()`, a character vector or factor of paths, a 3D array
#'   of pixels, or a list whose elements are `NULL`, a path, or a 3D array. For
#'   `image_array()` and `is_image()`, an image vector or any object.
#' @param ... Not used.
#'
#' @return `image_ref()` and `as_image()` return an `imagerecipes_image`
#'   vector. `image_array()` returns a numeric array with dimensions
#'   `n x height x width x channels`. `is_image()` returns `TRUE` or `FALSE`.
#'
#' @details
#' `image_array()` exports an image vector for model input. It decodes
#' references, converts pixels to unit-range doubles, applies `norm` if it is
#' set, and stacks the result. All images must have the same size and number of
#' channels, so resize first. It errors, with class `imagerecipes_array_size` or
#' `imagerecipes_array_missing`, when they do not or when an image is missing
#' or unreadable. It holds a full-size double copy of every image, so call it
#' on a resized column.
#'
#' @examples
#' x <- image_ref(c("a.png", NA))
#' x
#' is.na(x)
#'
#' px <- array(as.raw(c(0, 128, 255, 10)), dim = c(2, 2, 1))
#' as_image(list(px, "b.png"))
#' @name image
NULL

# Constructor ------------------------------------------------------------------

new_image <- function(x = list(), norm = NULL) {
  check_norm(norm, arg = "norm", call = rlang::caller_env())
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

check_norm <- function(norm, arg, call = rlang::caller_env()) {
  if (is.null(norm)) {
    return(invisible(NULL))
  }
  ok <- is.list(norm) &&
    identical(sort(names(norm)), c("mean", "sd")) &&
    is.numeric(norm$mean) &&
    is.numeric(norm$sd) &&
    length(norm$mean) == length(norm$sd)
  if (!ok) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be {.code NULL} or a list with numeric {.field mean} and {.field sd} of the same length.",
        x = describe_norm_input(norm)
      ),
      class = "imagerecipes_norm",
      call = call
    )
  }
  invisible(NULL)
}

describe_norm_input <- function(norm) {
  if (!is.list(norm)) {
    return(paste0("It is ", obj_type_friendly(norm), "."))
  }
  parts <- vapply(
    names(norm) %||% character(),
    function(nm) {
      el <- norm[[nm]]
      paste0("`", nm, "` is ", obj_type_friendly(el), " of length ", length(el))
    },
    character(1)
  )
  if (length(parts) == 0L) {
    return("It is a list with no named elements.")
  }
  paste0("It is a list where ", paste(parts, collapse = ", "), ".")
}

# One line describing normalization constants, used in the header and errors.
format_norm <- function(norm) {
  if (is.null(norm)) {
    return("none")
  }
  paste0(
    "mean = (",
    paste(round(norm$mean, 3), collapse = ", "),
    "), sd = (",
    paste(round(norm$sd, 3), collapse = ", "),
    ")"
  )
}

check_pixels <- function(x, arg = "x", call = rlang::caller_env()) {
  type_ok <- is.raw(x) || is.integer(x) || is.double(x)
  if (type_ok && is.array(x) && length(dim(x)) == 3L) {
    return(invisible(x))
  }
  if (!type_ok) {
    msg <- c(
      "{.arg {arg}} must have {.cls raw}, {.cls integer} or {.cls double} values.",
      x = "It is {.obj_type_friendly {x}}."
    )
  } else if (is.null(dim(x))) {
    msg <- c(
      "{.arg {arg}} must be an array with dimensions {.code height x width x channels}.",
      x = "It is {.obj_type_friendly {x}} with no dimensions."
    )
  } else {
    msg <- c(
      "{.arg {arg}} must have 3 dimensions: {.code height x width x channels}.",
      x = "It has {length(dim(x))} dimension{?s}: {.code {paste(dim(x), collapse = ' x ')}}."
    )
  }
  cli::cli_abort(msg, class = "imagerecipes_pixels", call = call)
}

# Creators and converters ------------------------------------------------------

#' @rdname image
#' @export
image_ref <- function(x) {
  x <- as.character(x)
  # vctrs treats NULL as the missing element of a list vector
  new_image(lapply(x, \(p) if (is.na(p)) NULL else p))
}

#' @rdname image
#' @export
as_image <- function(x, ...) {
  UseMethod("as_image")
}

#' @export
as_image.character <- function(x, ...) {
  image_ref(x)
}

#' @export
as_image.factor <- function(x, ...) {
  image_ref(x)
}

#' @export
as_image.array <- function(x, ...) {
  check_pixels(x)
  new_image(list(x))
}

#' @export
as_image.list <- function(x, ...) {
  elements <- vector("list", length(x))
  for (i in seq_along(x)) {
    el <- x[[i]]
    if (is.null(el)) {
      next
    }
    if (is.atomic(el) && !is.array(el) && length(el) == 1L) {
      if (is.na(el)) {
        next
      }
      if (is.character(el)) {
        elements[i] <- list(el)
        next
      }
    }
    check_pixels(el, arg = sprintf("x[[%d]]", i))
    elements[i] <- list(el)
  }
  new_image(elements)
}

#' @export
as_image.default <- function(x, ..., call = rlang::caller_env()) {
  cli::cli_abort(
    "Can't convert {.obj_type_friendly {x}} to an {.cls image} vector.",
    class = "imagerecipes_as_image",
    call = call
  )
}

#' @rdname image
#' @export
is_image <- function(x) {
  inherits(x, "imagerecipes_image")
}

#' @rdname image
#' @export
image_array <- function(x) {
  if (!is_image(x)) {
    cli::cli_abort(
      "{.arg x} must be an {.cls image} vector, not {.obj_type_friendly {x}}."
    )
  }
  norm <- image_norm(x)
  elements <- vctrs::vec_data(x)
  out <- NULL
  first_dim <- NULL
  missing <- integer()
  for (i in seq_along(elements)) {
    px <- image_decode_one(elements[[i]])
    if (is.null(px)) {
      missing <- c(missing, i)
      next
    }
    px <- pixels_for_use(px, norm)
    if (is.null(out)) {
      first_dim <- dim(px)
      out <- array(0, dim = c(length(elements), first_dim))
    } else if (!identical(dim(px), first_dim)) {
      cli::cli_abort(
        c(
          "All images must have the same size and number of channels.",
          x = "Image 1 is {first_dim[2]}x{first_dim[1]}x{first_dim[3]}, but image {i} is {dim(px)[2]}x{dim(px)[1]}x{dim(px)[3]}.",
          i = "Use {.fn step_image_resize} first."
        ),
        class = "imagerecipes_array_size"
      )
    }
    out[i, , , ] <- as.vector(px)
  }
  if (length(missing) > 0L) {
    abort_array_missing(elements, missing)
  }
  if (is.null(out)) {
    return(array(numeric(), dim = c(0L, 0L, 0L, 0L)))
  }
  out
}

abort_array_missing <- function(elements, missing, call = rlang::caller_env()) {
  shown <- utils::head(missing, 10L)
  labels <- vapply(
    shown,
    function(i) {
      el <- elements[[i]]
      if (is.character(el)) {
        paste0("Image ", i, ": `", el, "`")
      } else {
        paste0("Image ", i, ": a missing image")
      }
    },
    character(1)
  )
  names(labels) <- rep("x", length(labels))
  more <- length(missing) - length(shown)
  if (more > 0L) {
    labels <- c(labels, i = paste0("... and ", more, " more."))
  }
  cli::cli_abort(
    c(
      "{length(missing)} image{?s} {?is/are} missing or can't be read.",
      labels
    ),
    class = "imagerecipes_array_missing",
    call = call
  )
}

# vctrs ------------------------------------------------------------------------

#' @export
vec_ptype_abbr.imagerecipes_image <- function(x, ...) "img"

#' @export
vec_ptype_full.imagerecipes_image <- function(x, ...) "image"

check_same_norm <- function(x, y, call = rlang::caller_env()) {
  if (!identical(image_norm(x), image_norm(y))) {
    cli::cli_abort(
      c(
        "Can't combine image vectors with different normalizations.",
        x = "The first has norm: {format_norm(image_norm(x))}.",
        x = "The second has norm: {format_norm(image_norm(y))}."
      ),
      class = "imagerecipes_norm_mismatch",
      call = call
    )
  }
  invisible(NULL)
}

#' @export
vec_ptype2.imagerecipes_image.imagerecipes_image <- function(x, y, ...) {
  check_same_norm(x, y)
  new_image(norm = image_norm(x))
}

#' @export
vec_ptype2.imagerecipes_image.character <- function(x, y, ...) {
  new_image(norm = image_norm(x))
}

#' @export
vec_ptype2.character.imagerecipes_image <- function(x, y, ...) {
  new_image(norm = image_norm(y))
}

#' @export
vec_cast.imagerecipes_image.imagerecipes_image <- function(x, to, ...) {
  check_same_norm(x, to)
  x
}

#' @export
vec_cast.imagerecipes_image.character <- function(x, to, ...) {
  out <- image_ref(x)
  new_image(vctrs::vec_data(out), norm = image_norm(to))
}

# Printing ---------------------------------------------------------------------

#' @export
format.imagerecipes_image <- function(x, ...) {
  vapply(vctrs::vec_data(x), format_image_element, character(1))
}

format_image_element <- function(el) {
  if (is.null(el)) {
    return("NA")
  }
  if (is.character(el)) {
    return(paste0("ref: ", basename(el)))
  }
  d <- dim(el)
  type <- switch(typeof(el), raw = "u8", integer = "i16", double = "f64", "?")
  paste0("px: ", d[2], "x", d[1], "x", d[3], " ", type)
}

#' @exportS3Method vctrs::obj_print_header
obj_print_header.imagerecipes_image <- function(x, ...) {
  NextMethod()
  norm <- image_norm(x)
  if (!is.null(norm)) {
    cat("norm: ", format_norm(norm), "\n", sep = "")
  }
  invisible(x)
}

# Decoding ---------------------------------------------------------------------

# Returns pixels at native depth with dim c(height, width, channels), or NULL
# when the file cannot be read. Pixels pass through untouched. This is the one
# decode function every step uses.
image_decode_one <- function(el) {
  if (!is.character(el)) {
    return(el)
  }
  out <- tryCatch(
    {
      img <- magick::image_read(el)
      if (length(img) > 1L) {
        cli::cli_warn(
          "{.file {basename(el)}} has {length(img)} frames. Using the first.",
          class = "imagerecipes_multiframe"
        )
      }
      img <- magick::image_convert(
        img[1],
        colorspace = "sRGB",
        type = "TrueColor"
      )
      info <- magick::image_info(img)
      px <- decode_rgb_bytes(
        magick::image_write(img, format = "rgb", depth = 16),
        width = info$width,
        height = info$height
      )
      attr(px, "path") <- el
      px
    },
    error = \(e) NULL
  )
  out
}

# `bytes` holds interleaved 16-bit RGB samples. A source that is not 16-bit has
# equal low and high bytes, and is stored as 8-bit `raw`. A Q8 build of
# ImageMagick ignores the depth and gives 8-bit samples directly.
decode_rgb_bytes <- function(bytes, width, height) {
  n <- width * height * 3L
  if (length(bytes) == n) {
    px <- bytes
  } else if (length(bytes) == 2L * n) {
    first <- bytes[c(TRUE, FALSE)]
    second <- bytes[c(FALSE, TRUE)]
    if (identical(first, second)) {
      px <- first
    } else {
      px <- readBin(
        bytes,
        what = "integer",
        n = n,
        size = 2L,
        signed = FALSE,
        endian = .Platform$endian
      )
    }
  } else {
    cli::cli_abort("Unexpected number of bytes from magick.")
  }
  px <- array(px, dim = c(3L, width, height))
  aperm(px, c(3L, 2L, 1L))
}

# Pixels as unit-range doubles for arithmetic.
pixels_as_double <- function(px) {
  out <- px
  if (is.raw(px)) {
    out <- array(as.numeric(as.integer(px)) / 255, dim = dim(px))
  } else if (is.integer(px)) {
    out <- array(as.numeric(px) / 65535, dim = dim(px))
  }
  attr(out, "path") <- attr(px, "path")
  out
}

# Pixels as a step uses them: unit-range doubles, with the recorded
# normalization (if any) applied. This is the only place normalization is
# applied, so the stored column stays at native depth.
pixels_for_use <- function(px, norm = NULL, call = rlang::caller_env()) {
  px <- pixels_as_double(px)
  if (is.null(norm)) {
    return(px)
  }
  d <- dim(px)
  if (length(norm$mean) != d[3]) {
    cli::cli_abort(
      "The normalization has {length(norm$mean)} channel{?s}, but the image has {d[3]}.",
      class = "imagerecipes_norm_channels",
      call = call
    )
  }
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

# The magick boundary: magick objects are external pointers, so they only exist
# inside a step.
pixels_to_magick <- function(px) {
  magick::image_read(pixels_as_double(px))
}

magick_to_pixels <- function(img, path = NULL) {
  data <- magick::image_data(img, channels = "rgb")
  px <- aperm(unclass(data), c(3, 2, 1))
  attr(px, "path") <- path
  px
}

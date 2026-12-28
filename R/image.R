#' Image vectors
#'
#' An `image` vector holds one element per row of a data frame. Each element
#' is one of:
#'
#' * A reference: a file path. Nothing is decoded. A reference can carry decode
#'   options (`mode`, `orient` and `size`), set by [step_image_read()].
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
#' with per-channel `mean` and `sd`, or `list(per_image = TRUE)` to standardize
#' each image by its own channel means and standard deviations. The constants
#' are recorded by [step_image_normalize()] and applied at use time, never to
#' the stored pixels, so the column stays at native depth. A channel with a
#' standard deviation below `1e-6` is centered but not scaled. Combining image
#' vectors with different `norm` fields is an error.
#'
#' @section Decoding:
#' Files are decoded with magick, one image at a time, and the following
#' rules apply:
#'
#' * Grayscale files are decoded to one channel and all other files to three.
#'   An alpha channel is composited onto a background, white by default. Steps
#'   have a `background` argument to change it. Use [image_contract()] to make
#'   a column consistent.
#' * The EXIF orientation flag is applied by default, so a portrait photo
#'   stored sideways is decoded upright. Use `image_ref(orient = FALSE)` or
#'   `step_image_read(orient = FALSE)` to turn this off.
#' * CMYK and other color spaces are converted to sRGB. The conversion is lossy.
#' * Palette (indexed) images are expanded to RGB.
#' * 16-bit images are kept as 16-bit `integer`. Sources that are not 16-bit
#'   are stored as 8-bit `raw`, and so is a 16-bit image whose samples are all
#'   exactly 8-bit values, since nothing is lost. Float sources are read at the
#'   16-bit quantum depth of ImageMagick and stored as 16-bit `integer`.
#' * Files with several frames (GIF, multi-page TIFF, animated PNG and WebP)
#'   use the first frame, with a warning.
#' * A file that is missing or can't be read gives a missing image. Steps do
#'   not error on it.
#'
#' @param x For `image_ref()`, a character vector of file paths or a factor of
#'   them. For `as_image()`, a character vector or factor of paths, a 3D array
#'   of pixels, a list whose elements are `NULL`, a path, or a 3D array, or an
#'   image vector, which is returned unchanged. For
#'   `image_array()` and `is_image()`, an image vector or any object.
#' @param orient A logical. Should the EXIF orientation flag of a file be
#'   applied when it is decoded? Defaults to `TRUE`, which can swap the height
#'   and width of the decoded pixels. Use `FALSE` to decode the stored pixels
#'   as they are. `as_image()` always uses the default.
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
#' channels, so resize first. It errors when they do not, or when an image is
#' missing or unreadable. It holds a full-size double copy of every image, so call it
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
  if (!is.list(norm)) {
    cli::cli_abort(
      "{.arg {arg}} must be {.code NULL} or a list, not {.obj_type_friendly {norm}}.",
      call = call
    )
  }
  if (isTRUE(norm$per_image)) {
    return(invisible(NULL))
  }
  absent <- setdiff(c("mean", "sd"), names(norm))
  if (length(absent) > 0) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a list with elements {.field mean} and {.field sd}.",
        x = "It is missing {.field {absent}}."
      ),
      call = call
    )
  }
  for (nm in c("mean", "sd")) {
    if (!is.numeric(norm[[nm]])) {
      cli::cli_abort(
        "{.field {nm}} in {.arg {arg}} must be numeric, not {.obj_type_friendly {norm[[nm]]}}.",
        call = call
      )
    }
  }
  if (length(norm$mean) != length(norm$sd)) {
    cli::cli_abort(
      c(
        "{.field mean} and {.field sd} in {.arg {arg}} must have the same length.",
        x = "{.field mean} has length {length(norm$mean)} and {.field sd} has length {length(norm$sd)}."
      ),
      call = call
    )
  }
  invisible(NULL)
}

# A one-line description of normalization constants, used in the header and in
# errors.
format_norm <- function(norm) {
  if (is.null(norm)) {
    return("none")
  }
  if (isTRUE(norm$per_image)) {
    return("per image")
  }
  style <- list("vec-sep" = ", ", "vec-sep2" = ", ", "vec-last" = ", ")
  means <- cli::cli_vec(round(norm$mean, 3), style)
  sds <- cli::cli_vec(round(norm$sd, 3), style)
  cli::format_inline("mean = ({means}), sd = ({sds})")
}

# Population standard deviation of each column of a pixels-by-channels matrix.
population_sd <- function(m) {
  centered <- sweep(m, 2, colMeans(m), "-")
  sqrt(colMeans(centered^2))
}

# A channel whose standard deviation is below the tolerance is constant, so it is
# centered but not scaled.
safe_sd <- function(sd, tolerance = 1e-6) {
  sd[!is.na(sd) & sd < tolerance] <- 1
  sd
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
    dims <- cli::cli_vec(
      dim(x),
      list("vec-sep" = " x ", "vec-sep2" = " x ", "vec-last" = " x ")
    )
    msg <- c(
      "{.arg {arg}} must have 3 dimensions: {.code height x width x channels}.",
      x = "It has {length(dim(x))} dimension{?s}: {dims}."
    )
  }
  cli::cli_abort(msg, call = call)
}

# Creators and converters ------------------------------------------------------

#' @rdname image
#' @export
image_ref <- function(x, orient = TRUE) {
  check_bool(orient, arg = "orient")
  new_refs(x, orient = orient)
}

# References with decode options. The options are only attached when they differ
# from the defaults that `image_decode_one()` assumes, so plain references stay
# plain paths.
new_refs <- function(x, mode = "asis", orient = TRUE, size = NULL) {
  x <- as.character(x)
  opts <- decode_options(mode, orient, size)
  # vctrs treats NULL as the missing element of a list vector
  new_image(purrr::map(x, \(p) {
    if (is.na(p)) {
      return(NULL)
    }
    if (is.null(opts)) {
      return(p)
    }
    structure(p, decode = opts)
  }))
}

# The decode options of a reference, with defaults filled in.
ref_options <- function(el) {
  opts <- attr(el, "decode", exact = TRUE)
  list(
    mode = opts$mode %||% "asis",
    orient = opts$orient %||% TRUE,
    size = opts$size
  )
}

# NULL when every option is at its default.
decode_options <- function(mode, orient, size) {
  if (identical(mode, "asis") && isTRUE(orient) && is.null(size)) {
    return(NULL)
  }
  list(mode = mode, orient = orient, size = size)
}

ref_path <- function(el) {
  as.vector(el)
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

# An image vector is a list underneath, so it needs its own method or it would
# be rebuilt element by element and lose `norm`.
#' @export
as_image.imagerecipes_image <- function(x, ...) {
  x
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
        )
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
  msg <- c(
    "{length(missing)} image{?s} {?is/are} missing or can't be read.",
    x = "Positions: {shown}."
  )
  paths <- unlist(purrr::keep(elements[shown], is.character))
  if (length(paths) > 0L) {
    msg <- c(msg, x = "Paths: {.file {paths}}.")
  }
  if (length(missing) > length(shown)) {
    msg <- c(msg, i = "Showing the first {length(shown)} of {length(missing)}.")
  }
  cli::cli_abort(msg, call = call)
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
  purrr::map_chr(vctrs::vec_data(x), format_image_element)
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
# decode function every step uses. For a reference, the decode options it
# carries apply (see `step_image_read()`). With `mode = "asis"`, grayscale files
# give one channel and all others give three. In every mode, any alpha channel
# is composited onto `background`.
image_decode_one <- function(el, background = "white") {
  if (!is.character(el)) {
    return(el)
  }
  opts <- ref_options(el)
  path <- ref_path(el)
  out <- tryCatch(
    {
      img <- read_first_frame(path)
      prepared <- prepare_magick(img, opts, background)
      img <- prepared$img
      channels <- prepared$channels
      info <- magick::image_info(img)
      px <- decode_rgb_bytes(
        magick::image_write(
          img,
          format = if (channels == 1L) "gray" else "rgb",
          depth = 16
        ),
        width = info$width,
        height = info$height,
        channels = channels
      )
      attr(px, "path") <- path
      px
    },
    error = \(e) NULL
  )
  out
}

# Reads a file with magick and keeps the first frame, with a warning when there
# are more.
read_first_frame <- function(path, defines = NULL) {
  img <- magick::image_read(path, defines = defines)
  if (length(img) > 1L) {
    cli::cli_warn(
      "{.file {basename(path)}} has {length(img)} frames. Using the first."
    )
  }
  img[1]
}

# Applies orientation, size, alpha and the channel policy to one magick frame.
# Alpha is flattened before resizing so transparent pixels don't bleed into the
# edges. Returns the image, either Gray or sRGB TrueColor, and its channel count.
prepare_magick <- function(img, opts, background) {
  if (opts$orient) {
    img <- magick::image_orient(img)
  }
  img <- flatten_alpha(img, background)
  if (!is.null(opts$size)) {
    img <- magick::image_resize(
      img,
      paste0(opts$size[[1]], "x", opts$size[[2]], "!")
    )
  }
  gray <- switch(
    opts$mode,
    gray = TRUE,
    rgb = FALSE,
    is_gray_image(img)
  )
  if (gray) {
    img <- magick::image_convert(img, colorspace = "Gray", type = "Grayscale")
  } else {
    img <- magick::image_convert(img, colorspace = "sRGB", type = "TrueColor")
  }
  list(img = img, channels = if (gray) 1L else 3L)
}

is_gray_image <- function(img) {
  identical(as.character(magick::image_info(img)$colorspace), "Gray")
}

# Composites the alpha channel of a magick image onto `background`. A gray image
# with a colored background becomes a color image.
flatten_alpha <- function(img, background) {
  if (!isTRUE(magick::image_info(img)$matte)) {
    return(img)
  }
  if (is_gray_image(img) && !is_gray_color(background)) {
    img <- magick::image_convert(img, colorspace = "sRGB")
  }
  magick::image_background(img, background, flatten = TRUE)
}

# `bytes` holds interleaved 16-bit samples. A source that is not 16-bit has
# equal low and high bytes, and is stored as 8-bit `raw`. A Q8 build of
# ImageMagick ignores the depth and gives 8-bit samples directly.
decode_rgb_bytes <- function(bytes, width, height, channels = 3L) {
  n <- width * height * channels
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
  px <- array(px, dim = c(channels, width, height))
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
  m <- matrix(px, ncol = d[3])
  if (isTRUE(norm$per_image)) {
    norm <- list(mean = colMeans(m), sd = population_sd(m))
  }
  if (length(norm$mean) != d[3]) {
    cli::cli_abort(
      "The normalization has {length(norm$mean)} channel{?s}, but the image has {d[3]}.",
      call = call
    )
  }
  m <- sweep(m, 2, norm$mean, "-")
  m <- sweep(m, 2, safe_sd(norm$sd), "/")
  out <- array(m, dim = d)
  attr(out, "path") <- attr(px, "path")
  out
}

# The magick boundary: magick objects are external pointers, so they only exist
# inside a step.
pixels_to_magick <- function(px) {
  magick::image_read(pixels_as_double(px))
}

magick_to_pixels <- function(img, path = NULL) {
  channels <- if (is_gray_image(img)) "gray" else "rgb"
  data <- magick::image_data(img, channels = channels)
  px <- aperm(unclass(data), c(3, 2, 1))
  attr(px, "path") <- path
  px
}

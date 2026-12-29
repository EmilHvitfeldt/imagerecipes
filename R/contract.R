#' The image contract
#'
#' The contract of an image column records what its images look like when a
#' recipe is trained: the number of channels, the bit depth, and optionally the
#' size. When new images are baked, steps coerce them to the contract instead of
#' erroring.
#'
#' @section Channels:
#' A contract has one channel (grayscale) or three (color). When the training
#' images disagree, the most common count wins and a warning says so. Images
#' are coerced to it like this:
#'
#' * Grayscale to color replicates the channel.
#' * Color to grayscale uses the Rec. 709 luma weights, `0.2126 R + 0.7152 G +
#'   0.0722 B`.
#' * An alpha channel (two or four channels) is composited onto `background`,
#'   white by default. A contract never has an alpha channel.
#'
#' @section Depth:
#' Pixels are rescaled to the depth of the contract (`"raw"` for 8-bit,
#' `"integer"` for 16-bit and `"double"` for float). It is `NA` when the
#' training column only holds references, since the depth of a file is only
#' known once it is decoded, and then depth is not enforced.
#'
#' @section Size:
#' Images of a different size are not an error, since resizing is a later step.
#' The size is only recorded when `size = TRUE`, for steps that need every image
#' to have it, and [check_image_contract()] then errors on a different size.
#'
#' @section Warnings:
#' Coercion is silent by default. Steps have a `coercion` argument, and
#' `coercion = "warn"` gives one warning per column when images had to be
#' coerced.
#'
#' @section Missing images:
#' Missing and unreadable images are skipped. They stay missing.
#'
#' @param x An image vector.
#' @param contract An image contract made by `image_contract()`.
#' @param size Record the size of the images? If the images differ in size, the
#'   most common size is used.
#' @param background The color to composite alpha channels onto, any color R
#'   knows. Steps have a `background` argument too.
#' @param arg The name of `x` to use in errors.
#'
#' @details
#' `image_contract()` learns a contract from `x`. References are read one at a
#' time to find their number of channels and size, and nothing is kept.
#'
#' `check_image_contract()` checks that every image in `x` can be coerced to the
#' contract and returns `x` invisibly. It errors with class
#' `imagerecipes_contract_mismatch` for an image that can't: one with a number
#' of channels other than 1 to 4, or a size other than the recorded size. The
#' error reports the column, the expected and actual contract, and the row.
#'
#' @return `image_contract()` returns an `imagerecipes_image_contract` object.
#'   `check_image_contract()` returns `x` invisibly.
#'
#' @examples
#' x <- as_image(list(
#'   array(as.raw(1:12), dim = c(2, 2, 3)),
#'   array(as.raw(1:4), dim = c(2, 2, 1))
#' ))
#' contract <- image_contract(x[1])
#' contract
#' check_image_contract(x, contract)
#' @name image_contract
NULL

#' @rdname image_contract
#' @export
image_contract <- function(x, size = FALSE, background = "white", arg = "x") {
  check_image_arg(x, arg = arg)
  check_bool(size)
  check_background(background)
  heads <- image_headers(x, background)
  contract_from_heads(heads, size = size, arg = arg)
}

image_headers <- function(x, background) {
  purrr::compact(purrr::map(
    vctrs::vec_data(x),
    image_header,
    background = background
  ))
}

contract_from_heads <- function(heads, size = FALSE, arg = "x") {
  channels <- purrr::map_int(heads, "channels")
  if (length(unique(channels)) > 1L) {
    counts <- table(channels)
    lines <- sprintf(
      "%d image%s with %s channel%s",
      as.integer(counts),
      ifelse(counts == 1L, "", "s"),
      names(counts),
      ifelse(names(counts) == "1", "", "s")
    )
    cli::cli_warn(
      c(
        "The images in {.arg {arg}} have different numbers of channels.",
        stats::setNames(lines, rep("*", length(lines))),
        i = "Using the most common, {modal(channels)}."
      ),
      class = "imagerecipes_contract_mixed"
    )
  }
  depths <- purrr::map_chr(heads, "depth")
  depths <- depths[!is.na(depths)]
  sizes <- NULL
  if (size && length(heads) > 0L) {
    sizes <- purrr::map(heads, "size")
    keys <- purrr::map_chr(sizes, paste, collapse = "x")
    sizes <- sizes[[match(modal(keys), keys)]]
  }
  new_image_contract(
    channels = if (length(channels) > 0L) modal(channels) else NA_integer_,
    depth = if (length(depths) > 0L) modal(depths) else NA_character_,
    size = sizes
  )
}

#' @rdname image_contract
#' @export
check_image_contract <- function(
  x,
  contract,
  background = "white",
  arg = "x"
) {
  check_image_arg(x, arg = arg)
  check_contract(contract)
  check_background(background)
  for (i in seq_along(x)) {
    head <- image_header(vctrs::vec_data(x)[[i]], background)
    if (!is.null(head)) {
      check_header(head, contract, column = arg, row = i)
    }
  }
  invisible(x)
}

# Constructor and methods ------------------------------------------------------

new_image_contract <- function(channels, depth, size = NULL) {
  structure(
    list(
      channels = as.integer(channels),
      depth = as.character(depth),
      size = if (!is.null(size)) as.integer(size)
    ),
    class = "imagerecipes_image_contract"
  )
}

check_contract <- function(x, arg = "contract", call = rlang::caller_env()) {
  if (!inherits(x, "imagerecipes_image_contract")) {
    cli::cli_abort(
      "{.arg {arg}} must be an image contract, not {.obj_type_friendly {x}}.",
      call = call
    )
  }
  invisible(x)
}

check_image_arg <- function(x, arg = "x", call = rlang::caller_env()) {
  if (!is_image(x)) {
    cli::cli_abort(
      "{.arg {arg}} must be an {.cls image} vector, not {.obj_type_friendly {x}}.",
      call = call
    )
  }
  invisible(x)
}

format_contract <- function(x) {
  if (is.na(x$channels)) {
    return("no images")
  }
  parts <- paste0(x$channels, if (x$channels == 1L) " channel" else " channels")
  if (!is.na(x$depth)) {
    parts <- c(parts, paste0(x$depth, " depth"))
  }
  if (!is.null(x$size)) {
    parts <- c(parts, paste0(x$size[2], "x", x$size[1]))
  }
  paste(parts, collapse = ", ")
}

#' @export
format.imagerecipes_image_contract <- function(x, ...) {
  format_contract(x)
}

#' @export
print.imagerecipes_image_contract <- function(x, ...) {
  cat("<image contract>: ", format_contract(x), "\n", sep = "")
  invisible(x)
}

# Headers ----------------------------------------------------------------------

# What the contract needs to know about one element, without keeping pixels:
# the channels the element has once alpha is composited, its depth (only known
# for pixels) and its size (height, width). NULL for a missing element or an
# unreadable file.
image_header <- function(el, background) {
  if (is.null(el)) {
    return(NULL)
  }
  if (is.character(el)) {
    return(tryCatch(
      file_header(ref_path(el), background, ref_options(el)),
      error = \(e) NULL
    ))
  }
  d <- dim(el)
  list(
    channels = header_channels(d[3]),
    raw_channels = d[3],
    depth = typeof(el),
    size = d[1:2]
  )
}

file_header <- function(path, background, opts = ref_options(path)) {
  img <- magick::image_read(path)[1]
  if (opts$orient) {
    img <- magick::image_orient(img)
  }
  info <- magick::image_info(img)
  size <- c(info$height, info$width)
  if (!is.null(opts$size)) {
    size <- c(opts$size[[2]], opts$size[[1]])
  }
  gray <- is_gray_image(img)
  gray_result <- gray && (!isTRUE(info$matte) || is_gray_color(background))
  channels <- switch(
    opts$mode,
    gray = 1L,
    rgb = 3L,
    if (gray_result) 1L else 3L
  )
  list(
    channels = channels,
    raw_channels = channels,
    depth = NA_character_,
    size = size
  )
}

# The channels an element has once its alpha channel is composited away.
header_channels <- function(channels) {
  switch(
    as.character(channels),
    "1" = 1L,
    "2" = 1L,
    "3" = 3L,
    "4" = 3L,
    channels
  )
}

check_header <- function(
  head,
  contract,
  column,
  row,
  call = rlang::caller_env()
) {
  channels <- head$raw_channels
  if (!channels %in% 1:4) {
    abort_contract_mismatch(
      head,
      contract,
      column,
      row,
      problem = sprintf(
        "It has %d channels, and only 1 to 4 can be coerced.",
        channels
      ),
      call = call
    )
  }
  wrong_size <- !is.null(contract$size) &&
    !identical(as.integer(head$size), contract$size)
  if (wrong_size) {
    abort_contract_mismatch(
      head,
      contract,
      column,
      row,
      problem = sprintf(
        "Its size is %dx%d, and the contract needs %dx%d.",
        head$size[2],
        head$size[1],
        contract$size[2],
        contract$size[1]
      ),
      call = call
    )
  }
  invisible(NULL)
}

abort_contract_mismatch <- function(
  head,
  contract,
  column,
  row,
  problem,
  call = rlang::caller_env()
) {
  actual <- new_image_contract(
    channels = head$raw_channels,
    depth = head$depth,
    size = head$size
  )
  cli::cli_abort(
    c(
      "Image {row} in {.field {column}} doesn't match the image contract.",
      x = problem,
      i = "Expected: {format_contract(contract)}.",
      i = "Actual: {format_contract(actual)}."
    ),
    class = "imagerecipes_contract_mismatch",
    column = column,
    expected = contract,
    actual = actual,
    row = row,
    call = call
  )
}

# Coercion ---------------------------------------------------------------------

check_background <- function(
  x,
  arg = rlang::caller_arg(x),
  call = rlang::caller_env()
) {
  valid <- is.character(x) &&
    length(x) == 1L &&
    !is.na(x) &&
    !is.null(tryCatch(grDevices::col2rgb(x), error = \(e) NULL))
  if (!valid) {
    cli::cli_abort(
      "{.arg {arg}} must be a single color R knows, not {.obj_type_friendly {x}}.",
      call = call
    )
  }
  invisible(x)
}

is_gray_color <- function(color) {
  rgb <- grDevices::col2rgb(color)
  rgb[1] == rgb[2] && rgb[2] == rgb[3]
}

# Pixels coerced to the contract. `tally` is an environment that counts the
# images that had to change.
coerce_pixels <- function(
  px,
  contract,
  column,
  row,
  tally = NULL,
  background = "white"
) {
  head <- image_header(px, background = "white")
  check_header(head, contract, column = column, row = row)
  channels <- head$raw_channels
  target <- contract$channels
  same_depth <- is.na(contract$depth) || identical(typeof(px), contract$depth)
  if (is.na(target) || (channels == target && same_depth)) {
    return(px)
  }
  if (!is.null(tally)) {
    tally$n <- tally$n + 1L
  }
  path <- attr(px, "path")
  out <- pixels_as_double(px)
  out <- convert_channels(out, target, background)
  out <- convert_depth(out, contract$depth)
  attr(out, "path") <- path
  out
}

convert_channels <- function(px, target, background) {
  d <- dim(px)
  channels <- d[3]
  if (channels %in% c(2L, 4L)) {
    px <- composite_alpha(px, background)
    channels <- dim(px)[3]
  }
  if (channels == target) {
    return(px)
  }
  if (target == 3L) {
    return(array(rep(px, 3L), dim = c(d[1:2], 3L)))
  }
  weights <- c(0.2126, 0.7152, 0.0722)
  gray <- px[,, 1] * weights[1] + px[,, 2] * weights[2] + px[,, 3] * weights[3]
  array(gray, dim = c(d[1:2], 1L))
}

composite_alpha <- function(px, background) {
  d <- dim(px)
  k <- d[3] - 1L
  alpha <- px[,, d[3]]
  bg <- grDevices::col2rgb(background)[, 1] / 255
  bg <- if (k == 1L) sum(bg * c(0.2126, 0.7152, 0.0722)) else bg
  out <- array(0, dim = c(d[1:2], k))
  for (j in seq_len(k)) {
    out[,, j] <- px[,, j] * alpha + bg[[j]] * (1 - alpha)
  }
  out
}

convert_depth <- function(px, depth) {
  if (is.na(depth) || identical(depth, "double")) {
    return(px)
  }
  scale <- if (identical(depth, "raw")) 255 else 65535
  values <- floor(pmin(pmax(px, 0), 1) * scale + 0.5)
  if (identical(depth, "raw")) {
    array(as.raw(values), dim = dim(px))
  } else {
    array(as.integer(values), dim = dim(px))
  }
}

# Decodes one element for a step, and coerces it to the contract. A missing or
# unreadable image gives NULL.
decode_for_contract <- function(
  el,
  contract,
  column,
  row,
  tally = NULL,
  background = "white"
) {
  px <- image_decode_one(el, background = background)
  if (is.null(px)) {
    return(NULL)
  }
  coerce_pixels(
    px,
    contract,
    column = column,
    row = row,
    tally = tally,
    background = background
  )
}

# Applies `f` to every image of `x`, decoded one at a time and coerced to the
# contract. Missing images give NULL. Warns once at the end, when `coercion` is
# "warn" and some images had to be coerced.
map_contract <- function(
  x,
  f,
  contract,
  column,
  background = "white",
  coercion = "silent",
  ...
) {
  tally <- new.env(parent = emptyenv())
  tally$n <- 0L
  elements <- vctrs::vec_data(x)
  out <- vector("list", length(elements))
  for (i in seq_along(elements)) {
    px <- decode_for_contract(
      elements[[i]],
      contract,
      column,
      i,
      tally,
      background = background
    )
    if (!is.null(px)) {
      out[i] <- list(f(px, ...))
    }
  }
  if (tally$n > 0L && identical(coercion, "warn")) {
    cli::cli_warn(
      c(
        "Coerced {tally$n} image{?s} in {.field {column}} to the image contract.",
        i = "The contract is {format_contract(contract)}."
      ),
      class = "imagerecipes_contract_coerced"
    )
  }
  out
}

modal <- function(x) {
  u <- unique(x)
  u[which.max(tabulate(match(x, u)))]
}

# Contracts of the selected columns of a training set.
image_contracts <- function(
  training,
  col_names,
  background = "white",
  size = FALSE
) {
  contracts <- purrr::map(col_names, \(col) {
    image_contract(
      training[[col]],
      size = size,
      background = background,
      arg = col
    )
  })
  names(contracts) <- col_names
  contracts
}

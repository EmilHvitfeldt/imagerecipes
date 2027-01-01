luma_presets <- function() {
  list(
    rec709 = c(0.2126, 0.7152, 0.0722),
    rec601 = c(0.299, 0.587, 0.114),
    rec2020 = c(0.2627, 0.678, 0.0593),
    mean = rep(1 / 3, 3)
  )
}

luma_weights <- function(weights = "rec709") {
  if (is.character(weights)) {
    return(luma_presets()[[weights]])
  }
  weights / sum(weights)
}

check_luma_weights <- function(
  x,
  arg = rlang::caller_arg(x),
  call = rlang::caller_env()
) {
  presets <- names(luma_presets())
  if (is.character(x)) {
    if (length(x) == 1L && !is.na(x) && x %in% presets) {
      return(invisible(x))
    }
    cli::cli_abort(
      "{.arg {arg}} must be a preset ({.or {.val {presets}}}) or three numbers, not {.val {x}}.",
      call = call
    )
  }
  valid <- is.numeric(x) &&
    length(x) == 3L &&
    all(is.finite(x)) &&
    all(x >= 0) &&
    sum(x) > 0
  if (!valid) {
    cli::cli_abort(
      c(
        "{.arg {arg}} must be a preset ({.or {.val {presets}}}) or three non-negative numbers.",
        i = "The numbers must be finite and not all zero."
      ),
      call = call
    )
  }
  invisible(x)
}

format_luma_weights <- function(weights) {
  if (is.character(weights)) {
    return(weights)
  }
  paste(signif(luma_weights(weights), 4), collapse = ", ")
}

gray_one <- function(px, weights, background) {
  if (dim(px)[3] == 1L) {
    return(px)
  }
  out <- pixels_as_double(px)
  if (dim(out)[3] %in% c(2L, 4L)) {
    out <- composite_alpha(out, background)
  }
  if (dim(out)[3] == 3L) {
    d <- dim(out)
    gray <- out[,, 1] *
      weights[1] +
      out[,, 2] * weights[2] +
      out[,, 3] * weights[3]
    out <- array(gray, dim = c(d[1:2], 1L))
  }
  res <- pixels_from_double(out, like = px)
  attr(res, "path") <- attr(px, "path")
  res
}

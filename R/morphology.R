morphology_operations <- c("erode", "dilate", "open", "close")

morphology_shapes <- c("square", "cross", "disk")

morphology_offsets <- function(radius, shape) {
  offsets <- window_offsets(radius)
  keep <- switch(
    shape,
    square = rep(TRUE, nrow(offsets)),
    cross = offsets$dy == 0L | offsets$dx == 0L,
    disk = offsets$dy^2 + offsets$dx^2 <= radius^2
  )
  offsets[keep, , drop = FALSE]
}

morphology_pass <- function(x, offsets, combine, iterations) {
  for (iter in seq_len(iterations)) {
    out <- x
    for (i in seq_len(nrow(offsets))) {
      out <- combine(out, shifted(x, offsets$dy[i], offsets$dx[i]))
    }
    x <- out
  }
  x
}

morphology_one <- function(
  px,
  operation,
  shape,
  radius,
  iterations,
  background
) {
  out <- pixels_as_double(px)
  if (dim(out)[3] %in% c(2L, 4L)) {
    out <- composite_alpha(out, background)
  }
  if (anyNA(out)) {
    return(NULL)
  }
  offsets <- morphology_offsets(radius, shape)
  erode <- \(x) morphology_pass(x, offsets, pmin, iterations)
  dilate <- \(x) morphology_pass(x, offsets, pmax, iterations)
  out <- switch(
    operation,
    erode = erode(out),
    dilate = dilate(out),
    open = dilate(erode(out)),
    close = erode(dilate(out))
  )
  res <- pixels_from_double(out, like = px)
  attr(res, "path") <- attr(px, "path")
  res
}

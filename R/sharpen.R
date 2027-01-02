unsharp_lightness <- function(l, amount, radius, threshold) {
  d <- dim(l)
  x <- array(pmin(pmax(l, 0), 1), dim = c(d, 1L))
  blurred <- gaussian_smooth(x, ceiling(3 * radius), radius)
  detail <- x - blurred
  detail[abs(detail) < threshold] <- 0
  array(pmin(pmax(x + amount * detail, 0), 1), dim = d)
}

sharpen_one <- function(px, amount, radius, threshold, background) {
  f <- \(l) unsharp_lightness(l, amount, radius, threshold)
  out <- map_lightness(pixels_as_double(px), f, background)
  res <- pixels_from_double(out, like = px)
  attr(res, "path") <- attr(px, "path")
  res
}

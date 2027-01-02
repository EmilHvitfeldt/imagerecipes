threshold_methods <- c("fixed", "otsu", "adaptive_mean", "adaptive_gaussian")

otsu_level <- function(gray) {
  bins <- as.integer(round(gray * 255)) + 1L
  counts <- tabulate(bins, nbins = 256L)
  total <- sum(counts)
  levels <- seq_len(256L) - 1L
  weight_bg <- cumsum(counts)
  weight_fg <- total - weight_bg
  sum_bg <- cumsum(counts * levels)
  mean_bg <- sum_bg / pmax(weight_bg, 1)
  mean_fg <- (sum(counts * levels) - sum_bg) / pmax(weight_fg, 1)
  between <- weight_bg * weight_fg * (mean_bg - mean_fg)^2
  (which.max(between) - 1L) / 255
}

box_smooth <- function(x, radius) {
  offsets <- seq(-radius, radius)
  k <- length(offsets)
  rows <- x * 0
  for (o in offsets) {
    rows <- rows + shifted(x, o, 0L) / k
  }
  out <- rows * 0
  for (o in offsets) {
    out <- out + shifted(rows, 0L, o) / k
  }
  out
}

threshold_one <- function(
  px,
  method,
  level,
  block_size,
  offset,
  invert,
  background
) {
  gray <- convert_channels(pixels_as_double(px), 1L, background)
  if (anyNA(gray)) {
    return(NULL)
  }
  if (method == "otsu") {
    gray <- round(gray * 255) / 255
  }
  radius <- (block_size - 1L) %/% 2L
  cutoff <- switch(
    method,
    fixed = level,
    otsu = otsu_level(gray),
    adaptive_mean = box_smooth(gray, radius) - offset,
    adaptive_gaussian = gaussian_smooth(gray, radius, radius / 2) - offset
  )
  white <- gray > cutoff + 1e-9
  if (invert) {
    white <- !white
  }
  res <- array(as.raw(white * 255L), dim = c(dim(gray)[1:2], 1L))
  attr(res, "path") <- attr(px, "path")
  res
}

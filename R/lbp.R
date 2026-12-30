lbp_min_points <- 4
lbp_max_points <- 16

lbp_nbins <- function(points, method) {
  switch(
    method,
    default = 2^points,
    uniform = points * (points - 1) + 3,
    riu2 = points + 2
  )
}

lbp_labels <- function(n) {
  numbered_labels("lbp_", n)
}

lbp_names <- function(column, n) {
  paste0(column, "_", lbp_labels(n))
}

lbp_margin <- function(radius) {
  as.integer(min(ceiling(radius), 1e9))
}

lbp_center_tolerance <- 1e-9

lbp_bits <- function(gray, points, radius) {
  margin <- lbp_margin(radius)
  h <- nrow(gray)
  w <- ncol(gray)
  if (h <= 2L * margin || w <= 2L * margin) {
    return(NULL)
  }
  rows <- (margin + 1L):(h - margin)
  cols <- (margin + 1L):(w - margin)
  center <- as.vector(gray[rows, cols])
  bits <- matrix(0L, nrow = length(center), ncol = points)
  for (i in seq_len(points)) {
    angle <- 2 * pi * (i - 1L) / points
    dr <- round(-radius * sin(angle), 5)
    dc <- round(radius * cos(angle), 5)
    r0 <- floor(dr)
    c0 <- floor(dc)
    fr <- dr - r0
    fc <- dc - c0
    at <- function(r, c) as.vector(gray[rows + r, cols + c])
    neighbor <- (1 - fr) * (1 - fc) * at(r0, c0)
    if (fc > 0) {
      neighbor <- neighbor + (1 - fr) * fc * at(r0, c0 + 1L)
    }
    if (fr > 0) {
      neighbor <- neighbor + fr * (1 - fc) * at(r0 + 1L, c0)
    }
    if (fr > 0 && fc > 0) {
      neighbor <- neighbor + fr * fc * at(r0 + 1L, c0 + 1L)
    }
    bits[, i] <- as.integer(neighbor - center >= -lbp_center_tolerance)
  }
  bits
}

lbp_bin_of_bits <- function(bits, method) {
  p <- ncol(bits)
  if (identical(method, "default")) {
    return(as.integer(bits %*% 2^(seq_len(p) - 1L)) + 1L)
  }
  changes <- rowSums(bits != bits[, c(seq_len(p)[-1L], 1L), drop = FALSE])
  ones <- rowSums(bits)
  uniform <- changes <= 2L
  if (identical(method, "riu2")) {
    return(as.integer(ifelse(uniform, ones, p + 1L)) + 1L)
  }
  previous <- bits[, c(p, seq_len(p - 1L)), drop = FALSE]
  start <- as.vector((bits * (1L - previous)) %*% (seq_len(p) - 1L))
  bin <- (ones - 1L) * p + start + 2L
  bin[ones == 0L] <- 1L
  bin[ones == p] <- p * (p - 1L) + 2L
  bin[!uniform] <- p * (p - 1L) + 3L
  as.integer(bin)
}

lbp_bin_image <- function(gray, points, radius, method) {
  bits <- lbp_bits(gray, points, radius)
  if (is.null(bits)) {
    return(NULL)
  }
  margin <- lbp_margin(radius)
  matrix(
    lbp_bin_of_bits(bits, method),
    nrow = nrow(gray) - 2L * margin,
    ncol = ncol(gray) - 2L * margin
  )
}

lbp_gray <- function(gray, points = 8, radius = 1, method = "uniform") {
  n <- lbp_nbins(points, method)
  if (anyNA(gray)) {
    return(rep(NA_real_, n))
  }
  bins <- lbp_bin_image(gray, points, radius, method)
  if (is.null(bins)) {
    return(rep(NA_real_, n))
  }
  tabulate(bins, nbins = n) / length(bins)
}

lbp_pixels <- function(px, points, radius, method) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  lbp_gray(gray, points, radius, method)
}

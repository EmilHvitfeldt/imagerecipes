# The local binary pattern histogram of a gray image, after Ojala, Pietikainen
# and Maenpaa (2002). The functions work on a plain matrix so they can be tested
# without images.

# The most and fewest neighbors. 2^16 = 65536 is the largest number of bins, for
# `method = "default"`.
lbp_min_points <- 4
lbp_max_points <- 16

# The number of bins of the histogram, so the number of features.
lbp_nbins <- function(points, method) {
  switch(
    method,
    default = 2^points,
    uniform = points * (points - 1) + 3,
    riu2 = points + 2
  )
}

# The feature labels, such as "lbp_001" to "lbp_059".
lbp_labels <- function(n) {
  numbered_labels("lbp_", n)
}

lbp_names <- function(column, n) {
  paste0(column, "_", lbp_labels(n))
}

# The rows and columns lost on each side of the image, so that every neighbor
# lies inside it.
lbp_margin <- function(radius) {
  # Capped so that `2L * margin` cannot overflow. No image is that large, so
  # a larger radius still gives NA features.
  as.integer(min(ceiling(radius), 1e9))
}

# A neighbor counts as at least the center when it is not below it by more than
# this. Interpolating a constant image can land a few ulps under the constant,
# and that must not flip the bit. It is far below the step of 8-bit and 16-bit
# data, and the documentation of the step mentions it.
lbp_tolerance <- 1e-9

# The bits of the pixels that have all their neighbors inside the image, as an
# integer matrix with one row per pixel (column by column, as a matrix is
# stored) and one column per neighbor. Neighbor `i` (from 1) lies at the angle
# `2 * pi * (i - 1) / points`, counterclockwise from the right, at distance
# `radius` from the center, and has its value linearly interpolated between the
# four pixels around it. A bit is 1 when the neighbor is at least as bright as
# the center. Returns NULL when no pixel has all its neighbors inside.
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
    # Rounded so that an offset of 1 does not become 0.9999999999999999.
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
    bits[, i] <- as.integer(neighbor - center >= -lbp_tolerance)
  }
  bits
}

# The bin, from 1, of each row of bits.
#
# * "default": the code, `sum(bit_i * 2^(i - 1))`, plus 1.
# * "riu2": the number of 1s of a pattern with at most 2 circular 0/1
#   transitions, plus 1, and `points + 2` for any other pattern.
# * "uniform": a pattern with at most 2 circular transitions has its own bin,
#   ordered by its number of 1s and then by the neighbor where its run of 1s
#   starts (all 0s is bin 1 and all 1s is the one before last), and all other
#   patterns share the last bin.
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

# The bin of each pixel with all its neighbors inside the image, as a matrix
# with the margin removed from every side. NULL when there is no such pixel.
lbp_image <- function(gray, points, radius, method) {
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

# The features of one gray image, a matrix: the proportion of the pixels in each
# bin. An image without a pixel that has all its neighbors inside, and an image
# with a missing pixel, give NA for every feature.
lbp_compute <- function(gray, points = 8, radius = 1, method = "uniform") {
  n <- lbp_nbins(points, method)
  if (anyNA(gray)) {
    return(rep(NA_real_, n))
  }
  bins <- lbp_image(gray, points, radius, method)
  if (is.null(bins)) {
    return(rep(NA_real_, n))
  }
  tabulate(bins, nbins = n) / length(bins)
}

# The features of one image of pixels coerced to the contract. Color is
# converted to gray with the Rec. 709 luma weights, as the contract does.
lbp_one <- function(px, points, radius, method) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  lbp_compute(gray, points, radius, method)
}

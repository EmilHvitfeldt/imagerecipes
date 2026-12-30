hash_methods <- c("difference", "average", "perceptual", "wavelet")

hash_outputs <- c("bits", "string")

hash_prefixes <- c(
  average = "ahash",
  difference = "dhash",
  perceptual = "phash",
  wavelet = "whash"
)

hash_tie_margin <- 1e-10

hash_haar_levels <- 3L

hash_labels <- function(method, size, output) {
  prefix <- hash_prefixes[[method]]
  if (identical(output, "string")) {
    return(prefix)
  }
  numbered_labels(paste0(prefix, "_"), size^2)
}

hash_names <- function(column, method, size, output) {
  paste0(column, "_", hash_labels(method, size, output))
}

hash_thumbnail <- function(gray, h, w) {
  x <- array(gray, dim = c(nrow(gray), ncol(gray), 1L))
  out <- scale_pixels(x, h, w, interpolation = "area", antialias = TRUE)
  matrix(out, nrow = h, ncol = w)
}

hash_bits <- function(m) {
  as.integer(t(m))
}

hash_average <- function(gray, size) {
  m <- hash_thumbnail(gray, size, size)
  hash_bits(m > mean(m) + hash_tie_margin)
}

hash_difference <- function(gray, size) {
  m <- hash_thumbnail(gray, size, size + 1L)
  hash_bits(
    m[, -1L, drop = FALSE] > m[, -(size + 1L), drop = FALSE] + hash_tie_margin
  )
}

hash_dct_basis <- function(n) {
  k <- seq_len(n) - 1L
  cos(outer(k, k, \(k, i) pi * (2 * i + 1) * k / (2 * n)))
}

hash_perceptual <- function(gray, size) {
  n <- 4L * size
  m <- hash_thumbnail(gray, n, n)
  basis <- hash_dct_basis(n)[seq_len(size), , drop = FALSE]
  coefs <- basis %*% m %*% t(basis)
  hash_bits(coefs > stats::median(coefs[-1L]) + hash_tie_margin)
}

hash_haar_ll <- function(m) {
  odd_r <- seq(1L, nrow(m), by = 2L)
  odd_c <- seq(1L, ncol(m), by = 2L)
  (m[odd_r, odd_c, drop = FALSE] +
    m[odd_r + 1L, odd_c, drop = FALSE] +
    m[odd_r, odd_c + 1L, drop = FALSE] +
    m[odd_r + 1L, odd_c + 1L, drop = FALSE]) /
    4
}

hash_wavelet <- function(gray, size) {
  n <- size * 2L^hash_haar_levels
  m <- hash_thumbnail(gray, n, n)
  for (level in seq_len(hash_haar_levels)) {
    m <- hash_haar_ll(m)
  }
  hash_bits(m > stats::median(m) + hash_tie_margin)
}

hash_gray <- function(gray, method, size) {
  switch(
    method,
    average = hash_average(gray, size),
    difference = hash_difference(gray, size),
    perceptual = hash_perceptual(gray, size),
    wavelet = hash_wavelet(gray, size)
  )
}

hash_pixels <- function(px, method, size, output) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  bits <- hash_gray(gray, method, size)
  if (identical(output, "string")) {
    return(paste(bits, collapse = ""))
  }
  bits
}

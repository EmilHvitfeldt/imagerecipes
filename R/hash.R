# Perceptual hashes of a gray image: the average, difference, perceptual (DCT)
# and wavelet (Haar) hashes. The functions work on a plain matrix so they can be
# tested without images. Each hash is a vector of `size^2` bits (0L or 1L),
# ordered by row.

hash_methods <- c("difference", "average", "perceptual", "wavelet")

hash_outputs <- c("bits", "string")

hash_prefixes <- c(
  average = "ahash",
  difference = "dhash",
  perceptual = "phash",
  wavelet = "whash"
)

# A value must be larger than its threshold by more than this to give a 1, so
# floating point error on a constant image does not give random bits.
hash_eps <- 1e-10

# The number of Haar levels of the wavelet hash.
hash_haar_levels <- 3L

# The labels of the bit columns, such as "dhash_01" to "dhash_64". The number is
# zero-padded to the width of the number of bits.
hash_labels <- function(method, size, output) {
  prefix <- hash_prefixes[[method]]
  if (identical(output, "string")) {
    return(prefix)
  }
  n <- size^2
  paste0(prefix, "_", formatC(seq_len(n), width = nchar(n), flag = "0"))
}

hash_names <- function(column, method, size, output) {
  paste0(column, "_", hash_labels(method, size, output))
}

# Scales a gray matrix of unit-range doubles to `h` x `w` by area averaging.
hash_resize <- function(gray, h, w) {
  x <- array(gray, dim = c(nrow(gray), ncol(gray), 1L))
  out <- scale_pixels(x, h, w, interpolation = "area", antialias = TRUE)
  matrix(out, nrow = h, ncol = w)
}

# Bits of a logical matrix, by row.
hash_bits <- function(m) {
  as.integer(t(m))
}

# 1 where the mean of the `size` x `size` thumbnail is exceeded.
hash_average <- function(gray, size) {
  m <- hash_resize(gray, size, size)
  hash_bits(m > mean(m) + hash_eps)
}

# 1 where a pixel of the `size` x `(size + 1)` thumbnail is brighter than its
# left neighbor, so each row gives `size` bits.
hash_difference <- function(gray, size) {
  m <- hash_resize(gray, size, size + 1L)
  hash_bits(m[, -1L, drop = FALSE] > m[, -(size + 1L), drop = FALSE] + hash_eps)
}

# The unnormalized DCT-II basis, `n` x `n`.
hash_dct_basis <- function(n) {
  k <- seq_len(n) - 1L
  cos(outer(k, k, \(k, i) pi * (2 * i + 1) * k / (2 * n)))
}

# The lowest `size` x `size` frequencies of the DCT of a `4 * size` thumbnail. A
# bit is 1 where a coefficient exceeds the median of all of them except the
# first one (the DC term, the mean brightness), which would otherwise dominate.
# The DC term itself gets a bit as well.
hash_perceptual <- function(gray, size) {
  n <- 4L * size
  m <- hash_resize(gray, n, n)
  basis <- hash_dct_basis(n)[seq_len(size), , drop = FALSE]
  coefs <- basis %*% m %*% t(basis)
  hash_bits(coefs > stats::median(coefs[-1L]) + hash_eps)
}

# The low-low band of one level of the Haar transform: the mean of each 2 x 2
# block.
hash_haar_ll <- function(m) {
  odd_r <- seq(1L, nrow(m), by = 2L)
  odd_c <- seq(1L, ncol(m), by = 2L)
  (m[odd_r, odd_c, drop = FALSE] +
    m[odd_r + 1L, odd_c, drop = FALSE] +
    m[odd_r, odd_c + 1L, drop = FALSE] +
    m[odd_r + 1L, odd_c + 1L, drop = FALSE]) /
    4
}

# 1 where the low-low band of the Haar transform exceeds its median. The
# thumbnail is `2^hash_haar_levels` times `size` wide, so the band is `size` x
# `size` after that many levels.
hash_wavelet <- function(gray, size) {
  n <- size * 2L^hash_haar_levels
  m <- hash_resize(gray, n, n)
  for (level in seq_len(hash_haar_levels)) {
    m <- hash_haar_ll(m)
  }
  hash_bits(m > stats::median(m) + hash_eps)
}

# The hash of a gray matrix, `size^2` bits.
hash_compute <- function(gray, method, size) {
  switch(
    method,
    average = hash_average(gray, size),
    difference = hash_difference(gray, size),
    perceptual = hash_perceptual(gray, size),
    wavelet = hash_wavelet(gray, size)
  )
}

# The hash of one image of pixels coerced to the contract. Color is converted to
# gray with the Rec. 709 luma weights, as the contract does. The result is the
# bits, or the string of them.
hash_one <- function(px, method, size, output) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  bits <- hash_compute(gray, method, size)
  if (identical(output, "string")) {
    return(paste(bits, collapse = ""))
  }
  bits
}

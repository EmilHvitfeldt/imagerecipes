fft_types <- c("radial", "coefficients")

fft_n_features <- function(type, bins, size) {
  if (type == "radial") bins else size^2 - 1L
}

fft_labels <- function(type, bins, size) {
  if (type == "radial") {
    return(numbered_labels("fft_radial_", as.integer(bins)))
  }
  size <- as.integer(size)
  freqs <- expand.grid(u = seq_len(size) - 1L, v = seq_len(size) - 1L)
  freqs <- freqs[-1, ]
  width <- nchar(size - 1L)
  paste0(
    "fft_coef_",
    formatC(freqs$u, width = width, flag = "0"),
    "_",
    formatC(freqs$v, width = width, flag = "0")
  )
}

fft_names <- function(column, type, bins, size) {
  paste0(column, "_", fft_labels(type, bins, size))
}

fft_frequencies <- function(n) {
  k <- seq_len(n) - 1L
  ifelse(k <= n %/% 2, k, k - n) / n
}

fft_radial <- function(power, bins) {
  fy <- fft_frequencies(nrow(power))
  fx <- fft_frequencies(ncol(power))
  radius <- sqrt(outer(fy^2, fx^2, "+")) / 0.5
  band <- pmin(floor(radius * bins + 1e-9) + 1L, bins)
  counts <- tabulate(band, nbins = bins)
  sums <- vapply(seq_len(bins), \(b) sum(power[band == b]), numeric(1))
  res <- sums / counts
  res[counts == 0L] <- NA_real_
  res
}

fft_coefficients <- function(magnitude, size) {
  out <- matrix(NA_real_, size, size)
  rows <- seq_len(size)
  rows <- rows[rows - 1L <= nrow(magnitude) %/% 2]
  cols <- seq_len(size)
  cols <- cols[cols - 1L <= ncol(magnitude) %/% 2]
  out[rows, cols] <- magnitude[rows, cols]
  as.vector(out)[-1]
}

fft_gray <- function(gray, type = "radial", bins = 8, size = 4, log = TRUE) {
  na <- rep(NA_real_, fft_n_features(type, bins, size))
  if (anyNA(gray)) {
    return(na)
  }
  gray <- gray * 255
  spectrum <- stats::fft(gray - mean(gray)) / length(gray)
  values <- if (type == "radial") {
    fft_radial(Mod(spectrum)^2, bins)
  } else {
    fft_coefficients(Mod(spectrum), size)
  }
  if (log) log1p(values) else values
}

fft_pixels <- function(px, type, bins, size, log) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  fft_gray(gray, type, bins, size, log)
}

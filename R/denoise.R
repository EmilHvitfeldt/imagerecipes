denoise_methods <- c("gaussian", "median", "bilateral")

shift_index <- function(n, offset) {
  pmin(pmax(seq_len(n) + offset, 1L), n)
}

shifted <- function(x, dy, dx) {
  d <- dim(x)
  x[shift_index(d[1], dy), shift_index(d[2], dx), , drop = FALSE]
}

gaussian_kernel <- function(radius, sigma) {
  offsets <- seq(-radius, radius)
  w <- exp(-offsets^2 / (2 * sigma^2))
  list(offsets = offsets, weights = w / sum(w))
}

gaussian_smooth <- function(x, radius, sigma) {
  kernel <- gaussian_kernel(radius, sigma)
  rows <- x * 0
  for (i in seq_along(kernel$offsets)) {
    rows <- rows + kernel$weights[i] * shifted(x, kernel$offsets[i], 0L)
  }
  out <- rows * 0
  for (i in seq_along(kernel$offsets)) {
    out <- out + kernel$weights[i] * shifted(rows, 0L, kernel$offsets[i])
  }
  out
}

window_offsets <- function(radius) {
  offsets <- seq(-radius, radius)
  expand.grid(dy = offsets, dx = offsets)
}

median_smooth <- function(x, radius) {
  d <- dim(x)
  offsets <- window_offsets(radius)
  k <- nrow(offsets)
  n <- d[1] * d[2]
  out <- x * 0
  group <- rep(seq_len(n), times = k)
  mid <- (k + 1L) %/% 2L
  rows <- (seq_len(n) - 1L) * k
  for (ch in seq_len(d[3])) {
    values <- unlist(
      lapply(seq_len(k), \(i) {
        as.vector(shifted(x[,, ch, drop = FALSE], offsets$dy[i], offsets$dx[i]))
      }),
      use.names = FALSE
    )
    sorted <- values[order(group, values, method = "radix")]
    if (k %% 2L == 1L) {
      res <- sorted[rows + mid]
    } else {
      res <- (sorted[rows + mid] + sorted[rows + mid + 1L]) / 2
    }
    out[,, ch] <- res
  }
  out
}

bilateral_smooth <- function(x, radius, sigma, sigma_color) {
  offsets <- window_offsets(radius)
  num <- x * 0
  den <- x[,, 1, drop = FALSE] * 0
  for (i in seq_len(nrow(offsets))) {
    dy <- offsets$dy[i]
    dx <- offsets$dx[i]
    s <- shifted(x, dy, dx)
    color_dist <- rowSums((s - x)^2, dims = 2L)
    w <- exp(
      -(dy^2 + dx^2) / (2 * sigma^2) - color_dist / (2 * sigma_color^2)
    )
    w <- array(w, dim = dim(den))
    num <- num + s * rep(w, dim(x)[3])
    den <- den + w
  }
  num / rep(den, dim(x)[3])
}

denoise_one <- function(
  px,
  method,
  radius,
  sigma,
  sigma_color,
  background
) {
  out <- pixels_as_double(px)
  if (dim(out)[3] %in% c(2L, 4L)) {
    out <- composite_alpha(out, background)
  }
  if (is.na(sigma)) {
    sigma <- radius / 2
  }
  out <- switch(
    method,
    gaussian = gaussian_smooth(out, radius, sigma),
    median = median_smooth(out, radius),
    bilateral = bilateral_smooth(out, radius, sigma, sigma_color)
  )
  res <- pixels_from_double(out, like = px)
  attr(res, "path") <- attr(px, "path")
  res
}

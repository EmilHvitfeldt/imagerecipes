# The Gabor filter bank features of a gray image, with the filters designed as
# in Manjunath and Ma (1996), "Texture features for browsing and retrieval of
# image data", IEEE Transactions on Pattern Analysis and Machine Intelligence
# 18(8). The filtering is done in the frequency domain with `stats::fft()`. The
# functions work on a plain matrix so they can be tested without images.

gabor_statistics <- c("mean", "sd")

# Matches `statistics` against the statistics, keeping at least one, in the
# order of `gabor_statistics`.
match_gabor_statistics <- function(
  statistics,
  arg = rlang::caller_arg(statistics),
  call = rlang::caller_env()
) {
  if (length(statistics) == 0L) {
    cli::cli_abort(
      "{.arg {arg}} must have at least one statistic, not an empty vector.",
      call = call
    )
  }
  # `arg_match()` needs a symbol, so `statistics` is matched under its own name.
  statistics <- rlang::arg_match(
    statistics,
    values = gabor_statistics,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
  gabor_statistics[gabor_statistics %in% statistics]
}

# The feature labels, such as "gabor_s1_o1_mean", with scale 1 the lowest
# frequency. The scale and orientation are zero-padded to the width of their
# largest value, and the labels are ordered by scale, then orientation, then
# statistic.
gabor_labels <- function(scales, orientations, statistics) {
  s <- formatC(seq_len(scales), width = nchar(scales), flag = "0")
  o <- formatC(seq_len(orientations), width = nchar(orientations), flag = "0")
  grid <- expand.grid(
    stat = statistics,
    o = o,
    s = s,
    stringsAsFactors = FALSE
  )
  paste0("gabor_s", grid$s, "_o", grid$o, "_", grid$stat)
}

gabor_names <- function(column, scales, orientations, statistics) {
  paste0(column, "_", gabor_labels(scales, orientations, statistics))
}

gabor_nfeatures <- function(scales, orientations, statistics) {
  scales * orientations * length(statistics)
}

# The filters of the bank. A filter has the transfer function
#
#   G(u, v) = exp(-((u' - W)^2 / sigma_u^2 + v'^2 / sigma_v^2) / 2)
#
# with `(u', v')` the frequency `(u, v)` rotated by the angle of the filter, in
# cycles per pixel. It is centered at the frequency `W` along the angle and has
# a peak of 1. The center frequencies go from `min_frequency` to `max_frequency`
# in octave steps of a factor `a = (max / min)^(1 / (scales - 1))`, and the
# angles are `n * pi / orientations` for n from 0. The widths are those of
# Manjunath and Ma, chosen so that the half-peak contours of neighboring filters
# touch, in frequency
#
#   sigma_u = (a - 1) * max / ((a + 1) * sqrt(2 * log(2)))
#
# and in angle, where the contours of filters `pi / orientations` apart touch on
# the line half way between them,
#
#   sigma_v = tan(pi / (2 * orientations)) * sqrt(max^2 / (2 * log(2)) - sigma_u^2)
#
# for the filter with the highest frequency. The widths of the other scales are
# those of the highest scale times the ratio of their center frequencies. A bank
# of one scale has no neighbor in frequency, and uses a factor of 2.
#
# Returns the center frequencies and widths of the scales, lowest frequency
# first, and the angles.
gabor_design <- function(scales, orientations, min_frequency, max_frequency) {
  a <- if (scales > 1) {
    (max_frequency / min_frequency)^(1 / (scales - 1))
  } else {
    2
  }
  c2 <- 2 * log(2)
  sigma_u <- (a - 1) * max_frequency / ((a + 1) * sqrt(c2))
  sigma_v <- tan(pi / (2 * orientations)) *
    sqrt(max_frequency^2 / c2 - sigma_u^2)
  ratio <- a^-rev(seq_len(scales) - 1)
  list(
    center = max_frequency * ratio,
    sigma_u = sigma_u * ratio,
    sigma_v = sigma_v * ratio,
    theta = pi * (seq_len(orientations) - 1) / orientations
  )
}

# The transfer function of a filter at the frequencies `u` (along the columns)
# and `v` (up the image), matrices of one size.
gabor_transfer <- function(u, v, center, sigma_u, sigma_v, theta) {
  along <- u * cos(theta) + v * sin(theta)
  across <- -u * sin(theta) + v * cos(theta)
  exp(-0.5 * ((along - center) / sigma_u)^2 - 0.5 * (across / sigma_v)^2)
}

# The frequencies of the `n` points of a discrete Fourier transform, in cycles
# per pixel, in the order `stats::fft()` gives them.
gabor_frequencies <- function(n) {
  k <- seq_len(n) - 1L
  ifelse(k <= n %/% 2L, k, k - n) / n
}

# The index, from 1, of the pixel that position `k` falls on when an axis of `n`
# pixels is mirrored at its ends, without repeating the end pixels. Positions
# 1 to `n` map to themselves.
gabor_mirror <- function(k, n) {
  if (n == 1L) {
    return(rep(1L, length(k)))
  }
  m <- (k - 1L) %% (2L * (n - 1L))
  as.integer(ifelse(m >= n, 2L * (n - 1L) - m, m) + 1L)
}

# The smallest size of at least `n` whose only prime factors are 2, 3 and 5, as
# `stats::fft()` is slow for sizes with large prime factors.
gabor_fft_size <- function(n) {
  repeat {
    m <- n
    for (p in c(2L, 3L, 5L)) {
      while (m %% p == 0L) {
        m <- m %/% p
      }
    }
    if (m == 1L) {
      return(as.integer(n))
    }
    n <- n + 1L
  }
}

# Applies `f` to the magnitude of the response of every filter, a matrix of the
# size of `gray`, and returns the results in a list ordered by scale and then
# orientation. The response is that of the filter to the image with its mean
# removed, so a constant image gives 0. The image is mirrored at its edges for
# about three widths of the widest filter in space, so the filtering does not
# wrap around, and the response is cropped back to the image.
gabor_apply <- function(gray, design, f) {
  h <- nrow(gray)
  w <- ncol(gray)
  pad <- as.integer(ceiling(3 / (2 * pi * min(design$sigma_u))))
  nr <- gabor_fft_size(h + 2L * pad)
  nc <- gabor_fft_size(w + 2L * pad)
  before_r <- (nr - h) %/% 2L
  before_c <- (nc - w) %/% 2L
  rows <- gabor_mirror(seq_len(nr) - before_r, h)
  cols <- gabor_mirror(seq_len(nc) - before_c, w)
  spectrum <- stats::fft((gray - mean(gray))[rows, cols])
  u <- matrix(gabor_frequencies(nc), nr, nc, byrow = TRUE)
  v <- -matrix(gabor_frequencies(nr), nr, nc)
  keep_r <- before_r + seq_len(h)
  keep_c <- before_c + seq_len(w)
  out <- vector("list", length(design$center) * length(design$theta))
  i <- 0L
  for (s in seq_along(design$center)) {
    for (theta in design$theta) {
      g <- gabor_transfer(
        u,
        v,
        design$center[[s]],
        design$sigma_u[[s]],
        design$sigma_v[[s]],
        theta
      )
      response <- stats::fft(spectrum * g, inverse = TRUE) / (nr * nc)
      i <- i + 1L
      out[[i]] <- f(Mod(response[keep_r, keep_c]))
    }
  }
  out
}

# The magnitude of the response of every filter.
gabor_responses <- function(gray, design) {
  gabor_apply(gray, design, identity)
}

# The features of one gray image, a matrix: the `statistics` of the magnitude of
# the response of every filter, ordered by scale, orientation and statistic. An
# image with a missing pixel gives NA for every feature.
gabor_compute <- function(
  gray,
  scales = 4,
  orientations = 6,
  min_frequency = 0.05,
  max_frequency = 0.4,
  statistics = gabor_statistics
) {
  n <- gabor_nfeatures(scales, orientations, statistics)
  if (anyNA(gray)) {
    return(rep(NA_real_, n))
  }
  design <- gabor_design(scales, orientations, min_frequency, max_frequency)
  values <- gabor_apply(gray, design, \(magnitude) {
    c(
      if ("mean" %in% statistics) mean(magnitude),
      if ("sd" %in% statistics) stats::sd(magnitude)
    )
  })
  as.numeric(unlist(values))
}

# The features of one image of pixels coerced to the contract. Color is
# converted to gray with the Rec. 709 luma weights, as the contract does.
gabor_one <- function(
  px,
  scales,
  orientations,
  min_frequency,
  max_frequency,
  statistics
) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  gabor_compute(
    gray,
    scales,
    orientations,
    min_frequency,
    max_frequency,
    statistics
  )
}

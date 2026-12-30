gabor_statistics <- c("mean", "sd")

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
  statistics <- rlang::arg_match(
    statistics,
    values = gabor_statistics,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
  gabor_statistics[gabor_statistics %in% statistics]
}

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

gabor_filter_params <- function(
  scales,
  orientations,
  min_frequency,
  max_frequency
) {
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

gabor_transfer <- function(u, v, center, sigma_u, sigma_v, theta) {
  along <- u * cos(theta) + v * sin(theta)
  across <- -u * sin(theta) + v * cos(theta)
  exp(-0.5 * ((along - center) / sigma_u)^2 - 0.5 * (across / sigma_v)^2)
}

gabor_frequencies <- function(n) {
  k <- seq_len(n) - 1L
  ifelse(k <= n %/% 2L, k, k - n) / n
}

gabor_mirror <- function(k, n) {
  if (n == 1L) {
    return(rep(1L, length(k)))
  }
  m <- (k - 1L) %% (2L * (n - 1L))
  as.integer(ifelse(m >= n, 2L * (n - 1L) - m, m) + 1L)
}

gabor_fast_fft_size <- function(n) {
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

gabor_map_responses <- function(gray, design, f) {
  h <- nrow(gray)
  w <- ncol(gray)
  pad <- as.integer(ceiling(3 / (2 * pi * min(design$sigma_u))))
  nr <- gabor_fast_fft_size(h + 2L * pad)
  nc <- gabor_fast_fft_size(w + 2L * pad)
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

gabor_responses <- function(gray, design) {
  gabor_map_responses(gray, design, identity)
}

gabor_gray <- function(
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
  design <- gabor_filter_params(
    scales,
    orientations,
    min_frequency,
    max_frequency
  )
  values <- gabor_map_responses(gray, design, \(magnitude) {
    c(
      if ("mean" %in% statistics) mean(magnitude),
      if ("sd" %in% statistics) stats::sd(magnitude)
    )
  })
  as.numeric(unlist(values))
}

gabor_pixels <- function(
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
  gabor_gray(
    gray,
    scales,
    orientations,
    min_frequency,
    max_frequency,
    statistics
  )
}

edge_statistics <- c("mean", "sd", "max", "median", "q90", "density")

edge_methods <- c("sobel", "canny")

sobel_max_response <- sqrt(20)

canny_low_ratio <- 0.4

match_edge_statistics <- function(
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
    values = edge_statistics,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
  edge_statistics[edge_statistics %in% statistics]
}

edge_labels <- function(statistics) {
  paste0("edges_", statistics)
}

edge_names <- function(column, statistics) {
  paste0(column, "_", edge_labels(statistics))
}

edge_statistics_known <- function(statistics) {
  is.character(statistics) && all(statistics %in% edge_statistics)
}

pixels_gray_matrix <- function(px) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
}

sobel_magnitude <- function(gray) {
  h <- nrow(gray)
  w <- ncol(gray)
  rows <- c(1L, seq_len(h), h)
  cols <- c(1L, seq_len(w), w)
  p <- gray[rows, cols, drop = FALSE]
  up <- seq_len(h)
  mid <- up + 1L
  down <- up + 2L
  left <- seq_len(w)
  center <- left + 1L
  right <- left + 2L
  gx <- (p[up, right] + 2 * p[mid, right] + p[down, right]) -
    (p[up, left] + 2 * p[mid, left] + p[down, left])
  gy <- (p[down, left] + 2 * p[down, center] + p[down, right]) -
    (p[up, left] + 2 * p[up, center] + p[up, right])
  matrix(sqrt(gx^2 + gy^2) / sobel_max_response, nrow = h, ncol = w)
}

canny_map <- function(gray, threshold) {
  if (max(gray) == min(gray)) {
    return(matrix(FALSE, nrow = nrow(gray), ncol = ncol(gray)))
  }
  high <- 100 * threshold
  low <- canny_low_ratio * high
  geometry <- sprintf("0x1+%.6f%%+%.6f%%", low, high)
  img <- magick::image_read(array(gray, dim = c(dim(gray), 1L)))
  edges <- magick::image_canny(img, geometry)
  px <- magick_to_pixels(edges)
  matrix(as.integer(px[,, 1]) > 0L, nrow = nrow(gray), ncol = ncol(gray))
}

edges_gray <- function(gray, method, threshold, statistics) {
  n <- length(statistics)
  if (anyNA(gray)) {
    return(rep(NA_real_, n))
  }
  magnitude <- NULL
  if (!identical(statistics, "density") || method == "sobel") {
    magnitude <- as.numeric(sobel_magnitude(gray))
  }
  vapply(
    statistics,
    \(s) {
      switch(
        s,
        mean = mean(magnitude),
        sd = stats::sd(magnitude),
        max = max(magnitude),
        median = stats::median(magnitude),
        q90 = unname(stats::quantile(magnitude, 0.9)),
        density = if (method == "canny") {
          mean(canny_map(gray, threshold))
        } else {
          mean(magnitude >= threshold)
        }
      )
    },
    numeric(1),
    USE.NAMES = FALSE
  )
}

edges_pixels <- function(px, method, threshold, statistics) {
  edges_gray(pixels_gray_matrix(px), method, threshold, statistics)
}

edge_map_pixels <- function(px, method, threshold) {
  gray <- pixels_gray_matrix(px)
  if (anyNA(gray)) {
    return(NULL)
  }
  m <- if (method == "canny") {
    canny_map(gray, threshold) * 1
  } else {
    sobel_magnitude(gray)
  }
  out <- array(
    as.raw(round(pmin(pmax(m, 0), 1) * 255)),
    dim = c(nrow(m), ncol(m), 1L)
  )
  attr(out, "path") <- attr(px, "path")
  out
}

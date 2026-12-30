glcm_features <- c(
  "contrast",
  "dissimilarity",
  "homogeneity",
  "asm",
  "energy",
  "correlation",
  "entropy"
)

match_glcm_features <- function(
  features,
  arg = rlang::caller_arg(features),
  call = rlang::caller_env()
) {
  if (length(features) == 0L) {
    cli::cli_abort(
      "{.arg {arg}} must have at least one feature, not an empty vector.",
      call = call
    )
  }
  features <- rlang::arg_match(
    features,
    values = glcm_features,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
  glcm_features[glcm_features %in% features]
}

glcm_names <- function(column, features) {
  paste0(column, "_glcm_", features)
}

glcm_offsets <- list(c(0L, 1L), c(-1L, 1L), c(-1L, 0L), c(-1L, -1L))

glcm_quantize <- function(gray, levels) {
  q <- pmin(pmax(floor(gray * levels + 1e-9), 0), levels - 1)
  storage.mode(q) <- "integer"
  q
}

glcm_matrix <- function(q, levels, distance, offset) {
  h <- nrow(q)
  w <- ncol(q)
  dr <- offset[[1]] * distance
  dc <- offset[[2]] * distance
  rows <- seq_len(h)
  cols <- seq_len(w)
  rows <- rows[rows + dr >= 1L & rows + dr <= h]
  cols <- cols[cols + dc >= 1L & cols + dc <= w]
  if (length(rows) == 0L || length(cols) == 0L) {
    return(NULL)
  }
  from <- as.vector(q[rows, cols])
  to <- as.vector(q[rows + dr, cols + dc])
  counts <- tabulate(from * levels + to + 1L, nbins = levels^2)
  p <- matrix(counts, nrow = levels, ncol = levels, byrow = TRUE)
  p <- p + t(p)
  p / sum(p)
}

glcm_feature_values <- function(p, features) {
  i <- row(p) - 1
  j <- col(p) - 1
  d <- i - j
  values <- purrr::map_dbl(features, \(f) {
    switch(
      f,
      contrast = sum(p * d^2),
      dissimilarity = sum(p * abs(d)),
      homogeneity = sum(p / (1 + d^2)),
      asm = sum(p^2),
      energy = sqrt(sum(p^2)),
      correlation = glcm_correlation(p, i, j),
      entropy = {
        nz <- p[p > 0]
        -sum(nz * log2(nz))
      }
    )
  })
  values
}

glcm_correlation <- function(p, i, j) {
  mean_i <- sum(i * p)
  mean_j <- sum(j * p)
  sd_i <- sqrt(sum(p * (i - mean_i)^2))
  sd_j <- sqrt(sum(p * (j - mean_j)^2))
  small <- 1e-15
  if (sd_i < small && sd_j < small) {
    return(1)
  }
  if (sd_i < small || sd_j < small) {
    return(0)
  }
  sum(p * (i - mean_i) * (j - mean_j)) / (sd_i * sd_j)
}

glcm_gray <- function(
  gray,
  levels = 16,
  distance = 1,
  features = glcm_features
) {
  na <- rep(NA_real_, length(features))
  if (anyNA(gray)) {
    return(na)
  }
  q <- glcm_quantize(gray, levels)
  per_angle <- purrr::map(glcm_offsets, \(offset) {
    p <- glcm_matrix(q, levels, distance, offset)
    if (!is.null(p)) glcm_feature_values(p, features)
  })
  per_angle <- purrr::compact(per_angle)
  if (length(per_angle) == 0L) {
    return(na)
  }
  rowMeans(matrix(unlist(per_angle), nrow = length(features)))
}

glcm_pixels <- function(px, levels, distance, features) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  glcm_gray(gray, levels, distance, features)
}

# The gray-level co-occurrence matrix features of a gray image, after Haralick,
# Shanmugam and Dinstein (1973). The functions work on a plain matrix so they
# can be tested without images.

glcm_features <- c(
  "contrast",
  "dissimilarity",
  "homogeneity",
  "asm",
  "energy",
  "correlation",
  "entropy"
)

# Matches `features` against the features, keeping at least one, in the order of
# `glcm_features`.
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
  # `arg_match()` needs a symbol, so `features` is matched under its own name.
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

# The offsets (rows, columns) of the four angles 0, 45, 90 and 135 degrees at a
# distance of one pixel. Rows count down the image, so 45 degrees goes up and to
# the right. The matrix is made symmetric, so the sign of an offset does not
# matter.
glcm_offsets <- list(c(0L, 1L), c(-1L, 1L), c(-1L, 0L), c(-1L, -1L))

# The gray values (0 to 1) as integer levels 0 to `levels - 1`. The last level
# includes 1, values outside 0 to 1 go in the first or last level, and the small
# offset keeps values on a level edge, such as 29 / 255 * 100, from falling into
# the lower level through floating point error.
glcm_quantize <- function(gray, levels) {
  q <- pmin(pmax(floor(gray * levels + 1e-9), 0), levels - 1)
  storage.mode(q) <- "integer"
  q
}

# The symmetric, normalized co-occurrence matrix of the quantized image `q` for
# the offset `offset * distance`, a `levels x levels` matrix whose entries sum to
# 1. Row `i + 1` and column `j + 1` is the proportion of the pairs of pixels,
# both ways round, with levels `i` and `j`. NULL when no pair of pixels fits in
# the image.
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

# The `features` of a co-occurrence matrix `p`, in the order of `features`.
#
# * contrast, `sum(p * (i - j)^2)`
# * dissimilarity, `sum(p * abs(i - j))`
# * homogeneity, `sum(p / (1 + (i - j)^2))`
# * asm, the angular second moment `sum(p^2)`, and energy, its square root
# * correlation, `sum(p * (i - mean_i) * (j - mean_j)) / (sd_i * sd_j)`, which is
#   1 when neither index varies, as for a constant image
# * entropy, `-sum(p * log2(p))` in bits
glcm_props <- function(p, features) {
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

# The features of one gray image, a matrix with values from 0 to 1: the features
# of the co-occurrence matrices of the four angles, averaged. An angle without
# any pair of pixels at `distance` is left out of the average, and an image
# without a pair for any angle, and an image with a missing pixel, give NA for
# every feature.
glcm_compute <- function(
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
    if (!is.null(p)) glcm_props(p, features)
  })
  per_angle <- purrr::compact(per_angle)
  if (length(per_angle) == 0L) {
    return(na)
  }
  rowMeans(matrix(unlist(per_angle), nrow = length(features)))
}

# The features of one image of pixels coerced to the contract. Color is
# converted to gray with the Rec. 709 luma weights, as the contract does.
glcm_one <- function(px, levels, distance, features) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  glcm_compute(gray, levels, distance, features)
}

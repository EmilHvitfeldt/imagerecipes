contrast_methods <- c("equalize", "clahe", "gamma")

contrast_levels <- 256L

quantize_levels <- function(l) {
  idx <- as.integer(round(pmin(pmax(l, 0), 1) * (contrast_levels - 1L))) + 1L
  dim(idx) <- dim(l)
  idx
}

equalize_lightness <- function(l) {
  idx <- quantize_levels(l)
  counts <- tabulate(idx, contrast_levels)
  cdf <- cumsum(counts)
  cdf_min <- cdf[which(counts > 0L)[1]]
  n <- length(idx)
  if (n == cdf_min) {
    return(l)
  }
  lut <- (cdf - cdf_min) / (n - cdf_min)
  array(lut[idx], dim = dim(l))
}

gamma_lightness <- function(l, gamma) {
  pmin(pmax(l, 0), 1)^gamma
}

tile_bounds <- function(n, tiles) {
  edges <- floor(seq(0, n, length.out = tiles + 1L))
  list(from = edges[-length(edges)] + 1L, to = edges[-1L])
}

clahe_lut <- function(idx, clip_limit) {
  counts <- tabulate(idx, contrast_levels)
  clip <- max(clip_limit * length(idx) / contrast_levels, 1)
  excess <- sum(pmax(counts - clip, 0))
  counts <- pmin(counts, clip) + excess / contrast_levels
  cumsum(counts) / sum(counts)
}

tile_weights <- function(n, tiles) {
  pos <- (seq_len(n) - 0.5) / (n / tiles) + 0.5
  lo <- floor(pos)
  w <- pos - lo
  hi <- pmin(lo + 1L, tiles)
  lo <- pmax(lo, 1L)
  list(lo = lo, hi = hi, w = w)
}

clahe_lightness <- function(l, clip_limit, tiles) {
  d <- dim(l)
  tiles_y <- min(tiles, d[1])
  tiles_x <- min(tiles, d[2])
  idx <- quantize_levels(l)
  rows <- tile_bounds(d[1], tiles_y)
  cols <- tile_bounds(d[2], tiles_x)
  luts <- array(0, dim = c(tiles_y, tiles_x, contrast_levels))
  for (i in seq_len(tiles_y)) {
    for (j in seq_len(tiles_x)) {
      block <- idx[rows$from[i]:rows$to[i], cols$from[j]:cols$to[j]]
      luts[i, j, ] <- clahe_lut(block, clip_limit)
    }
  }
  wy <- tile_weights(d[1], tiles_y)
  wx <- tile_weights(d[2], tiles_x)
  lookup <- function(ty, tx) {
    ty <- matrix(ty, nrow = d[1], ncol = d[2])
    tx <- matrix(tx, nrow = d[1], ncol = d[2], byrow = TRUE)
    luts[cbind(as.vector(ty), as.vector(tx), as.vector(idx))]
  }
  v00 <- lookup(wy$lo, wx$lo)
  v01 <- lookup(wy$lo, wx$hi)
  v10 <- lookup(wy$hi, wx$lo)
  v11 <- lookup(wy$hi, wx$hi)
  wxm <- matrix(wx$w, nrow = d[1], ncol = d[2], byrow = TRUE)
  wym <- matrix(wy$w, nrow = d[1], ncol = d[2])
  out <- (1 - wym) *
    ((1 - wxm) * v00 + wxm * v01) +
    wym * ((1 - wxm) * v10 + wxm * v11)
  array(out, dim = d)
}

contrast_one <- function(px, method, gamma, clip_limit, tiles, background) {
  f <- switch(
    method,
    equalize = equalize_lightness,
    clahe = \(l) clahe_lightness(l, clip_limit, tiles),
    gamma = \(l) gamma_lightness(l, gamma)
  )
  out <- map_lightness(pixels_as_double(px), f, background)
  res <- pixels_from_double(out, like = px)
  attr(res, "path") <- attr(px, "path")
  res
}

check_positive_number <- function(
  x,
  allow_null = FALSE,
  arg = rlang::caller_arg(x),
  call = rlang::caller_env()
) {
  check_number_decimal(
    x,
    min = 0,
    allow_infinite = FALSE,
    allow_null = allow_null,
    arg = arg,
    call = call
  )
  if (!is.null(x) && x == 0) {
    cli::cli_abort("{.arg {arg}} must be greater than 0.", call = call)
  }
  invisible(x)
}

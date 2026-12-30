hog_norms <- c("L2-Hys", "L2", "L1")

hog_norm_epsilon <- 1e-5

hog_layout <- function(width, height, cell_size, block_size) {
  cells <- c(x = width %/% cell_size, y = height %/% cell_size)
  list(cells = cells, blocks = pmax(cells - block_size + 1L, 0L))
}

hog_max_nfeatures <- 1e7

hog_nfeatures <- function(width, height, cell_size, block_size, orientations) {
  layout <- hog_layout(width, height, cell_size, block_size)
  as.numeric(prod(as.numeric(layout$blocks))) * block_size^2 * orientations
}

hog_nfeatures_contract <- function(contract, step) {
  size <- contract$size
  if (is.null(size)) {
    return(0)
  }
  hog_nfeatures(
    size[2],
    size[1],
    step$cell_size,
    step$block_size,
    step$orientations
  )
}

hog_labels <- function(n) {
  numbered_labels("hog_", n)
}

hog_names <- function(column, n) {
  paste0(column, "_", hog_labels(n))
}

hog_gradients <- function(gray) {
  h <- nrow(gray)
  w <- ncol(gray)
  gx <- matrix(0, h, w)
  gy <- matrix(0, h, w)
  if (w > 2L) {
    gx[, 2:(w - 1L)] <- gray[, 3:w] - gray[, 1:(w - 2L)]
  }
  if (h > 2L) {
    gy[2:(h - 1L), ] <- gray[3:h, ] - gray[1:(h - 2L), ]
  }
  list(gx = gx, gy = gy)
}

hog_cells <- function(gray, cell_size, orientations, signed) {
  grad <- hog_gradients(gray)
  magnitude <- sqrt(grad$gx^2 + grad$gy^2)
  range <- if (signed) 360 else 180
  angle <- (atan2(grad$gy, grad$gx) * 180 / pi) %% range
  width <- range / orientations
  pos <- angle / width - 0.5
  lo <- floor(pos)
  frac <- pos - lo
  bin_lo <- lo %% orientations
  bin_hi <- (lo + 1) %% orientations

  nx <- ncol(gray) %/% cell_size
  ny <- nrow(gray) %/% cell_size
  cell_row <- (row(gray) - 1L) %/% cell_size
  cell_col <- (col(gray) - 1L) %/% cell_size
  inside <- cell_row < ny & cell_col < nx
  cell <- orientations * cell_col + orientations * nx * cell_row
  index <- c(
    (cell + bin_lo + 1)[inside],
    (cell + bin_hi + 1)[inside]
  )
  votes <- c(
    (magnitude * (1 - frac))[inside],
    (magnitude * frac)[inside]
  )
  total <- numeric(orientations * nx * ny)
  sums <- rowsum(votes, index, reorder = FALSE)
  total[as.integer(rownames(sums))] <- sums[, 1]
  array(total, dim = c(orientations, nx, ny))
}

hog_blocks <- function(cells, block_size) {
  d <- dim(cells)
  n <- d[1]
  nx <- d[2]
  ny <- d[3]
  nbx <- nx - block_size + 1L
  nby <- ny - block_size + 1L
  starts <- expand.grid(bx = seq_len(nbx), by = seq_len(nby))
  inner <- expand.grid(
    o = seq_len(n),
    c = seq_len(block_size),
    r = seq_len(block_size)
  )
  start <- n * (starts$bx - 1L) + n * nx * (starts$by - 1L)
  offset <- (inner$o - 1L) + n * (inner$c - 1L) + n * nx * (inner$r - 1L)
  matrix(cells[as.vector(outer(start, offset, "+")) + 1L], nrow = nbx * nby)
}

hog_normalize <- function(blocks, norm) {
  l2 <- \(m) m / sqrt(rowSums(m^2) + hog_norm_epsilon^2)
  switch(
    norm,
    "L2" = l2(blocks),
    "L2-Hys" = l2(pmin(l2(blocks), 0.2)),
    "L1" = blocks / (rowSums(abs(blocks)) + hog_norm_epsilon)
  )
}

hog_gray <- function(
  gray,
  cell_size = 8,
  block_size = 2,
  orientations = 9,
  norm = "L2-Hys",
  signed = FALSE
) {
  if (anyNA(gray)) {
    n <- hog_nfeatures(
      ncol(gray),
      nrow(gray),
      cell_size,
      block_size,
      orientations
    )
    return(rep(NA_real_, n))
  }
  cells <- hog_cells(gray, cell_size, orientations, signed)
  blocks <- hog_blocks(cells, block_size)
  as.vector(t(hog_normalize(blocks, norm)))
}

hog_pixels <- function(px, cell_size, block_size, orientations, norm, signed) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  hog_gray(gray, cell_size, block_size, orientations, norm, signed)
}

# The histogram of oriented gradients of a gray image, after Dalal and Triggs
# (2005). The functions work on a plain matrix so they can be tested without
# images.

hog_norms <- c("L2-Hys", "L2", "L1")

# Keeps a block without gradients at 0 instead of dividing by 0. As in
# scikit-image, the L2 norms add it as `hog_eps^2` under the square root and the
# L1 norm adds it to the sum.
hog_eps <- 1e-5

# The number of cells and blocks of a window `width` by `height` pixels.
hog_layout <- function(width, height, cell_size, block_size) {
  cells <- c(x = width %/% cell_size, y = height %/% cell_size)
  list(cells = cells, blocks = pmax(cells - block_size + 1L, 0L))
}

# The most features one image may have, to fail early instead of running out of
# memory.
hog_max_ncols <- 1e7

# The number of features of a window, `blocks_x * blocks_y * block_size^2 *
# orientations`. It is a double, since it can be larger than the largest
# integer.
hog_ncols <- function(width, height, cell_size, block_size, orientations) {
  layout <- hog_layout(width, height, cell_size, block_size)
  as.numeric(prod(as.numeric(layout$blocks))) * block_size^2 * orientations
}

# The number of features for a contract. A contract without a size, learned
# from a column without readable images, has no features.
hog_ncols_contract <- function(contract, step) {
  size <- contract$size
  if (is.null(size)) {
    return(0)
  }
  hog_ncols(
    size[2],
    size[1],
    step$cell_size,
    step$block_size,
    step$orientations
  )
}

# The feature labels, such as "hog_0001" to "hog_3780".
hog_labels <- function(n) {
  if (n == 0) {
    return(character())
  }
  paste0(
    "hog_",
    formatC(
      seq_len(n),
      width = nchar(format(n, scientific = FALSE)),
      flag = "0"
    )
  )
}

hog_names <- function(column, n) {
  paste0(column, "_", hog_labels(n))
}

# Centered differences `[-1, 0, 1]` in x (along columns) and y (down rows). The
# first and last row and column have no neighbor on both sides and get a
# gradient of 0.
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

# The histograms of the cells as an array of `orientations x cells_x x cells_y`.
# Each pixel votes with its gradient magnitude, split between the two nearest
# bin centers in proportion to how close it is. There is no interpolation
# between neighboring cells.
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

# The blocks as a matrix with one row per block, ordered by block row and then
# block column. A row holds the cells of the block by cell row, then cell
# column, then orientation.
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
  l2 <- \(m) m / sqrt(rowSums(m^2) + hog_eps^2)
  switch(
    norm,
    "L2" = l2(blocks),
    "L2-Hys" = l2(pmin(l2(blocks), 0.2)),
    "L1" = blocks / (rowSums(abs(blocks)) + hog_eps)
  )
}

# The features of one gray image, a matrix with the height and width of the
# window. A window of 0 blocks gives no features, and a window with a missing
# pixel gives NA for every feature.
hog_compute <- function(
  gray,
  cell_size = 8,
  block_size = 2,
  orientations = 9,
  norm = "L2-Hys",
  signed = FALSE
) {
  if (anyNA(gray)) {
    n <- hog_ncols(ncol(gray), nrow(gray), cell_size, block_size, orientations)
    return(rep(NA_real_, n))
  }
  cells <- hog_cells(gray, cell_size, orientations, signed)
  blocks <- hog_blocks(cells, block_size)
  as.vector(t(hog_normalize(blocks, norm)))
}

# The features of one image of pixels coerced to the contract. Color is
# converted to gray with the Rec. 709 luma weights, as the contract does.
hog_one <- function(px, cell_size, block_size, orientations, norm, signed) {
  px <- pixels_as_double(px)
  if (dim(px)[3] != 1L) {
    px <- convert_channels(px, 1L, "white")
  }
  gray <- matrix(px, nrow = dim(px)[1], ncol = dim(px)[2])
  hog_compute(gray, cell_size, block_size, orientations, norm, signed)
}

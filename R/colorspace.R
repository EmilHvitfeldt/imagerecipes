srgb_to_linear <- function(x) {
  ifelse(x <= 0.04045, x / 12.92, ((x + 0.055) / 1.055)^2.4)
}

linear_to_srgb <- function(x) {
  x <- pmax(x, 0)
  ifelse(x <= 0.0031308, x * 12.92, 1.055 * x^(1 / 2.4) - 0.055)
}

srgb_to_xyz_matrix <- function() {
  matrix(
    c(
      0.4124564,
      0.3575761,
      0.1804375,
      0.2126729,
      0.7151522,
      0.0721750,
      0.0193339,
      0.1191920,
      0.9503041
    ),
    nrow = 3,
    byrow = TRUE
  )
}

d65_white <- function() {
  c(0.95047, 1, 1.08883)
}

rgb_to_lab <- function(px) {
  d <- dim(px)
  rgb <- srgb_to_linear(matrix(px, ncol = 3))
  xyz <- rgb %*% t(srgb_to_xyz_matrix())
  xyz <- sweep(xyz, 2, d65_white(), "/")
  eps <- 216 / 24389
  kappa <- 24389 / 27
  f <- ifelse(xyz > eps, xyz^(1 / 3), (kappa * xyz + 16) / 116)
  lab <- cbind(
    116 * f[, 2] - 16,
    500 * (f[, 1] - f[, 2]),
    200 * (f[, 2] - f[, 3])
  )
  array(lab, dim = d)
}

lab_to_rgb <- function(lab) {
  d <- dim(lab)
  m <- matrix(lab, ncol = 3)
  fy <- (m[, 1] + 16) / 116
  fx <- fy + m[, 2] / 500
  fz <- fy - m[, 3] / 200
  eps <- 216 / 24389
  kappa <- 24389 / 27
  inv <- function(f) ifelse(f^3 > eps, f^3, (116 * f - 16) / kappa)
  y <- ifelse(m[, 1] > kappa * eps, fy^3, m[, 1] / kappa)
  xyz <- cbind(inv(fx), y, inv(fz))
  xyz <- sweep(xyz, 2, d65_white(), "*")
  rgb <- xyz %*% t(solve(srgb_to_xyz_matrix()))
  rgb <- linear_to_srgb(pmin(pmax(rgb, 0), 1))
  array(pmin(pmax(rgb, 0), 1), dim = d)
}

map_lightness <- function(px, f, background = "white") {
  if (dim(px)[3] %in% c(2L, 4L)) {
    px <- composite_alpha(px, background)
  }
  d <- dim(px)
  if (d[3] == 1L) {
    return(array(f(px[,, 1]), dim = d))
  }
  lab <- rgb_to_lab(px)
  lab[,, 1] <- f(lab[,, 1] / 100) * 100
  lab_to_rgb(lab)
}

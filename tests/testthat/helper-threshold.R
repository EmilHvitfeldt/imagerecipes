gray_pixels <- function(m) {
  array(as.raw(round(m * 255)), dim = c(dim(m), 1L))
}

ramp_pixels <- function(height = 8, width = 16, channels = 1) {
  m <- matrix(seq(0, 1, length.out = width), height, width, byrow = TRUE)
  array(as.raw(round(rep(m, channels) * 255)), dim = c(height, width, channels))
}

two_level_pixels <- function(low = 0.2, high = 0.8, height = 8, width = 16) {
  m <- matrix(low, height, width)
  m[, (width / 2 + 1):width] <- high
  gray_pixels(m)
}

threshold_bake <- function(px, ...) {
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  res <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img, ...) |>
    prep() |>
    bake(new_data = NULL)
  vctrs::vec_data(res$img)[[1]]
}

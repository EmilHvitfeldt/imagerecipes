noisy_flat <- function(channels = 1, height = 24, width = 32, seed = 1) {
  withr::with_seed(seed, {
    m <- 0.5 + rnorm(height * width, 0, 0.05)
  })
  array(
    as.raw(round(pmin(pmax(rep(m, channels), 0), 1) * 255)),
    dim = c(height, width, channels)
  )
}

step_edge_image <- function(channels = 1, height = 16, width = 16) {
  m <- matrix(rep(c(0.2, 0.8), each = width / 2), height, width, byrow = TRUE)
  array(as.raw(round(rep(m, channels) * 255)), dim = c(height, width, channels))
}

denoise_bake <- function(px, ...) {
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  res <- recipe(y ~ img, data = dat) |>
    step_image_denoise(img, ...) |>
    prep() |>
    bake(new_data = NULL)
  vctrs::vec_data(res$img)[[1]]
}

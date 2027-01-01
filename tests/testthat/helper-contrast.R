low_contrast <- function(channels = 1, height = 24, width = 32) {
  m <- outer(
    seq(0.3, 0.5, length.out = height),
    seq(0.3, 0.5, length.out = width),
    "+"
  ) /
    1.4
  array(
    as.raw(round(rep(m, channels) * 255)),
    dim = c(height, width, channels)
  )
}

contrast_bake <- function(px, ...) {
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  res <- recipe(y ~ img, data = dat) |>
    step_image_contrast(img, ...) |>
    prep() |>
    bake(new_data = NULL)
  vctrs::vec_data(res$img)[[1]]
}

block_pixels <- function(
  value = 1,
  at = list(c(5, 5)),
  size = 9,
  channels = 1
) {
  m <- matrix(0, size, size)
  for (p in at) {
    m[p[1], p[2]] <- value
  }
  array(as.raw(round(rep(m, channels) * 255)), dim = c(size, size, channels))
}

morphology_bake <- function(px, ...) {
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  res <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img, ...) |>
    prep() |>
    bake(new_data = NULL)
  vctrs::vec_data(res$img)[[1]]
}

white_cells <- function(px) {
  which(matrix(as.integer(px[,, 1]) > 0L, nrow = dim(px)[1]), arr.ind = TRUE)
}

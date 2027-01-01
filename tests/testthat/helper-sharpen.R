sharpen_bake <- function(px, ...) {
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  res <- recipe(y ~ img, data = dat) |>
    step_image_sharpen(img, ...) |>
    prep() |>
    bake(new_data = NULL)
  vctrs::vec_data(res$img)[[1]]
}

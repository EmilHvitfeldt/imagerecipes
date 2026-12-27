# Recipes with several image steps, run through prep(), bake(), resampling and
# serialization.

make_image_recipe <- function(data) {
  recipe(y ~ path, data = data) |>
    step_image_read(path) |>
    step_image_resize(all_image(), width = 24, height = 16) |>
    step_image_normalize(all_image()) |>
    step_image_summary(all_image(), keep_original_cols = TRUE)
}

test_that("read, resize, normalize and summary run through prep and bake", {
  paths <- local_image_files(6)
  dat <- tibble::tibble(path = paths, y = seq_along(paths))
  broken <- local_broken_file()
  new <- tibble::tibble(path = c(paths[[1]], broken, NA), y = 1:3)

  prepped <- prep(make_image_recipe(dat))
  trained <- bake(prepped, new_data = NULL)
  baked <- bake(prepped, new_data = new)

  expect_s3_class(trained$path, "imagerecipes_image")
  expect_identical(nrow(baked), 3L)
  expect_identical(is.na(baked$path), c(FALSE, TRUE, TRUE))
  expect_identical(is.na(baked$path_r_mean), c(FALSE, TRUE, TRUE))
})

test_that("a path column that prep() turned into a factor is accepted", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  rec <- recipe(y ~ path, data = dat, strings_as_factors = TRUE) |>
    step_image_read(path)
  prepped <- prep(rec)

  expect_s3_class(bake(prepped, new_data = NULL)$path, "imagerecipes_image")
})

test_that("steps leave the column in the documented state", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)
  read <- recipe(y ~ path, data = dat) |> step_image_read(path)
  resized <- read |> step_image_resize(path, width = 8, height = 8)

  expect_identical(
    format(bake(prep(read), NULL)$path),
    paste0("ref: img0", 1:3, ".png")
  )
  expect_all_equal(format(bake(prep(resized), NULL)$path), "px: 8x8x3 u8")
})

test_that("extraction alone never materializes pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  prepped <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_summary(path, keep_original_cols = TRUE) |>
    prep()

  expect_identical(
    format(bake(prepped, NULL)$path),
    paste0("ref: img0", 1:3, ".png")
  )
})

test_that("prepped recipes survive saveRDS()", {
  paths <- local_image_files(4)
  dat <- tibble::tibble(path = paths, y = 1:4)
  prepped <- prep(make_image_recipe(dat))
  file <- withr::local_tempfile(fileext = ".rds")

  saveRDS(prepped, file)

  expect_identical(
    bake(readRDS(file), new_data = dat),
    bake(prepped, new_data = dat)
  )
})

test_that("recipes work inside rsample resamples", {
  skip_if_not_installed("rsample")
  paths <- local_image_files(4)
  dat <- tibble::tibble(path = rep(paths, 3), y = seq_len(12))

  for (split in rsample::vfold_cv(dat, v = 3)$splits) {
    prepped <- prep(make_image_recipe(rsample::analysis(split)))
    out <- bake(prepped, rsample::assessment(split))
    expect_identical(nrow(out), nrow(rsample::assessment(split)))
  }
})

test_that("missing images work with step_indicate_na() and step_naomit()", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = c(paths[1:2], NA, paths[3]), y = 1:4)

  indicated <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_indicate_na(all_image()) |>
    prep()
  omitted <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_naomit(all_image()) |>
    prep()

  expect_identical(bake(indicated, NULL)$na_ind_path, c(0L, 0L, 1L, 0L))
  expect_identical(nrow(bake(omitted, NULL)), 3L)
})

test_that("every example set runs through a recipe", {
  for (name in example_sets()) {
    dat <- image_example_data(name)
    out <- recipe(label ~ path, data = dat) |>
      step_image_read(path) |>
      step_image_resize(path, width = 8, height = 8) |>
      prep() |>
      bake(new_data = NULL)
    expect_identical(nrow(out), nrow(dat), label = name)
    expect_identical(sum(is.na(out$path)), 0L, label = name)
  }
})

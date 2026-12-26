test_that("all_image() selects image columns regardless of role", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(y = 1:2, path = paths, other = paths)

  res <- recipe(y ~ ., data = dat) |>
    update_role(other, new_role = "id") |>
    step_image_read(path, other) |>
    prep()

  expect_named(
    recipes_eval_select(
      rlang::quos(all_image()),
      bake(res, new_data = NULL),
      summary(res)
    ),
    c("path", "other")
  )
})

test_that("all_image_predictors() selects only predictor image columns", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(y = 1:2, path = paths, other = paths)

  res <- recipe(y ~ ., data = dat) |>
    update_role(other, new_role = "id") |>
    step_image_read(path, other) |>
    prep()

  expect_named(
    recipes_eval_select(
      rlang::quos(all_image_predictors()),
      bake(res, new_data = NULL),
      summary(res)
    ),
    "path"
  )
})

test_that("summary() of a prepped recipe types image columns as image", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(y = 1:2, path = paths)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep()

  info <- summary(res)

  expect_identical(info$type[info$variable == "path"], list("image"))
})

test_that("all_image_predictors() excludes non-image predictors", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(y = 1:2, x = c(0.5, 1), path = paths)

  res <- recipe(y ~ ., data = dat) |>
    step_image_read(path) |>
    prep()

  expect_named(
    recipes_eval_select(
      rlang::quos(all_image_predictors()),
      bake(res, new_data = NULL),
      summary(res)
    ),
    "path"
  )
})

test_that("selectors do not match other list-columns", {
  dat <- tibble::tibble(y = 1:3, x = list(1, 2, 3))

  expect_length(
    recipes_eval_select(
      rlang::quos(all_image()),
      dat,
      summary(recipe(y ~ x, data = dat))
    ),
    0
  )
})

test_that("the radial bands hold the power of a grating", {
  x <- matrix(sin(2 * pi * 4 * (0:31) / 32), 32, 32, byrow = TRUE)
  g <- (x + 1) / 2

  res <- fft_gray(g, "radial", 8, log = FALSE)

  expect_identical(which.max(res), 3L)
  expect_lt(max(res[-3]), 1e-12)
})

test_that("flips and transposes do not change the radial features", {
  g <- local_texture_matrix(24, 24)

  expect_equal(
    fft_gray(g, "radial", 6),
    fft_gray(t(g), "radial", 6),
    tolerance = 1e-12
  )
  expect_equal(
    fft_gray(g, "radial", 6),
    fft_gray(g[, ncol(g):1], "radial", 6),
    tolerance = 1e-12
  )
})

test_that("a constant image has no power", {
  g <- matrix(0.4, 8, 8)

  expect_identical(fft_gray(g, "radial", 4, log = FALSE), rep(0, 4))
  expect_identical(fft_gray(g, "coefficients", size = 3), rep(0, 8))
})

test_that("log applies log1p", {
  g <- local_texture_matrix(16, 16)

  expect_equal(
    fft_gray(g, "radial", 4),
    log1p(fft_gray(g, "radial", 4, log = FALSE)),
    tolerance = 1e-12
  )
})

test_that("coefficients are the magnitudes of the low frequencies", {
  g <- local_texture_matrix(16, 16)
  spectrum <- Mod(stats::fft(g * 255 - mean(g * 255))) / length(g)

  res <- fft_gray(g, "coefficients", size = 3, log = FALSE)

  expect_equal(res, as.vector(spectrum[1:3, 1:3])[-1], tolerance = 1e-12)
})

test_that("frequencies an image can not hold are NA", {
  g <- local_texture_matrix(8, 8)

  res <- fft_gray(g, "coefficients", size = 4, log = FALSE)

  expect_length(res, 15)
  expect_identical(sum(is.na(res)), 0L)
  expect_identical(
    sum(is.na(fft_gray(g[1:2, ], "coefficients", size = 4))),
    8L
  )
})

test_that("bands that no frequency falls in are NA", {
  g <- local_texture_matrix(2, 2)

  res <- fft_gray(g, "radial", 8)

  expect_length(res, 8)
  expect_gt(sum(is.na(res)), 0)
})

test_that("a missing pixel gives NA for every feature", {
  g <- local_texture_matrix(16, 16)
  g[3, 3] <- NA

  expect_all_equal(fft_gray(g, "radial", 4), NA_real_)
  expect_all_equal(fft_gray(g, "coefficients", size = 3), NA_real_)
})

test_that("names are zero padded and in order", {
  expect_identical(
    fft_names("img", "radial", 3, 4),
    paste0("img_fft_radial_", 1:3)
  )
  expect_identical(
    fft_names("img", "coefficients", 8, 3),
    c(
      "img_fft_coef_1_0",
      "img_fft_coef_2_0",
      "img_fft_coef_0_1",
      "img_fft_coef_1_1",
      "img_fft_coef_2_1",
      "img_fft_coef_0_2",
      "img_fft_coef_1_2",
      "img_fft_coef_2_2"
    )
  )
  expect_identical(
    fft_names("img", "radial", 10, 4)[1:2],
    c("img_fft_radial_01", "img_fft_radial_02")
  )
})

test_that("step_image_fft() gives the radial bands by default", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("img_fft_radial_", 1:8)))
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("coefficients give size^2 - 1 columns", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_fft(img, type = "coefficients", size = 3) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(1, 9))
  expect_identical(names(res)[2], "img_fft_coef_1_0")
})

test_that("color images give the features of their gray conversion", {
  color <- local_texture_pixels(16, 16, channels = 3, phase = 1)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- fft_gray(matrix(gray, 16, 16))
  expect_identical(unlist(res[-1], use.names = FALSE), expected)
})

test_that("log = FALSE gives the raw features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  bake_fft <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_fft(img, ...) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_equal(
    unlist(bake_fft(log = FALSE)[-1]),
    expm1(unlist(bake_fft()[-1])),
    tolerance = 1e-12
  )
})

test_that("images of different sizes give the same columns", {
  dat <- tibble::tibble(
    img = as_image(list(
      local_texture_pixels(16, 16),
      local_texture_pixels(30, 22, phase = 1)
    )),
    y = 1:2
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 9))
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 16, height = 16) |>
    step_image_fft(path, bins = 3) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("path_fft_radial_", 1:3)))
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("every selected column gets its own features", {
  dat <- tibble::tibble(
    a = as_image(list(local_texture_pixels(16, 16))),
    b = as_image(list(local_texture_pixels(16, 24))),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_fft(a, b, bins = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "a_fft_radial_1",
      "a_fft_radial_2",
      "b_fft_radial_1",
      "b_fft_radial_2"
    )
  )
})

test_that("missing and unreadable images give NA for every column", {
  px <- local_texture_pixels(16, 16)
  dat <- tibble::tibble(img = as_image(list(px, NULL, px)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_shape(features, dim = c(3, 8))
  expect_all_equal(is.na(unlist(features[2, ])), TRUE)
  expect_all_equal(is.na(unlist(features[c(1, 3), ])), FALSE)
  expect_identical(features[1, ], features[3, ])
})

test_that("unreadable files give NA", {
  paths <- c(
    local_image_files(1),
    "does-not-exist.png",
    NA,
    local_broken_file()
  )
  dat <- tibble::tibble(path = paths, y = 1:4)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 16, height = 16) |>
    step_image_fft(path) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_all_equal(is.na(unlist(features[2:4, ])), TRUE)
  expect_all_equal(is.na(unlist(features[1, ])), FALSE)
})

test_that("a column without readable images has columns of NA", {
  none <- tibble::tibble(img = as_image(list(NULL, NULL)), y = 1:2)

  res <- recipe(y ~ img, data = none) |>
    step_image_fft(img, bins = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 3))
  expect_all_equal(is.na(unlist(res[-1])), TRUE)
})

test_that("keep_original_cols keeps the image column", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_fft(img, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_contains(names(res), "img")
  expect_shape(res, ncol = 10)
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep()
  roles <- summary(prepped)

  expect_all_equal(
    roles$role[startsWith(roles$variable, "img_fft")],
    "predictor"
  )
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_fft(img, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
  expect_shape(res, ncol = 8)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_fft(img, ...)
  }

  expect_snapshot(prep(rec(bins = 0)), error = TRUE)
  expect_snapshot(prep(rec(bins = 2.5)), error = TRUE)
  expect_snapshot(prep(rec(size = 1)), error = TRUE)
  expect_snapshot(prep(rec(size = "a")), error = TRUE)
  expect_snapshot(prep(rec(log = NA)), error = TRUE)
  expect_snapshot(rec(type = "phase"), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("tidy() lists the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_fft(img, bins = 2, id = "f")
  expected <- tibble::tibble(
    terms = "img",
    value = c("fft_radial_1", "fft_radial_2"),
    id = "f"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    img_fft_radial_1 = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_fft(img)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes the argument of the type", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  radial <- recipe(y ~ img, data = dat) |> step_image_fft(img)
  coefs <- recipe(y ~ img, data = dat) |>
    step_image_fft(img, type = "coefficients")

  info <- tunable(radial$steps[[1]])
  expect_identical(info$name, "bins")
  expect_identical(info$component, "step_image_fft")
  expect_identical(info$component_id, radial$steps[[1]]$id)
  expect_identical(info$call_info[[1]]$fun, "image_fft_bins")
  expect_identical(tunable(coefs$steps[[1]])$name, "size")
  expect_identical(
    tunable(coefs$steps[[1]])$call_info[[1]]$fun,
    "image_fft_size"
  )
})

test_that("the arguments can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_fft(img, bins = tune::tune())

  expect_identical(tune::tunable(rec)$name, "bins")

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 3
  )
  expect_identical(names(grid), "bins")
  expect_identical(nrow(grid), 3L)

  finalized <- rec |>
    tune::finalize_recipe(list(bins = 5L)) |>
    prep() |>
    bake(new_data = NULL)
  expect_shape(finalized, ncol = 6)
})

test_that("tidy() works for an untrained step that is tuned", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_fft(img, bins = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
})

test_that("the tuning parameters are integer parameters", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::range_get(image_fft_bins()),
    list(lower = 4L, upper = 32L)
  )
  expect_identical(
    dials::range_get(image_fft_size()),
    list(lower = 2L, upper = 8L)
  )
  expect_identical(image_fft_bins()$type, "integer")
  expect_identical(image_fft_size()$type, "integer")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_fft(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_fft()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_fft(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_fft() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_fft()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_fft(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 9))
  expect_shape(res1, dim = c(1, 9))
})

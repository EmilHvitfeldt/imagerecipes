test_that("step_image_histogram() gives the proportion of pixels per bin", {
  px <- array(as.raw(c(0, 51, 102, 153, 204, 255)), dim = c(2, 3, 1))
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img, bins = 5) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("img_gray_bin", 1:5)))
  expect_identical(unlist(res[-1], use.names = FALSE), c(1, 1, 1, 1, 2) / 6)
})

test_that("8-bit values on a bin edge land in the expected bin", {
  expected <- \(v) pmin(floor(v * 100 / 255), 99) + 1
  got <- vapply(
    0:255,
    \(v) which(histogram_one(local_solid_pixels(v), bins = 100) == 1),
    integer(1)
  )

  expect_identical(got, as.integer(expected(0:255)))
})

test_that("values outside 0 to 1 are clamped and NaN is left out", {
  px <- array(c(-0.1, 0.5, NaN, 1.2), dim = c(2, 2, 1))

  expect_identical(histogram_one(px, bins = 2), c(1, 2) / 3)
})

test_that("an image without pixels gives NA", {
  px <- array(raw(0), dim = c(0, 2, 1))

  expect_identical(histogram_one(px, bins = 4), rep(NA_real_, 4))
})

test_that("0 falls in the first bin and 1 in the last", {
  expect_identical(
    histogram_one(local_solid_pixels(0), bins = 4),
    c(1, 0, 0, 0)
  )
  expect_identical(
    histogram_one(local_solid_pixels(255), bins = 4),
    c(0, 0, 0, 1)
  )
})

test_that("color images give one set of columns per channel that sums to 1", {
  px <- local_pixels_channels(3)
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img, bins = 3) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      paste0("img_r_bin", 1:3),
      paste0("img_g_bin", 1:3),
      paste0("img_b_bin", 1:3)
    )
  )
  expect_equal(sum(res[-1]), 3, tolerance = 1e-8)
})

test_that("every selected column is summarized", {
  px <- local_pixels_channels(1)
  dat <- tibble::tibble(
    a = as_image(list(px)),
    b = as_image(list(px)),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_histogram(a, b, bins = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "a_gray_bin1", "a_gray_bin2", "b_gray_bin1", "b_gray_bin2")
  )
})

test_that("bin numbers are padded to the same width", {
  expect_identical(histogram_bins(3), paste0("bin", 1:3))
  expect_identical(histogram_bins(10)[c(1, 10)], c("bin01", "bin10"))
  expect_identical(histogram_bins(100)[c(1, 100)], c("bin001", "bin100"))
})

test_that("a recorded normalization is not applied", {
  a <- local_pixels_channels(3)
  b <- array(rev(a), dim = dim(a))
  dat <- tibble::tibble(img = as_image(list(a, b)), y = 1:2)
  rec <- recipe(y ~ img, data = dat)

  plain <- rec |>
    step_image_histogram(img, bins = 4) |>
    prep() |>
    bake(new_data = NULL)
  normalized <- rec |>
    step_image_normalize(img) |>
    step_image_histogram(img, bins = 4) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(normalized, plain)
})

test_that("missing, NA and broken images give NA for every column", {
  paths <- c(
    local_image_files(1),
    "does-not-exist.png",
    NA,
    local_broken_file()
  )
  dat <- tibble::tibble(path = paths, y = 1:4)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_histogram(path, bins = 4) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_identical(nrow(res), 4L)
  expect_identical(ncol(features), 12L)
  expect_all_equal(unlist(features[1, ]) |> is.na(), FALSE)
  expect_all_equal(unlist(features[2:4, ]) |> is.na(), TRUE)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  kept <- rec |>
    step_image_histogram(path, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)
  dropped <- rec |>
    step_image_histogram(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(format(kept$path), paste0("ref: img0", 1:3, ".png"))
  expect_named(
    dropped,
    c(
      "y",
      paste0(
        "path_",
        rep(c("r", "g", "b"), each = 16),
        "_bin",
        sprintf("%02d", 1:16)
      )
    )
  )
})

test_that("the new columns are predictors", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  prepped <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_histogram(path, bins = 2) |>
    prep()
  roles <- summary(prepped)

  expect_identical(
    roles$role[roles$variable %in% c("path_r_bin1", "path_g_bin2")],
    c("predictor", "predictor")
  )
})

test_that("images are coerced to the contract", {
  color <- local_image_files(2)
  gray <- local_gray_files(2)
  prepped <- recipe(~path, data = tibble::tibble(path = color)) |>
    step_image_read(path) |>
    step_image_histogram(path, bins = 2, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = tibble::tibble(path = gray)),
    class = "imagerecipes_contract_coerced"
  )
  expect_identical(ncol(res), 6L)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_histogram(img, ...)
  }

  expect_snapshot(prep(rec(bins = 0)), error = TRUE)
  expect_snapshot(prep(rec(bins = 257)), error = TRUE)
  expect_snapshot(prep(rec(bins = 2.5)), error = TRUE)
  expect_snapshot(prep(rec(bins = "a")), error = TRUE)
  expect_snapshot(prep(rec(bins = NULL)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("tidy() lists the bins before and after prep()", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img, bins = 2, id = "h")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "img",
      value = c("bin1", "bin2"),
      channel = NA_character_,
      id = "h"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "img",
      value = rep(c("bin1", "bin2"), 3),
      channel = rep(c("r", "g", "b"), each = 2),
      id = "h"
    )
  )
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    img_gray_bin1 = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_histogram(img, bins = 2)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes bins", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_histogram(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "bins")
  expect_identical(info$component, "step_image_histogram")
  expect_identical(info$component_id, rec$steps[[1]]$id)
  expect_identical(info$call_info[[1]]$fun, "image_bins")
})

test_that("bins can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img, bins = tune::tune())

  expect_identical(tune::tunable(rec)$name, "bins")

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 3
  )
  expect_identical(names(grid), "bins")
  expect_identical(nrow(grid), 3L)
})

test_that("tidy() works for an untrained step that is tuned", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img, bins = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
})

test_that("image_bins() is an integer parameter", {
  skip_if_not_installed("dials")
  param <- image_bins()

  expect_s3_class(param, "quant_param")
  expect_identical(param$type, "integer")
  expect_identical(dials::range_get(param), list(lower = 4L, upper = 64L))
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_histogram(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_histogram()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_histogram(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_histogram() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_histogram()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  px <- local_pixels_channels(3)
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_histogram(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_identical(nrow(res0), 0L)
  expect_identical(ncol(res0), 49L)
  expect_identical(nrow(res1), 1L)
  expect_identical(ncol(res1), 49L)
})

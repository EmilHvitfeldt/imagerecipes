bake_quality <- function(dat, ...) {
  recipe(y ~ img, data = dat) |>
    step_image_quality(img, ...) |>
    prep() |>
    bake(new_data = NULL)
}

test_that("a solid gray image has no structure", {
  dat <- local_quality_data(local_solid_pixels(51))

  res <- bake_quality(dat)

  expect_named(res, c("y", paste0("img_", quality_measures)))
  expect_identical(res$img_blur, 0)
  expect_identical(res$img_contrast, 0)
  expect_identical(res$img_noise, 0)
  expect_identical(res$img_entropy, 0)
  expect_identical(res$img_colorfulness, 0)
  expect_identical(res$img_saturation, 0)
  expect_equal(res$img_brightness, 0.2, tolerance = 1e-8)
})

test_that("a solid color image has known measures", {
  px <- array(rep(as.raw(c(255, 0, 0)), each = 16), dim = c(4, 4, 3))
  dat <- local_quality_data(px)

  res <- bake_quality(dat)

  expect_equal(res$img_brightness, 0.2126, tolerance = 1e-8)
  expect_equal(res$img_saturation, 1, tolerance = 1e-8)
  expect_equal(res$img_colorfulness, 0.3 * sqrt(1 + 0.25), tolerance = 1e-8)
  expect_identical(res$img_contrast, 0)
  expect_identical(res$img_blur, 0)
})

test_that("a checkerboard has known blur, noise, contrast and entropy", {
  dat <- local_quality_data(local_checker_pixels())

  res <- bake_quality(dat)

  expect_equal(res$img_blur, 16, tolerance = 1e-8)
  expect_equal(res$img_noise, sqrt(pi / 2) * 8 / 6, tolerance = 1e-8)
  expect_equal(res$img_contrast, 0.5, tolerance = 1e-8)
  expect_equal(res$img_brightness, 0.5, tolerance = 1e-8)
  expect_equal(res$img_entropy, 1, tolerance = 1e-8)
})

test_that("a sharp image has a higher blur than a smooth one", {
  ramp <- array(
    as.raw(rep(seq(0, 150, length.out = 6), each = 6)),
    dim = c(6, 6, 1)
  )
  dat <- local_quality_data(local_checker_pixels(6, 6), ramp)

  res <- bake_quality(dat, measures = c("blur", "noise"))

  expect_gt(res$img_blur[1], res$img_blur[2])
  expect_gt(res$img_noise[1], res$img_noise[2])
})

test_that("noise is zero for a linear ramp and positive with added noise", {
  ramp <- matrix(rep(20 + 0:7 * 10, times = 8), nrow = 8)
  set.seed(1)
  noisy <- ramp + sample(c(-8, 8), 64, replace = TRUE)
  as_px <- \(m) array(as.raw(m), dim = c(8, 8, 1))
  dat <- local_quality_data(as_px(ramp), as_px(noisy))

  res <- bake_quality(dat, measures = "noise")

  expect_equal(res$img_noise[1], 0, tolerance = 1e-8)
  expect_gt(res$img_noise[2], 0)
})

test_that("images smaller than 3 x 3 give NA for blur and noise", {
  px <- local_pixels_channels(1, height = 2, width = 3)
  dat <- local_quality_data(px)

  res <- bake_quality(dat)

  expect_identical(res$img_blur, NA_real_)
  expect_identical(res$img_noise, NA_real_)
  expect_all_equal(
    is.na(unlist(res[c("img_brightness", "img_contrast", "img_entropy")])),
    FALSE
  )
})

test_that("a grayscale image gives no colorfulness or saturation", {
  dat <- local_quality_data(local_checker_pixels())

  res <- bake_quality(dat, measures = c("colorfulness", "saturation"))

  expect_identical(res$img_colorfulness, 0)
  expect_identical(res$img_saturation, 0)
})

test_that("measures picks and orders the columns", {
  dat <- local_quality_data(local_checker_pixels())

  res <- bake_quality(dat, measures = c("saturation", "blur"))

  expect_named(res, c("y", "img_blur", "img_saturation"))
})

test_that("every selected column is measured", {
  dat <- tibble::tibble(
    a = as_image(list(local_checker_pixels())),
    b = as_image(list(local_solid_pixels(0))),
    y = 1L
  )

  res <- recipe(y ~ ., data = dat) |>
    step_image_quality(a, b, measures = "brightness") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_brightness", "b_brightness"))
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
    step_image_quality(path) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_identical(nrow(res), 4L)
  expect_identical(ncol(features), 7L)
  expect_all_equal(unlist(features[1, ]) |> is.na(), FALSE)
  expect_all_equal(unlist(features[2:4, ]) |> is.na(), TRUE)
})

test_that("references are decoded without storing pixels", {
  dat <- tibble::tibble(path = local_image_files(3), y = 1:3)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  kept <- rec |>
    step_image_quality(path, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)
  dropped <- rec |>
    step_image_quality(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(format(kept$path), paste0("ref: img0", 1:3, ".png"))
  expect_identical(setdiff("path", names(dropped)), "path")
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(path = local_image_files(2), y = 1:2)

  prepped <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_quality(path, measures = c("blur", "brightness")) |>
    prep()
  roles <- summary(prepped)

  expect_identical(
    roles$role[roles$variable %in% c("path_blur", "path_brightness")],
    c("predictor", "predictor")
  )
})

test_that("a recorded normalization does not change the measures", {
  a <- local_pixels_channels(3, height = 4, width = 4)
  b <- array(rev(a), dim = dim(a))
  dat <- local_quality_data(a, b)
  rec <- recipe(y ~ img, data = dat)

  plain <- rec |>
    step_image_quality(img) |>
    prep() |>
    bake(new_data = NULL)
  normalized <- rec |>
    step_image_normalize(img) |>
    step_image_quality(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(normalized, plain)
})

test_that("images are coerced to the contract", {
  color <- local_image_files(2)
  gray <- local_gray_files(2)
  prepped <- recipe(~path, data = tibble::tibble(path = color)) |>
    step_image_read(path) |>
    step_image_quality(path, measures = "saturation", coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = tibble::tibble(path = gray)),
    class = "imagerecipes_contract_coerced"
  )
  expect_named(res, "path_saturation")
})

test_that("bad arguments error", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_quality(img, ...)
  }

  expect_snapshot(prep(rec(measures = "sharpness")), error = TRUE)
  expect_snapshot(prep(rec(measures = character())), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("prep() checks measures on an edited step", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |> step_image_quality(img)
  rec$steps[[1]]$measures <- "sharpness"

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tidy() lists the measures before and after prep()", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |>
    step_image_quality(img, measures = c("noise", "blur"), id = "q")
  expected <- tibble::tibble(
    terms = "img",
    value = c("blur", "noise"),
    id = "q"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_checker_pixels())),
    img_blur = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_quality(img, measures = "blur")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("the measures can filter images with step_filter()", {
  dat <- local_quality_data(
    local_checker_pixels(),
    local_solid_pixels(100)
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_quality(img, measures = "blur", keep_original_cols = TRUE) |>
    step_filter(img_blur > 1, skip = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$y, 1L)
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |> step_image_quality(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |> step_image_quality()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_quality(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |>
    step_image_quality() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |> step_image_quality()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |>
    step_image_quality(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- local_quality_data(local_checker_pixels())
  rec <- recipe(y ~ img, data = dat) |>
    step_image_quality(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_identical(nrow(res0), 0L)
  expect_identical(ncol(res0), 8L)
  expect_identical(nrow(res1), 1L)
})

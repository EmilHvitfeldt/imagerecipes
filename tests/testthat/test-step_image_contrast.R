test_that("Lab conversion round trips", {
  px <- pixels_as_double(local_pixels_channels(3, 8, 8))

  expect_equal(lab_to_rgb(rgb_to_lab(px)), px, tolerance = 1e-8)
})

test_that("equalize and clahe widen the range of a low contrast image", {
  px <- low_contrast(1)

  for (method in c("equalize", "clahe")) {
    out <- contrast_bake(px, method = method)
    expect_gt(diff(range(as.integer(out))), diff(range(as.integer(px))))
  }
})

test_that("equalize uses the full range", {
  out <- contrast_bake(low_contrast(1), method = "equalize")

  expect_identical(range(as.integer(out)), c(0L, 255L))
})

test_that("a constant image is not changed by equalize", {
  px <- array(as.raw(100L), dim = c(8, 8, 1))

  expect_identical(contrast_bake(px, method = "equalize"), px)
})

test_that("gamma moves values in the right direction", {
  px <- low_contrast(1)

  bright <- contrast_bake(px, method = "gamma", gamma = 0.5)
  dark <- contrast_bake(px, method = "gamma", gamma = 2)

  expect_all_true(as.integer(bright) >= as.integer(px))
  expect_all_true(as.integer(dark) <= as.integer(px))
})

test_that("gamma of 1 does not change gray images", {
  px <- low_contrast(1)

  expect_identical(contrast_bake(px, method = "gamma"), px)
})

test_that("clahe clip_limit limits the contrast gain", {
  px <- low_contrast(1, 32, 32)

  low <- contrast_bake(px, method = "clahe", clip_limit = 1)
  high <- contrast_bake(px, method = "clahe", clip_limit = 40)

  expect_lt(diff(range(as.integer(low))), diff(range(as.integer(high))))
})

test_that("clahe works when the tiles are larger than the image", {
  px <- low_contrast(1, 4, 5)

  out <- contrast_bake(px, method = "clahe", tiles = 16)

  expect_identical(dim(out), dim(px))
})

test_that("color keeps the hue", {
  px <- low_contrast(3)
  px[,, 2] <- as.raw(as.integer(px[,, 2]) %/% 2L)
  before <- rgb_to_lab(pixels_as_double(px))
  out <- contrast_bake(px, method = "equalize")
  after <- rgb_to_lab(pixels_as_double(out))

  hue <- function(lab) atan2(lab[,, 3], lab[,, 2])
  keep <- before[,, 1] > 20 & before[,, 1] < 80
  expect_lt(max(abs(hue(before) - hue(after))[keep]), 0.15)
})

test_that("the depth and channels are kept", {
  px8 <- low_contrast(3)
  px16 <- array(
    as.integer(round(pixels_as_double(px8) * 65535)),
    dim = dim(px8)
  )
  pxf <- array(pixels_as_double(px8), dim = dim(px8))

  for (px in list(px8, px16, pxf)) {
    out <- contrast_bake(px, method = "clahe")

    expect_identical(dim(out), dim(px))
    expect_identical(typeof(out), typeof(px))
  }
})

test_that("gray images stay gray", {
  out <- contrast_bake(low_contrast(1), method = "equalize")

  expect_identical(dim(out)[3], 1L)
})

test_that("the path of the pixels is kept", {
  px <- low_contrast(3)
  attr(px, "path") <- "a.png"

  out <- contrast_bake(px, method = "equalize")

  expect_identical(attr(out, "path"), "a.png")
})

test_that("alpha is composited onto the background", {
  rgba <- array(as.raw(rep(c(100, 100, 100, 0), each = 4)), dim = c(2, 2, 4))

  white <- contrast_one(rgba, "gamma", 1, 2, 8, "white")
  black <- contrast_one(rgba, "gamma", 1, 2, 8, "black")

  expect_identical(dim(white), c(2L, 2L, 3L))
  expect_all_equal(as.integer(white), 255L)
  expect_all_equal(as.integer(black), 0L)
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_contrast(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_s3_class(res$path, "imagerecipes_image")
  expect_identical(typeof(vctrs::vec_data(res$path)[[1]]), "raw")
})

test_that("missing and unreadable images stay missing", {
  paths <- c(
    local_image_files(1),
    "does-not-exist.png",
    NA,
    local_broken_file()
  )
  dat <- tibble::tibble(path = paths, y = 1:4)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_contrast(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("bad arguments error", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_contrast(img, ...)
  }

  expect_snapshot(rec(method = "nope"), error = TRUE)
  expect_snapshot(prep(rec(gamma = 0)), error = TRUE)
  expect_snapshot(prep(rec(gamma = -1)), error = TRUE)
  expect_snapshot(prep(rec(clip_limit = 0.5)), error = TRUE)
  expect_snapshot(prep(rec(tiles = 0)), error = TRUE)
  expect_snapshot(prep(rec(tiles = 2.5)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)

  rec <- recipe(y ~ img, data = dat) |> step_image_contrast(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the arguments", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_contrast(img, method = "clahe", id = "c")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "img",
      method = "clahe",
      gamma = 1,
      clip_limit = 2,
      tiles = 8L,
      id = "c"
    )
  )
})

test_that("tunable() lists method", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_contrast(img, id = "c")

  res <- tunable(rec$steps[[1]])

  expect_identical(res$name, "method")
  expect_identical(res$component_id, "c")
})

test_that("method can be a tune() placeholder", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_contrast(img, method = hardhat::tune())

  expect_identical(rec$steps[[1]]$method, quote(tune()))
})

test_that("image_contrast_method() is a qualitative parameter", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::value_seq(image_contrast_method(), 3),
    c("equalize", "clahe", "gamma")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_contrast(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_contrast()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_contrast(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_contrast() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_contrast()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_contrast(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = as_image(list(low_contrast(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_contrast(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

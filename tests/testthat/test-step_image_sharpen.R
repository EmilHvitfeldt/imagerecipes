test_that("sharpening increases the contrast at an edge", {
  px <- step_edge_image(1)

  out <- sharpen_bake(px, amount = 2)
  dark <- as.integer(out[8, 7, 1])
  bright <- as.integer(out[8, 10, 1])

  expect_lt(dark, as.integer(px[8, 7, 1]))
  expect_gt(bright, as.integer(px[8, 10, 1]))
})

test_that("an amount of 0 does not change the image", {
  px <- local_texture_pixels(16, 16, channels = 3)

  expect_identical(sharpen_bake(px, amount = 0), px)
})

test_that("a constant image is not changed", {
  px <- array(as.raw(100L), dim = c(8, 8, 3))

  expect_identical(sharpen_bake(px), px)
})

test_that("a larger amount sharpens more", {
  px <- step_edge_image(1)
  edge <- as.integer(px)

  one <- sharpen_bake(px, amount = 1)
  three <- sharpen_bake(px, amount = 3)

  expect_lt(
    sum(abs(as.integer(one) - edge)),
    sum(abs(as.integer(three) - edge))
  )
})

test_that("a threshold above the detail does not change the image", {
  px <- step_edge_image(1)

  expect_identical(sharpen_bake(px, threshold = 1), px)
})

test_that("the result is clipped to the range", {
  px <- step_edge_image(1)

  out <- sharpen_bake(px, amount = 50)

  expect_identical(range(as.integer(out)), c(0L, 255L))
})

test_that("color keeps the hue", {
  px <- step_edge_image(3)
  px[,, 2] <- as.raw(as.integer(px[,, 2]) %/% 2L)
  before <- rgb_to_lab(pixels_as_double(px))
  after <- rgb_to_lab(pixels_as_double(sharpen_bake(px, amount = 0.5)))

  hue <- function(lab) atan2(lab[,, 3], lab[,, 2])
  expect_lt(max(abs(hue(before) - hue(after))), 0.1)
})

test_that("the depth and channels are kept", {
  px8 <- local_texture_pixels(16, 16, channels = 3)
  px16 <- array(
    as.integer(round(pixels_as_double(px8) * 65535)),
    dim = dim(px8)
  )
  pxf <- array(pixels_as_double(px8), dim = dim(px8))

  for (px in list(px8, px16, pxf)) {
    out <- sharpen_bake(px)

    expect_identical(dim(out), dim(px))
    expect_identical(typeof(out), typeof(px))
  }
})

test_that("gray images stay gray", {
  out <- sharpen_bake(local_texture_pixels(16, 16, channels = 1))

  expect_identical(dim(out)[3], 1L)
})

test_that("images smaller than the window work", {
  px <- noisy_flat(1, 2, 2)

  expect_identical(dim(sharpen_bake(px, radius = 3)), dim(px))
})

test_that("the path of the pixels is kept", {
  px <- local_texture_pixels(16, 16, channels = 3)
  attr(px, "path") <- "a.png"

  expect_identical(attr(sharpen_bake(px), "path"), "a.png")
})

test_that("alpha is composited onto the background", {
  rgba <- array(as.raw(rep(c(100, 100, 100, 0), each = 4)), dim = c(2, 2, 4))

  white <- sharpen_one(rgba, 1, 1, 0, "white")
  black <- sharpen_one(rgba, 1, 1, 0, "black")

  expect_identical(dim(white), c(2L, 2L, 3L))
  expect_all_equal(as.integer(white), 255L)
  expect_all_equal(as.integer(black), 0L)
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_sharpen(path) |>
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
    step_image_sharpen(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("bad arguments error", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_sharpen(img, ...)
  }

  expect_snapshot(prep(rec(amount = -1)), error = TRUE)
  expect_snapshot(prep(rec(radius = 0)), error = TRUE)
  expect_snapshot(prep(rec(radius = "a")), error = TRUE)
  expect_snapshot(prep(rec(threshold = -0.1)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)

  rec <- recipe(y ~ img, data = dat) |> step_image_sharpen(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the arguments", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_sharpen(img, amount = 2, id = "s")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "img",
      amount = 2,
      radius = 1,
      threshold = 0,
      id = "s"
    )
  )
})

test_that("tunable() lists radius", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_sharpen(img, id = "s")

  res <- tunable(rec$steps[[1]])

  expect_identical(res$name, "radius")
  expect_identical(res$component_id, "s")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_sharpen(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_sharpen()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_sharpen(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_sharpen() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_sharpen()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_sharpen(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_sharpen(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

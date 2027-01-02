test_that("the output is 8-bit black and white with one channel", {
  for (channels in c(1, 3, 4)) {
    px <- ramp_pixels(channels = channels)

    out <- threshold_bake(px, method = "fixed")

    expect_identical(dim(out), c(8L, 16L, 1L))
    expect_identical(typeof(out), "raw")
    expect_in(as.integer(out), c(0L, 255L))
  }
})

test_that("fixed splits at the level", {
  out <- threshold_bake(ramp_pixels(), method = "fixed", level = 0.5)

  expect_all_equal(as.integer(out[, 1:8, 1]), 0L)
  expect_all_equal(as.integer(out[, 9:16, 1]), 255L)
})

test_that("invert swaps black and white", {
  px <- ramp_pixels()

  out <- as.integer(threshold_bake(px, method = "fixed"))
  inverted <- as.integer(threshold_bake(px, method = "fixed", invert = TRUE))

  expect_identical(inverted, 255L - out)
})

test_that("otsu separates two levels", {
  px <- two_level_pixels()

  out <- threshold_bake(px, method = "otsu")

  expect_all_equal(as.integer(out[, 1:8, 1]), 0L)
  expect_all_equal(as.integer(out[, 9:16, 1]), 255L)
})

test_that("the otsu level lies between the two levels", {
  gray <- matrix(rep(c(0.2, 0.8), each = 20), 5, 8)

  level <- otsu_level(gray)

  expect_gte(level, 0.2)
  expect_lt(level, 0.8)
})

test_that("otsu works on a constant image", {
  px <- array(as.raw(100L), dim = c(6, 6, 1))

  out <- threshold_bake(px, method = "otsu")

  expect_identical(dim(out), c(6L, 6L, 1L))
  expect_length(unique(as.integer(out)), 1L)
})

test_that("the adaptive methods find detail that a fixed level misses", {
  m <- matrix(seq(0.3, 0.9, length.out = 32), 8, 32, byrow = TRUE)
  m[4, 16] <- m[4, 16] - 0.2
  px <- gray_pixels(m)

  fixed <- threshold_bake(px, method = "fixed", level = 0.5)
  expect_identical(as.integer(fixed[4, 2, 1]), 0L)

  for (method in c("adaptive_mean", "adaptive_gaussian")) {
    out <- threshold_bake(px, method = method)
    inside <- as.integer(out[, 8:24, 1])
    expect_identical(as.integer(out[4, 16, 1]), 0L)
    expect_identical(sum(inside == 0L), 1L)
  }
})

test_that("offset and block_size change the adaptive result", {
  px <- noisy_flat(1)

  low <- threshold_bake(px, method = "adaptive_mean", offset = 0)
  high <- threshold_bake(px, method = "adaptive_mean", offset = 0.5)
  small <- threshold_bake(px, method = "adaptive_mean", block_size = 3)

  expect_lt(sum(as.integer(low) > 0L), sum(as.integer(high) > 0L))
  expect_all_equal(as.integer(high), 255L)
  expect_failure(expect_identical(low, small))
})

test_that("flat regions are stable for the adaptive methods", {
  for (value in c(0.1, 0.3, 0.7, 0.9)) {
    px <- gray_pixels(matrix(value, 12, 12))
    for (method in c("adaptive_mean", "adaptive_gaussian")) {
      for (block_size in c(3, 7, 11)) {
        out <- threshold_bake(
          px,
          method = method,
          block_size = block_size,
          offset = 0
        )
        expect_all_equal(as.integer(out), 0L)
      }
    }
  }
})

test_that("arguments a method does not use are ignored", {
  px <- ramp_pixels()

  expect_identical(
    threshold_bake(px, method = "otsu", level = 0.1, block_size = 3),
    threshold_bake(px, method = "otsu", level = 0.9, block_size = 21)
  )
})

test_that("arguments a method does not use are not checked", {
  expect_no_error(
    recipe(
      y ~ img,
      data = tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
    ) |>
      step_image_threshold(img, method = "otsu", block_size = 4) |>
      prep()
  )
})

test_that("a normalization for three channels errors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "imagenet") |>
    step_image_threshold(img)

  expect_error(prep(rec), class = "imagerecipes_norm_channels")
})

test_that("the depth of the input does not change the result type", {
  px8 <- ramp_pixels(channels = 3)
  px16 <- array(as.integer(round(pixels_as_double(px8) * 65535)), dim(px8))
  pxf <- array(pixels_as_double(px8), dim(px8))

  for (px in list(px8, px16, pxf)) {
    out <- threshold_bake(px, method = "fixed")

    expect_identical(typeof(out), "raw")
    expect_identical(out, threshold_bake(px8, method = "fixed"))
  }
})

test_that("the path of the pixels is kept", {
  px <- ramp_pixels()
  attr(px, "path") <- "a.png"

  out <- threshold_bake(px)

  expect_identical(attr(out, "path"), "a.png")
})

test_that("alpha is composited onto the background", {
  rgba <- array(as.raw(rep(c(100, 100, 100, 0), each = 4)), dim = c(2, 2, 4))

  white <- threshold_one(rgba, "fixed", 0.5, 11L, 0.02, FALSE, "white")
  black <- threshold_one(rgba, "fixed", 0.5, 11L, 0.02, FALSE, "black")

  expect_all_equal(as.integer(white), 255L)
  expect_all_equal(as.integer(black), 0L)
})

test_that("an image with a missing pixel gives a missing image", {
  px <- array(0.5, dim = c(4, 4, 1))
  px[2, 2, 1] <- NA

  expect_null(threshold_one(px, "fixed", 0.5, 11L, 0.02, FALSE, "white"))
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_threshold(path) |>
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
    step_image_threshold(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("bad arguments error", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_threshold(img, ...)
  }

  expect_snapshot(rec(method = "nope"), error = TRUE)
  expect_snapshot(prep(rec(method = "fixed", level = 2)), error = TRUE)
  expect_snapshot(
    prep(rec(method = "adaptive_mean", block_size = 1)),
    error = TRUE
  )
  expect_snapshot(
    prep(rec(method = "adaptive_mean", block_size = 10)),
    error = TRUE
  )
  expect_snapshot(
    prep(rec(method = "adaptive_gaussian", offset = -1)),
    error = TRUE
  )
  expect_snapshot(prep(rec(invert = "a")), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)

  rec <- recipe(y ~ img, data = dat) |> step_image_threshold(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the arguments", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img, method = "fixed", id = "t")

  expected <- tibble::tibble(
    terms = "img",
    method = "fixed",
    level = 0.5,
    block_size = 11L,
    offset = 0.02,
    invert = FALSE,
    id = "t"
  )
  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("tunable() lists method and level", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img, id = "t")

  res <- tunable(rec$steps[[1]])

  expect_identical(res$name, c("method", "level"))
  expect_identical(res$component_id, c("t", "t"))
})

test_that("method can be a tune() placeholder", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img, method = hardhat::tune())

  expect_identical(rec$steps[[1]]$method, quote(tune()))
})

test_that("the tuning parameters are dials parameters", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::value_seq(image_threshold_method(), 4),
    c("fixed", "otsu", "adaptive_mean", "adaptive_gaussian")
  )
  expect_identical(
    dials::range_get(image_threshold_level()),
    list(lower = 0.1, upper = 0.9)
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_threshold(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_threshold()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_threshold(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_threshold() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_threshold()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = as_image(list(ramp_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

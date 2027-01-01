test_that("pure channels give the weights of each preset", {
  for (name in names(luma_presets())) {
    weights <- luma_presets()[[name]]
    for (k in 1:3) {
      px <- array(as.raw(0L), dim = c(1, 1, 3))
      px[1, 1, k] <- as.raw(255L)

      res <- gray_one(px, weights, "white")

      expect_identical(as.integer(res), as.integer(round(weights[[k]] * 255)))
    }
  }
})

test_that("numeric weights are scaled to sum to 1", {
  expect_identical(luma_weights(c(1, 1, 1)), luma_weights("mean"))
  expect_identical(luma_weights(c(2, 0, 2)), c(0.5, 0, 0.5))
})

test_that("step_image_grayscale() gives one channel of the same size and depth", {
  px8 <- local_texture_pixels(20, 30, channels = 3)
  px16 <- array(
    as.integer(round(pixels_as_double(px8) * 65535)),
    dim = dim(px8)
  )
  pxf <- array(pixels_as_double(px8), dim = dim(px8))

  for (px in list(px8, px16, pxf)) {
    dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
    res <- recipe(y ~ img, data = dat) |>
      step_image_grayscale(img) |>
      prep() |>
      bake(new_data = NULL)
    out <- vctrs::vec_data(res$img)[[1]]

    expect_named(res, c("img", "y"))
    expect_identical(dim(out), c(20L, 30L, 1L))
    expect_identical(typeof(out), typeof(px))
  }
})

test_that("the weights decide the pixels", {
  color <- local_pixels_channels(3, 8, 8)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)
  gray <- function(...) {
    res <- recipe(y ~ img, data = dat) |>
      step_image_grayscale(img, ...) |>
      prep() |>
      bake(new_data = NULL)
    vctrs::vec_data(res$img)[[1]]
  }

  expect_identical(gray(), gray(weights = "rec709"))
  expect_identical(gray(weights = "mean"), gray(weights = c(5, 5, 5)))
  expect_gt(sum(gray(weights = "rec601") != gray(weights = "rec709")), 0)
  expect_identical(
    gray(weights = "rec709"),
    pixels_from_double(
      convert_channels(pixels_as_double(color), 1L, "white"),
      like = color
    )
  )
})

test_that("gray images are not changed", {
  px <- local_texture_pixels(16, 16, channels = 1)
  attr(px, "path") <- "a.png"
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img, weights = "mean") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(vctrs::vec_data(res$img)[[1]], px)
})

test_that("weights apply to color images in a mostly gray column", {
  gray <- local_texture_pixels(8, 8, channels = 1)
  red <- array(as.raw(c(255L, 0L, 0L)), dim = c(1, 1, 3))
  dat <- tibble::tibble(
    img = as_image(list(gray, gray, red)),
    y = 1:3
  )

  rec <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img, weights = "mean")

  expect_snapshot(res <- bake(prep(rec), new_data = NULL))
  expect_identical(
    as.integer(vctrs::vec_data(res$img)[[3]]),
    as.integer(round(255 / 3))
  )
})

test_that("each image keeps its own depth in a mixed column", {
  px8 <- local_texture_pixels(8, 8, channels = 3)
  px16 <- array(
    as.integer(round(pixels_as_double(px8) * 65535)),
    dim = dim(px8)
  )
  dat <- tibble::tibble(img = as_image(list(px8, px8, px16)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(
    purrr::map_chr(vctrs::vec_data(res$img), typeof),
    c("raw", "raw", "integer")
  )
})

test_that("alpha is composited onto the background", {
  rgba <- array(as.raw(c(255, 0, 0, 0)), dim = c(1, 1, 4))
  ga <- array(as.raw(c(0, 0)), dim = c(1, 1, 2))

  expect_identical(as.integer(gray_one(rgba, luma_weights(), "white")), 255L)
  expect_identical(as.integer(gray_one(rgba, luma_weights(), "black")), 0L)
  expect_identical(dim(gray_one(ga, luma_weights(), "white")), c(1L, 1L, 1L))
  expect_identical(as.integer(gray_one(ga, luma_weights(), "white")), 255L)
})

test_that("the output has a grayscale contract", {
  color <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )

  res <- recipe(y ~ img, data = color) |>
    step_image_grayscale(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(image_contract(res$img)$channels, 1L)
})

test_that("later steps learn a grayscale contract", {
  color <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = color) |>
    step_image_grayscale(img) |>
    step_image_resize(img, width = 8, height = 8) |>
    prep()

  expect_identical(prepped$steps[[2]]$contracts$img$channels, 1L)
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_grayscale(path) |>
    prep() |>
    bake(new_data = NULL)

  px <- vctrs::vec_data(res$path)[[1]]
  expect_s3_class(res$path, "imagerecipes_image")
  expect_identical(dim(px)[3], 1L)
  expect_identical(typeof(px), "raw")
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
    step_image_grayscale(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("the path of the pixels is kept", {
  px <- local_texture_pixels(16, 16, 3)
  attr(px, "path") <- "a.png"
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(attr(vctrs::vec_data(res$img)[[1]], "path"), "a.png")
})

test_that("a normalization for three channels errors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "imagenet") |>
    step_image_grayscale(img)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("normalizing after converting works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img) |>
    step_image_normalize(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_length(image_norm(res$img)$mean, 1L)
})

test_that("the normalization error has its own class", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "imagenet") |>
    step_image_grayscale(img)

  expect_error(prep(rec), class = "imagerecipes_norm_channels")
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_grayscale(img, ...)
  }

  expect_snapshot(prep(rec(weights = "rec999")), error = TRUE)
  expect_snapshot(prep(rec(weights = c(1, 2))), error = TRUE)
  expect_snapshot(prep(rec(weights = c(1, -1, 1))), error = TRUE)
  expect_snapshot(prep(rec(weights = c(0, 0, 0))), error = TRUE)
  expect_snapshot(prep(rec(weights = NA_real_)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )

  rec <- recipe(y ~ img, data = dat) |> step_image_grayscale(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the weights", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  preset <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img, weights = "rec601", id = "g")
  custom <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img, weights = c(1, 1, 2), id = "g")

  expect_identical(
    tidy(prep(preset), number = 1),
    tibble::tibble(terms = "img", weights = "rec601", id = "g")
  )
  expect_identical(
    tidy(custom, number = 1),
    tibble::tibble(terms = "img", weights = "0.25, 0.25, 0.5", id = "g")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_grayscale(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_grayscale()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_grayscale(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_grayscale() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_grayscale()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16, 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_grayscale(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

test_that("each method lowers the noise of a flat image", {
  for (channels in c(1, 3)) {
    px <- noisy_flat(channels)

    for (method in c("gaussian", "median", "bilateral")) {
      out <- denoise_bake(px, method = method, radius = 2, sigma_color = 0.5)
      expect_lt(sd(as.integer(out)), sd(as.integer(px)))
    }
  }
})

test_that("a constant image is not changed", {
  px <- array(as.raw(100L), dim = c(8, 8, 3))

  for (method in c("gaussian", "median", "bilateral")) {
    expect_identical(denoise_bake(px, method = method), px)
  }
})

test_that("the gaussian kernel sums to 1 and is symmetric", {
  kernel <- gaussian_kernel(3, 1.2)

  expect_equal(sum(kernel$weights), 1, tolerance = 1e-12)
  expect_identical(kernel$weights, rev(kernel$weights))
})

test_that("the median picks the middle value of the window", {
  x <- array(c(1, 5, 2, 9, 3, 4, 7, 8, 6) / 10, dim = c(3, 3, 1))

  expect_equal(median_smooth(x, 1)[2, 2, 1], 0.5, tolerance = 1e-12)
})

test_that("the median removes salt and pepper noise", {
  px <- array(as.raw(100L), dim = c(9, 9, 1))
  px[5, 5, 1] <- as.raw(255L)

  out <- denoise_bake(px, method = "median")

  expect_identical(out, array(as.raw(100L), dim = c(9, 9, 1)))
})

test_that("bilateral keeps an edge that gaussian blurs", {
  px <- step_edge_image(1)

  gaussian <- as.integer(denoise_bake(px, method = "gaussian", radius = 2))
  bilateral <- as.integer(
    denoise_bake(px, method = "bilateral", radius = 2, sigma_color = 0.05)
  )
  edge <- as.integer(px)

  expect_lt(sum(abs(bilateral - edge)), sum(abs(gaussian - edge)))
})

test_that("a larger sigma blurs more", {
  px <- step_edge_image(1)

  narrow <- denoise_bake(px, method = "gaussian", radius = 3, sigma = 0.5)
  wide <- denoise_bake(px, method = "gaussian", radius = 3, sigma = 3)
  edge <- as.integer(px)

  expect_lt(
    sum(abs(as.integer(narrow) - edge)),
    sum(abs(as.integer(wide) - edge))
  )
})

test_that("the default sigma is half of the radius", {
  px <- step_edge_image(1)

  expect_identical(
    denoise_bake(px, method = "gaussian", radius = 2),
    denoise_bake(px, method = "gaussian", radius = 2, sigma = 1)
  )
})

test_that("the depth and channels are kept", {
  px8 <- noisy_flat(3)
  px16 <- array(
    as.integer(round(pixels_as_double(px8) * 65535)),
    dim = dim(px8)
  )
  pxf <- array(pixels_as_double(px8), dim = dim(px8))

  for (px in list(px8, px16, pxf)) {
    out <- denoise_bake(px, method = "bilateral")

    expect_identical(dim(out), dim(px))
    expect_identical(typeof(out), typeof(px))
  }
})

test_that("images smaller than the window work", {
  px <- noisy_flat(1, 2, 2)

  expect_identical(
    dim(denoise_bake(px, method = "median", radius = 3)),
    dim(px)
  )
})

test_that("the path of the pixels is kept", {
  px <- noisy_flat(3)
  attr(px, "path") <- "a.png"

  out <- denoise_bake(px)

  expect_identical(attr(out, "path"), "a.png")
})

test_that("alpha is composited onto the background", {
  rgba <- array(as.raw(rep(c(100, 100, 100, 0), each = 4)), dim = c(2, 2, 4))

  white <- denoise_one(rgba, "gaussian", 1L, NA_real_, 0.1, "white")
  black <- denoise_one(rgba, "gaussian", 1L, NA_real_, 0.1, "black")

  expect_identical(dim(white), c(2L, 2L, 3L))
  expect_all_equal(as.integer(white), 255L)
  expect_all_equal(as.integer(black), 0L)
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_denoise(path) |>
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
    step_image_denoise(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("bad arguments error", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_denoise(img, ...)
  }

  expect_snapshot(rec(method = "nope"), error = TRUE)
  expect_snapshot(prep(rec(radius = 0)), error = TRUE)
  expect_snapshot(prep(rec(radius = 1.5)), error = TRUE)
  expect_snapshot(prep(rec(sigma = 0)), error = TRUE)
  expect_snapshot(prep(rec(sigma = "a")), error = TRUE)
  expect_snapshot(prep(rec(sigma_color = -1)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)

  rec <- recipe(y ~ img, data = dat) |> step_image_denoise(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the arguments", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_denoise(img, method = "median", id = "d")

  expected <- tibble::tibble(
    terms = "img",
    method = "median",
    radius = 1L,
    sigma = NA_real_,
    sigma_color = 0.1,
    id = "d"
  )
  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("tunable() lists method and radius", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_denoise(img, id = "d")

  res <- tunable(rec$steps[[1]])

  expect_identical(res$name, c("method", "radius"))
  expect_identical(res$component_id, c("d", "d"))
})

test_that("method can be a tune() placeholder", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_denoise(img, method = hardhat::tune())

  expect_identical(rec$steps[[1]]$method, quote(tune()))
})

test_that("the tuning parameters are dials parameters", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::value_seq(image_denoise_method(), 3),
    c("gaussian", "median", "bilateral")
  )
  expect_identical(
    dials::range_get(image_radius()),
    list(lower = 1L, upper = 5L)
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_denoise(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_denoise()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_denoise(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_denoise() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_denoise()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_denoise(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_denoise(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

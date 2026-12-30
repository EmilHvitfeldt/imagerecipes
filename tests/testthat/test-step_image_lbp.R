test_that("the number of columns follows from the points and the method", {
  g <- local_texture_matrix(20, 20)

  expect_identical(length(lbp_compute(g, 8, 1, "uniform")), 59L)
  expect_identical(length(lbp_compute(g, 8, 1, "riu2")), 10L)
  expect_identical(length(lbp_compute(g, 8, 1, "default")), 256L)
  expect_identical(length(lbp_compute(g, 12, 2, "uniform")), 135L)
  expect_identical(lbp_nbins(16, "default"), 65536)
})

test_that("the features are proportions that sum to 1", {
  g <- local_texture_matrix(20, 20)

  for (method in c("uniform", "riu2", "default")) {
    expect_equal(sum(lbp_compute(g, 8, 1.5, method)), 1, tolerance = 1e-12)
  }
})

test_that("a constant image has every neighbor at least the center", {
  g <- matrix(0.3, 10, 10)

  expect_identical(which(lbp_compute(g, 8, 1, "default") > 0), 256L)
  expect_identical(which(lbp_compute(g, 8, 1, "riu2") > 0), 9L)
  expect_identical(which(lbp_compute(g, 8, 1, "uniform") > 0), 58L)
  expect_identical(which(lbp_compute(g, 8, 2.5, "uniform") > 0), 58L)
})

test_that("neighbors are compared counterclockwise from the right", {
  g <- matrix(c(1, 8, 4, 9, 5, 7, 3, 2, 6), 3, 3)

  # East 2, north 9, west 8 and south 7 around the center 5.
  expect_identical(lbp_bits(g, 4, 1), matrix(c(0L, 1L, 1L, 1L), 1))
  expect_identical(lbp_bin_of_bits(lbp_bits(g, 4, 1), "default"), 15L)
})

test_that("neighbors between pixels are linearly interpolated", {
  ramp <- matrix(rep(seq_len(8) / 10, each = 8), 8, 8)

  # A ramp that rises to the right is as bright as the center at 90 and 270
  # degrees, and brighter between 315 and 45 degrees.
  expect_identical(
    lbp_bits(ramp, 8, 1)[1, ],
    c(1L, 1L, 1L, 0L, 0L, 0L, 1L, 1L)
  )
  expect_identical(
    lbp_bits(ramp, 8, 2.5)[1, ],
    c(1L, 1L, 1L, 0L, 0L, 0L, 1L, 1L)
  )
  # A ramp that rises downwards, as bright as the center to the right and left.
  expect_identical(
    lbp_bits(t(ramp), 8, 1)[1, ],
    c(1L, 0L, 0L, 0L, 1L, 1L, 1L, 1L)
  )
})

test_that("the rim of ceiling(radius) pixels is left out", {
  g <- local_texture_matrix(12, 20)

  expect_shape(lbp_image(g, 8, 1, "uniform"), dim = c(10, 18))
  expect_shape(lbp_image(g, 8, 2, "uniform"), dim = c(8, 16))
  expect_shape(lbp_image(g, 8, 2.5, "uniform"), dim = c(6, 14))
  expect_null(lbp_image(g[1:2, ], 8, 1, "uniform"))
  expect_all_equal(lbp_compute(g[1:6, 1:6], 8, 3, "riu2"), NA_real_)
  expect_identical(sum(lbp_compute(g[1:7, 1:7], 8, 3, "riu2")), 1)
})

test_that("uniform patterns have their own bins", {
  p <- 8
  codes <- as.matrix(expand.grid(rep(list(0:1), p)))
  storage.mode(codes) <- "integer"
  changes <- rowSums(codes != codes[, c(2:p, 1)])

  bins <- lbp_bin_of_bits(codes, "uniform")

  expect_identical(range(bins), c(1L, 59L))
  expect_identical(sort(bins[changes <= 2]), 1:58)
  expect_all_equal(bins[changes > 2], 59L)
  expect_identical(
    lbp_bin_of_bits(
      rbind(
        rep(0L, 8),
        c(1L, 0L, 0L, 0L, 0L, 0L, 0L, 0L),
        c(0L, 0L, 1L, 0L, 0L, 0L, 0L, 0L),
        c(1L, 0L, 0L, 0L, 0L, 0L, 0L, 1L),
        rep(1L, 8),
        c(1L, 0L, 1L, 0L, 0L, 0L, 0L, 0L)
      ),
      "uniform"
    ),
    c(1L, 2L, 4L, 17L, 58L, 59L)
  )
})

test_that("riu2 bins count the ones of uniform patterns", {
  p <- 8
  codes <- as.matrix(expand.grid(rep(list(0:1), p)))
  storage.mode(codes) <- "integer"
  changes <- rowSums(codes != codes[, c(2:p, 1)])

  bins <- lbp_bin_of_bits(codes, "riu2")

  expect_identical(
    bins[changes <= 2],
    as.integer(rowSums(codes) + 1)[changes <= 2]
  )
  expect_all_equal(bins[changes > 2], 10L)
  expect_identical(
    lbp_bin_of_bits(
      rbind(
        c(1L, 1L, 0L, 0L, 0L, 0L, 0L, 0L),
        c(0L, 0L, 0L, 0L, 0L, 0L, 1L, 1L)
      ),
      "riu2"
    ),
    c(3L, 3L)
  )
})

test_that("riu2 does not change when the image is rotated by 90 degrees", {
  g <- local_texture_matrix(24, 24)
  rotated <- t(g[nrow(g):1, ])

  expect_identical(
    lbp_compute(g, 8, 1, "riu2"),
    lbp_compute(rotated, 8, 1, "riu2")
  )
  expect_identical(
    lbp_compute(g, 8, 2, "riu2"),
    lbp_compute(rotated, 8, 2, "riu2")
  )
  expect_gt(
    sum(abs(
      lbp_compute(g, 8, 1, "default") - lbp_compute(rotated, 8, 1, "default")
    )),
    0
  )
})

test_that("a radius too large for any image gives NA", {
  g <- local_texture_matrix(20, 20)

  expect_identical(lbp_compute(g, 8, 1e10), rep(NA_real_, 59))
})

test_that("features do not change with the brightness or contrast", {
  g <- local_texture_matrix(20, 20)

  expect_identical(lbp_compute(g), lbp_compute(g * 0.5 + 0.25))
})

test_that("a missing pixel gives NA for every feature", {
  g <- local_texture_matrix(20, 20)
  g[5, 5] <- NA

  expect_all_equal(lbp_compute(g), NA_real_)
  expect_length(lbp_compute(g), 59)
})

test_that("step_image_lbp() gives 59 columns by default", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, ncol = 60)
  expect_identical(
    names(res)[c(1, 2, 60)],
    c("y", "img_lbp_01", "img_lbp_59")
  )
  expect_equal(sum(res[-1]), 1, tolerance = 1e-12)
})

test_that("color images give the features of their gray conversion", {
  color <- local_texture_pixels(16, 16, channels = 3, phase = 1)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- lbp_compute(matrix(gray, 16, 16))
  expect_identical(unlist(res[-1], use.names = FALSE), expected)
})

test_that("arguments change the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(24, 24))),
    y = 1L
  )
  bake_lbp <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_lbp(img, ...) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_shape(bake_lbp(method = "riu2"), ncol = 1 + 10)
  expect_shape(bake_lbp(method = "default"), ncol = 1 + 256)
  expect_shape(bake_lbp(points = 12), ncol = 1 + 135)
  expect_shape(bake_lbp(points = 4, method = "riu2"), ncol = 1 + 6)
  expect_gt(sum(abs(bake_lbp(radius = 2)[-1] - bake_lbp()[-1])), 0)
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
    step_image_lbp(img, method = "riu2") |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 11))
  expect_all_equal(rowSums(res[-1]), 1)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 16, height = 16) |>
    step_image_lbp(path, method = "riu2") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("path_lbp_", sprintf("%02d", 1:10))))
  expect_all_equal(rowSums(res[-1]), 1)
})

test_that("every selected column gets its own features", {
  dat <- tibble::tibble(
    a = as_image(list(local_texture_pixels(16, 16))),
    b = as_image(list(local_texture_pixels(16, 24))),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_lbp(a, b, method = "riu2") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(
    names(res),
    c(
      "y",
      paste0("a_lbp_", sprintf("%02d", 1:10)),
      paste0("b_lbp_", sprintf("%02d", 1:10))
    )
  )
})

test_that("missing and unreadable images give NA for every column", {
  px <- local_texture_pixels(16, 16)
  dat <- tibble::tibble(img = as_image(list(px, NULL, px)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_shape(features, dim = c(3, 59))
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
    step_image_lbp(path) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_all_equal(is.na(unlist(features[2:4, ])), TRUE)
  expect_all_equal(is.na(unlist(features[1, ])), FALSE)
})

test_that("an image too small for the radius gives NA", {
  dat <- tibble::tibble(
    img = as_image(list(
      local_texture_pixels(5, 5),
      local_texture_pixels(7, 7)
    )),
    y = 1:2
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img, radius = 3, method = "riu2") |>
    prep() |>
    bake(new_data = NULL)

  expect_all_equal(is.na(unlist(res[1, -1])), TRUE)
  expect_equal(sum(res[2, -1]), 1, tolerance = 1e-12)
})

test_that("keep_original_cols keeps the image column", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_contains(names(res), "img")
  expect_shape(res, ncol = 61)
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img) |>
    prep()
  roles <- summary(prepped)

  expect_all_equal(
    roles$role[startsWith(roles$variable, "img_lbp")],
    "predictor"
  )
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_lbp(img, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
  expect_shape(res, ncol = 59)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_lbp(img, ...)
  }

  expect_snapshot(prep(rec(points = 3)), error = TRUE)
  expect_snapshot(prep(rec(points = 17)), error = TRUE)
  expect_snapshot(prep(rec(points = 8.5)), error = TRUE)
  expect_snapshot(prep(rec(radius = 0.5)), error = TRUE)
  expect_snapshot(prep(rec(radius = "a")), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
  expect_snapshot(rec(method = "ror"), error = TRUE)
})

test_that("a column without readable images has columns of NA", {
  none <- tibble::tibble(img = as_image(list(NULL, NULL)), y = 1:2)

  res <- recipe(y ~ img, data = none) |>
    step_image_lbp(img, method = "riu2") |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 11))
  expect_all_equal(is.na(unlist(res[-1])), TRUE)
})

test_that("tidy() lists the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img, method = "riu2", id = "l")
  expected <- tibble::tibble(
    terms = "img",
    value = paste0("lbp_", sprintf("%02d", 1:10)),
    id = "l"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    img_lbp_01 = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_lbp(img)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes the points and radius", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_lbp(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, c("points", "radius"))
  expect_identical(info$component, rep("step_image_lbp", 2))
  expect_identical(info$component_id, rep(rec$steps[[1]]$id, 2))
  expect_identical(
    purrr::map_chr(info$call_info, "fun"),
    c("image_lbp_points", "image_lbp_radius")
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
    step_image_lbp(img, points = tune::tune(), radius = tune::tune())

  expect_identical(tune::tunable(rec)$name, c("points", "radius"))

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 2
  )
  expect_identical(names(grid), c("points", "radius"))
  expect_identical(nrow(grid), 4L)

  finalized <- rec |>
    tune::finalize_recipe(list(points = 6L, radius = 2)) |>
    prep() |>
    bake(new_data = NULL)
  expect_shape(finalized, ncol = 1 + 33)
})

test_that("tidy() works for an untrained step that is tuned", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img, points = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
})

test_that("the tuning parameters have the right types and ranges", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::range_get(image_lbp_points()),
    list(lower = 4L, upper = 12L)
  )
  expect_identical(
    dials::range_get(image_lbp_radius()),
    list(lower = 1, upper = 4)
  )
  expect_identical(image_lbp_points()$type, "integer")
  expect_identical(image_lbp_radius()$type, "double")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_lbp(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_lbp()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_lbp(path)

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
    step_image_lbp() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_lbp()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_lbp(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 60))
  expect_shape(res1, dim = c(1, 60))
})

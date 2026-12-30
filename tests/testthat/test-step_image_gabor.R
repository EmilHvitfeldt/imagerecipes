test_that("the filter bank has the design of Manjunath and Ma", {
  design <- gabor_design(4, 6, 0.05, 0.4)

  expect_equal(design$center, c(0.05, 0.1, 0.2, 0.4), tolerance = 1e-12)
  expect_equal(design$theta, pi * (0:5) / 6, tolerance = 1e-12)
  expect_equal(
    design$sigma_u[[4]],
    0.4 / (3 * sqrt(2 * log(2))),
    tolerance = 1e-12
  )
  expect_equal(design$sigma_u[1:3] / design$sigma_u[2:4], rep(0.5, 3))
  expect_equal(design$sigma_v[1:3] / design$sigma_v[2:4], rep(0.5, 3))
})

test_that("neighboring filters meet at half their peak in frequency", {
  design <- gabor_design(4, 6, 0.05, 0.4)
  # Half way between the centers 0.2 and 0.4 in the sense of the design, the
  # point 2 * max / (a + 1) of the highest filter.
  meet <- 2 * 0.4 / 3
  at <- \(s) {
    gabor_transfer(
      meet,
      0,
      design$center[[s]],
      design$sigma_u[[s]],
      design$sigma_v[[s]],
      0
    )
  }

  expect_equal(at(4), 0.5, tolerance = 1e-12)
  expect_equal(at(3), 0.5, tolerance = 1e-12)
})

test_that("neighboring filters meet at half their peak in angle", {
  for (k in c(2, 4, 6, 8)) {
    design <- gabor_design(4, k, 0.05, 0.4)
    t <- tan(pi / (2 * k))
    u <- seq(0.01, 0.8, length.out = 40001)

    on_bisector <- gabor_transfer(
      u,
      u * t,
      design$center[[4]],
      design$sigma_u[[4]],
      design$sigma_v[[4]],
      0
    )

    expect_equal(max(on_bisector), 0.5, tolerance = 1e-6)
  }
})

test_that("the transfer function peaks at 1 at the center", {
  design <- gabor_design(3, 4, 0.05, 0.4)
  theta <- design$theta[[2]]

  expect_equal(
    gabor_transfer(
      0.1 * cos(theta),
      0.1 * sin(theta),
      0.1,
      design$sigma_u[[2]],
      design$sigma_v[[2]],
      theta
    ),
    1,
    tolerance = 1e-12
  )
})

test_that("a bank of one scale uses a factor of 2", {
  one <- gabor_design(1, 4, 0.05, 0.4)
  two <- gabor_design(2, 4, 0.2, 0.4)

  expect_identical(one$center, 0.4)
  expect_equal(one$sigma_u, two$sigma_u[[2]], tolerance = 1e-12)
})

test_that("frequencies are in the order of stats::fft()", {
  expect_identical(gabor_frequencies(4), c(0, 0.25, 0.5, -0.25))
  expect_identical(gabor_frequencies(5), c(0, 0.2, 0.4, -0.4, -0.2))
})

test_that("positions are mirrored without repeating the end pixels", {
  expect_identical(
    gabor_mirror(c(-1, 0, 1, 4, 5, 6, 7), 4L),
    c(3L, 2L, 1L, 4L, 3L, 2L, 1L)
  )
  expect_identical(gabor_mirror(-3:3, 1L), rep(1L, 7))
})

test_that("the transform size has no large prime factors", {
  expect_identical(
    purrr::map_int(c(1, 7, 11, 13, 17, 31, 64, 97), gabor_fft_size),
    c(1L, 8L, 12L, 15L, 18L, 32L, 64L, 100L)
  )
})

test_that("a constant image gives no response", {
  g <- matrix(0.3, 20, 24)

  expect_lt(max(abs(gabor_compute(g, 3, 4))), 1e-12)
})

test_that("a cosine wave responds in the filter that matches it", {
  stripes <- \(dx, dy, f) {
    outer(1:128, 1:128, \(row, col) cos(2 * pi * f * (dx * col - dy * row)))
  }
  response <- \(img, orientations) {
    r <- gabor_compute(img, 4, orientations, 0.05, 0.4, "mean")
    matrix(r, nrow = orientations)
  }
  peak <- \(m) as.vector(which(m == max(m), arr.ind = TRUE))

  # Orientation 0 is vertical stripes, at the third of four scales (0.2).
  vertical <- response(stripes(1, 0, 0.2), 6)
  expect_identical(peak(vertical), c(1L, 3L))
  expect_gt(max(vertical), 1.5 * max(vertical[-1, ]))
  expect_gt(max(vertical), 1.5 * max(vertical[, -3]))
  # 90 degrees is horizontal stripes.
  expect_identical(peak(response(stripes(0, 1, 0.2), 6)), c(4L, 3L))
  # 45 degrees is counterclockwise, so up and to the right.
  expect_identical(
    peak(response(stripes(1 / sqrt(2), 1 / sqrt(2), 0.2), 8)),
    c(3L, 3L)
  )
  expect_identical(
    peak(response(stripes(1 / sqrt(2), -1 / sqrt(2), 0.2), 8)),
    c(7L, 3L)
  )
  # The other frequencies go to the other scales.
  expect_identical(peak(response(stripes(1, 0, 0.1), 6)), c(1L, 2L))
  expect_identical(peak(response(stripes(1, 0, 0.4), 6)), c(1L, 4L))
})

test_that("a cosine wave of the center frequency has a magnitude of half its amplitude", {
  img <- outer(1:128, 1:128, \(row, col) 3 * cos(2 * pi * 0.2 * col))
  design <- gabor_design(4, 6, 0.05, 0.4)

  magnitude <- gabor_responses(img, design)[[13]]

  expect_equal(
    mean(magnitude[30:100, 30:100]),
    1.5,
    tolerance = 0.02
  )
})

test_that("features do not change with the brightness and scale with the contrast", {
  g <- local_texture_matrix(32, 32)
  base <- gabor_compute(g, 3, 4)

  expect_equal(gabor_compute(g + 0.5, 3, 4), base, tolerance = 1e-9)
  expect_equal(gabor_compute(g * 2, 3, 4), base * 2, tolerance = 1e-9)
})

test_that("features follow the order of the labels", {
  g <- local_texture_matrix(32, 32)

  all <- gabor_compute(g, 2, 3)
  means <- gabor_compute(g, 2, 3, statistics = "mean")
  sds <- gabor_compute(g, 2, 3, statistics = "sd")

  expect_length(all, 2 * 3 * 2)
  expect_identical(all[c(TRUE, FALSE)], means)
  expect_identical(all[c(FALSE, TRUE)], sds)
  expect_identical(
    gabor_labels(2, 3, c("mean", "sd")),
    c(
      "gabor_s1_o1_mean",
      "gabor_s1_o1_sd",
      "gabor_s1_o2_mean",
      "gabor_s1_o2_sd",
      "gabor_s1_o3_mean",
      "gabor_s1_o3_sd",
      "gabor_s2_o1_mean",
      "gabor_s2_o1_sd",
      "gabor_s2_o2_mean",
      "gabor_s2_o2_sd",
      "gabor_s2_o3_mean",
      "gabor_s2_o3_sd"
    )
  )
})

test_that("labels are zero-padded to the width of the largest number", {
  labels <- gabor_labels(10, 2, "mean")

  expect_identical(labels[[1]], "gabor_s01_o1_mean")
  expect_identical(labels[[20]], "gabor_s10_o2_mean")
})

test_that("a missing pixel gives NA for every feature", {
  g <- local_texture_matrix(32, 32)
  g[5, 5] <- NA

  expect_all_equal(gabor_compute(g, 2, 3), NA_real_)
  expect_length(gabor_compute(g, 2, 3), 12)
})

test_that("very small images give values and not an error", {
  expect_length(gabor_compute(matrix(c(0, 1), 1, 2), 2, 2), 8)
  expect_length(gabor_compute(matrix(0.5, 1, 1), 2, 2), 8)
  expect_all_equal(
    gabor_compute(matrix(0.5, 1, 1), 2, 2, statistics = "mean"),
    0
  )
})

test_that("step_image_gabor() gives 48 columns by default", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(32, 32))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, ncol = 49)
  expect_identical(
    names(res)[c(1, 2, 3, 49)],
    c("y", "img_gabor_s1_o1_mean", "img_gabor_s1_o1_sd", "img_gabor_s4_o6_sd")
  )
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("arguments change the columns and the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(32, 32))),
    y = 1L
  )
  bake_gabor <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_gabor(img, ...) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_shape(bake_gabor(scales = 2, orientations = 3), ncol = 1 + 12)
  expect_shape(bake_gabor(scales = 1, orientations = 2), ncol = 1 + 4)
  expect_named(
    bake_gabor(scales = 1, orientations = 2, statistics = "sd"),
    c("y", "img_gabor_s1_o1_sd", "img_gabor_s1_o2_sd")
  )
  expect_shape(bake_gabor(scales = 12, orientations = 2), ncol = 1 + 48)
  expect_contains(
    names(bake_gabor(scales = 12, orientations = 2)),
    c("img_gabor_s01_o1_mean", "img_gabor_s12_o2_sd")
  )
  expect_gt(
    sum(abs(bake_gabor(max_frequency = 0.3)[-1] - bake_gabor()[-1])),
    0
  )
})

test_that("color images give the features of their gray conversion", {
  color <- local_texture_pixels(24, 24, channels = 3, phase = 1)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img, scales = 2, orientations = 3) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- gabor_compute(matrix(gray, 24, 24), 2, 3)
  expect_identical(unlist(res[-1], use.names = FALSE), expected)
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
    step_image_gabor(img, scales = 2, orientations = 2) |>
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
    step_image_resize(path, width = 32, height = 32) |>
    step_image_gabor(path, scales = 1, orientations = 2, statistics = "mean") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "path_gabor_s1_o1_mean", "path_gabor_s1_o2_mean"))
  expect_lt(max(abs(unlist(res[-1]))), 1e-9)
})

test_that("every selected column gets its own features", {
  dat <- tibble::tibble(
    a = as_image(list(local_texture_pixels(16, 16))),
    b = as_image(list(local_texture_pixels(16, 24))),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_gabor(a, b, scales = 1, orientations = 2, statistics = "mean") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "a_gabor_s1_o1_mean",
      "a_gabor_s1_o2_mean",
      "b_gabor_s1_o1_mean",
      "b_gabor_s1_o2_mean"
    )
  )
})

test_that("missing and unreadable images give NA for every column", {
  px <- local_texture_pixels(16, 16)
  dat <- tibble::tibble(img = as_image(list(px, NULL, px)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img, scales = 2, orientations = 2) |>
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
    step_image_gabor(path, scales = 2, orientations = 2) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_all_equal(is.na(unlist(features[2:4, ])), TRUE)
  expect_all_equal(is.na(unlist(features[1, ])), FALSE)
})

test_that("keep_original_cols keeps the image column", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_gabor(
      img,
      scales = 1,
      orientations = 2,
      keep_original_cols = TRUE
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_contains(names(res), "img")
  expect_shape(res, ncol = 6)
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img, scales = 1, orientations = 2) |>
    prep()
  roles <- summary(prepped)

  expect_all_equal(
    roles$role[startsWith(roles$variable, "img_gabor")],
    "predictor"
  )
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_gabor(img, scales = 1, orientations = 2, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
  expect_shape(res, ncol = 4)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_gabor(img, ...)
  }

  expect_snapshot(prep(rec(scales = 0)), error = TRUE)
  expect_snapshot(prep(rec(scales = 2.5)), error = TRUE)
  expect_snapshot(prep(rec(orientations = 1)), error = TRUE)
  expect_snapshot(prep(rec(max_frequency = 0.6)), error = TRUE)
  expect_snapshot(prep(rec(min_frequency = 0)), error = TRUE)
  expect_snapshot(prep(rec(min_frequency = "a")), error = TRUE)
  expect_snapshot(
    prep(rec(min_frequency = 0.4, max_frequency = 0.1)),
    error = TRUE
  )
  expect_snapshot(
    prep(rec(min_frequency = 0.3, max_frequency = 0.3)),
    error = TRUE
  )
  expect_snapshot(rec(statistics = "median"), error = TRUE)
  expect_snapshot(rec(statistics = character()), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("one scale does not need the frequencies to be ordered", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_gabor(
      img,
      scales = 1,
      min_frequency = 0.5,
      max_frequency = 0.1
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, ncol = 13)
})

test_that("a column without readable images has columns of NA", {
  none <- tibble::tibble(img = as_image(list(NULL, NULL)), y = 1:2)

  res <- recipe(y ~ img, data = none) |>
    step_image_gabor(img, scales = 1, orientations = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 5))
  expect_all_equal(is.na(unlist(res[-1])), TRUE)
})

test_that("tidy() lists the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_gabor(
      img,
      scales = 1,
      orientations = 2,
      statistics = "mean",
      id = "g"
    )
  expected <- tibble::tibble(
    terms = "img",
    value = c("gabor_s1_o1_mean", "gabor_s1_o2_mean"),
    id = "g"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    img_gabor_s1_o1_mean = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_gabor(img, scales = 1, orientations = 2)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes the scales, orientations and highest frequency", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_gabor(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, c("scales", "orientations", "max_frequency"))
  expect_identical(info$component, rep("step_image_gabor", 3))
  expect_identical(info$component_id, rep(rec$steps[[1]]$id, 3))
  expect_identical(
    purrr::map_chr(info$call_info, "fun"),
    c(
      "image_gabor_scales",
      "image_gabor_orientations",
      "image_gabor_max_frequency"
    )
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
    step_image_gabor(
      img,
      scales = tune::tune(),
      orientations = tune::tune(),
      max_frequency = tune::tune()
    )

  expect_identical(
    tune::tunable(rec)$name,
    c("scales", "orientations", "max_frequency")
  )

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 2
  )
  expect_identical(names(grid), c("scales", "orientations", "max_frequency"))
  expect_identical(nrow(grid), 8L)

  finalized <- rec |>
    tune::finalize_recipe(list(
      scales = 2L,
      orientations = 3L,
      max_frequency = 0.3
    )) |>
    prep() |>
    bake(new_data = NULL)
  expect_shape(finalized, ncol = 1 + 12)
})

test_that("tidy() works for an untrained step that is tuned", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img, scales = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
})

test_that("the tuning parameters have the right types and ranges", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::range_get(image_gabor_scales()),
    list(lower = 2L, upper = 6L)
  )
  expect_identical(
    dials::range_get(image_gabor_orientations()),
    list(lower = 2L, upper = 8L)
  )
  expect_identical(
    dials::range_get(image_gabor_max_frequency()),
    list(lower = 0.2, upper = 0.5)
  )
  expect_identical(image_gabor_scales()$type, "integer")
  expect_identical(image_gabor_max_frequency()$type, "double")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_gabor(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_gabor()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_gabor(path)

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
    step_image_gabor() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_gabor()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_gabor(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 49))
  expect_shape(res1, dim = c(1, 49))
})

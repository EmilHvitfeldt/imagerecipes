test_that("the co-occurrence matrix counts pairs both ways round", {
  q <- matrix(
    c(0, 0, 1, 1, 0, 0, 1, 1, 0, 2, 2, 2, 2, 2, 3, 3),
    nrow = 4,
    byrow = TRUE
  )
  storage.mode(q) <- "integer"

  p <- glcm_matrix(q, 4, 1, c(0L, 1L))

  expect_identical(
    p * 24,
    matrix(
      c(4, 2, 1, 0, 2, 4, 0, 0, 1, 0, 6, 1, 0, 0, 1, 2),
      nrow = 4,
      byrow = TRUE
    )
  )
  expect_identical(p, t(p))
  expect_equal(sum(p), 1, tolerance = 1e-12)
})

test_that("the offsets give the four directions", {
  q <- matrix(c(0L, 1L, 0L, 1L, 0L, 1L, 0L, 1L, 0L), 3, 3)

  # A checkerboard: horizontal and vertical neighbors differ, diagonal ones don't.
  expect_identical(
    glcm_matrix(q, 2, 1, c(0L, 1L)),
    matrix(c(0, 0.5, 0.5, 0), 2)
  )
  expect_identical(
    glcm_matrix(q, 2, 1, c(-1L, 0L)),
    matrix(c(0, 0.5, 0.5, 0), 2)
  )
  expect_identical(
    glcm_matrix(q, 2, 1, c(-1L, 1L)),
    matrix(c(0.5, 0, 0, 0.5), 2)
  )
  expect_identical(
    glcm_matrix(q, 2, 1, c(-1L, -1L)),
    matrix(c(0.5, 0, 0, 0.5), 2)
  )
})

test_that("a distance that does not fit gives no matrix", {
  q <- matrix(0L, 4, 6)

  expect_null(glcm_matrix(q, 2, 4, c(-1L, 0L)))
  expect_null(glcm_matrix(q, 2, 6, c(0L, 1L)))
  expect_shape(glcm_matrix(q, 2, 5, c(0L, 1L)), dim = c(2, 2))
})

test_that("gray values are quantized into equal levels", {
  g <- matrix(c(0, 0.2499, 0.25, 0.5, 0.75, 1, 29 / 255, 1.5, -1), 3)

  expect_identical(
    as.vector(glcm_quantize(g, 4)),
    c(0L, 0L, 1L, 2L, 3L, 3L, 0L, 3L, 0L)
  )
  expect_identical(as.vector(glcm_quantize(matrix(29 / 255, 1, 1), 255)), 29L)
})

test_that("the features match the formulas on the 4 by 4 example", {
  q <- matrix(
    c(0, 0, 1, 1, 0, 0, 1, 1, 0, 2, 2, 2, 2, 2, 3, 3),
    nrow = 4,
    byrow = TRUE
  )
  storage.mode(q) <- "integer"
  p <- glcm_matrix(q, 4, 1, c(0L, 1L))
  i <- row(p) - 1
  j <- col(p) - 1
  mu <- sum(i * p)
  sigma <- sqrt(sum(p * (i - mu)^2))

  res <- glcm_props(p, glcm_features)

  expect_equal(
    res,
    c(
      sum(p * (i - j)^2),
      sum(p * abs(i - j)),
      sum(p / (1 + (i - j)^2)),
      sum(p^2),
      sqrt(sum(p^2)),
      sum(p * (i - mu) * (j - mu)) / sigma^2,
      -sum(p[p > 0] * log2(p[p > 0]))
    ),
    tolerance = 1e-12
  )
  # By hand: the pairs 0-1 and 1-0 (2 each) and 2-3 and 3-2 (1 each) differ by
  # 1, and 0-2 and 2-0 (1 each) by 2, so (4 + 2 + 2 * 4) / 24.
  expect_equal(res[[1]], 14 / 24, tolerance = 1e-12)
})

test_that("features of a matrix that is all one pair", {
  p <- matrix(c(0, 0, 0, 1), 2)

  expect_identical(
    glcm_props(p, glcm_features),
    c(0, 0, 1, 1, 1, 1, 0)
  )
})

test_that("features of alternating levels", {
  p <- matrix(c(0, 0.5, 0.5, 0), 2)

  expect_equal(
    glcm_props(p, glcm_features),
    c(1, 1, 0.5, 0.5, sqrt(0.5), -1, 1),
    tolerance = 1e-12
  )
})

test_that("the features are averaged over the four angles", {
  checker <- outer(1:6, 1:6, \(i, j) (i + j) %% 2)

  # Horizontal and vertical pairs always differ, and diagonal ones never do.
  expect_equal(
    glcm_compute(checker, 2, 1, c("contrast", "homogeneity")),
    c(0.5, 0.75),
    tolerance = 1e-12
  )
})

test_that("a constant image has a single co-occurrence", {
  g <- matrix(0.4, 8, 8)

  expect_equal(
    glcm_compute(g),
    c(0, 0, 1, 1, 1, 1, 0),
    tolerance = 1e-12
  )
})

test_that("features are returned in the order they are asked for", {
  g <- local_texture_matrix(16, 16)

  all <- glcm_compute(g)

  expect_length(all, 7)
  expect_identical(
    glcm_compute(g, features = c("entropy", "contrast")),
    all[c(7, 1)]
  )
})

test_that("angles without pairs are left out of the average", {
  g <- matrix(c(0, 1, 0, 1, 0, 1), 1, 6)

  expect_identical(glcm_compute(g, 2, 1, "contrast"), 1)
  expect_identical(glcm_compute(g, 2, 2, "contrast"), 0)
  expect_identical(glcm_compute(g, 2, 6, "contrast"), NA_real_)
})

test_that("a missing pixel gives NA for every feature", {
  g <- local_texture_matrix(16, 16)
  g[3, 3] <- NA

  expect_all_equal(glcm_compute(g), NA_real_)
  expect_length(glcm_compute(g), 7)
})

test_that("features do not change when the image is flipped", {
  g <- local_texture_matrix(16, 16)

  expect_equal(
    glcm_compute(g),
    glcm_compute(g[, ncol(g):1]),
    tolerance = 1e-12
  )
  expect_equal(glcm_compute(g), glcm_compute(t(g)), tolerance = 1e-12)
})

test_that("step_image_glcm() gives the seven features by default", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "img_glcm_contrast",
      "img_glcm_dissimilarity",
      "img_glcm_homogeneity",
      "img_glcm_asm",
      "img_glcm_energy",
      "img_glcm_correlation",
      "img_glcm_entropy"
    )
  )
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("features are selected and ordered", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img, features = c("entropy", "contrast")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "img_glcm_contrast", "img_glcm_entropy"))
})

test_that("color images give the features of their gray conversion", {
  color <- local_texture_pixels(16, 16, channels = 3, phase = 1)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- glcm_compute(matrix(gray, 16, 16))
  expect_identical(unlist(res[-1], use.names = FALSE), expected)
})

test_that("levels and distance change the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(24, 24))),
    y = 1L
  )
  bake_glcm <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_glcm(img, features = c("contrast", "entropy"), ...) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_gt(
    abs(
      bake_glcm(levels = 8)$img_glcm_contrast - bake_glcm()$img_glcm_contrast
    ),
    0
  )
  expect_gt(
    abs(
      bake_glcm(distance = 3)$img_glcm_entropy - bake_glcm()$img_glcm_entropy
    ),
    0
  )
  expect_lte(bake_glcm(levels = 4)$img_glcm_entropy, 4)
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
    step_image_glcm(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 8))
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 16, height = 16) |>
    step_image_glcm(path, features = "contrast") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "path_glcm_contrast"))
  expect_all_equal(res$path_glcm_contrast, 0)
})

test_that("every selected column gets its own features", {
  dat <- tibble::tibble(
    a = as_image(list(local_texture_pixels(16, 16))),
    b = as_image(list(local_texture_pixels(16, 24))),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_glcm(a, b, features = c("contrast", "asm")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "a_glcm_contrast", "a_glcm_asm", "b_glcm_contrast", "b_glcm_asm")
  )
})

test_that("missing and unreadable images give NA for every column", {
  px <- local_texture_pixels(16, 16)
  dat <- tibble::tibble(img = as_image(list(px, NULL, px)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_shape(features, dim = c(3, 7))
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
    step_image_glcm(path) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_all_equal(is.na(unlist(features[2:4, ])), TRUE)
  expect_all_equal(is.na(unlist(features[1, ])), FALSE)
})

test_that("an image smaller than the distance gives NA", {
  dat <- tibble::tibble(
    img = as_image(list(
      local_texture_pixels(3, 3),
      local_texture_pixels(8, 8)
    )),
    y = 1:2
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img, distance = 3, features = c("contrast", "energy")) |>
    prep() |>
    bake(new_data = NULL)

  expect_all_equal(is.na(unlist(res[1, -1])), TRUE)
  expect_all_equal(is.na(unlist(res[2, -1])), FALSE)
})

test_that("keep_original_cols keeps the image column", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_contains(names(res), "img")
  expect_shape(res, ncol = 9)
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img) |>
    prep()
  roles <- summary(prepped)

  expect_all_equal(
    roles$role[startsWith(roles$variable, "img_glcm")],
    "predictor"
  )
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_glcm(img, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
  expect_shape(res, ncol = 7)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_glcm(img, ...)
  }

  expect_snapshot(prep(rec(levels = 1)), error = TRUE)
  expect_snapshot(prep(rec(levels = 257)), error = TRUE)
  expect_snapshot(prep(rec(levels = 8.5)), error = TRUE)
  expect_snapshot(prep(rec(distance = 0)), error = TRUE)
  expect_snapshot(prep(rec(distance = "a")), error = TRUE)
  expect_snapshot(rec(features = "variance"), error = TRUE)
  expect_snapshot(rec(features = character()), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("a column without readable images has columns of NA", {
  none <- tibble::tibble(img = as_image(list(NULL, NULL)), y = 1:2)

  res <- recipe(y ~ img, data = none) |>
    step_image_glcm(img, features = c("contrast", "entropy")) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 3))
  expect_all_equal(is.na(unlist(res[-1])), TRUE)
})

test_that("tidy() lists the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img, features = c("contrast", "energy"), id = "g")
  expected <- tibble::tibble(
    terms = "img",
    value = c("glcm_contrast", "glcm_energy"),
    id = "g"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    img_glcm_contrast = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_glcm(img)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes the levels and distance", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_glcm(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, c("levels", "distance"))
  expect_identical(info$component, rep("step_image_glcm", 2))
  expect_identical(info$component_id, rep(rec$steps[[1]]$id, 2))
  expect_identical(
    purrr::map_chr(info$call_info, "fun"),
    c("image_glcm_levels", "image_glcm_distance")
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
    step_image_glcm(img, levels = tune::tune(), distance = tune::tune())

  expect_identical(tune::tunable(rec)$name, c("levels", "distance"))

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 2
  )
  expect_identical(names(grid), c("levels", "distance"))
  expect_identical(nrow(grid), 4L)

  finalized <- rec |>
    tune::finalize_recipe(list(levels = 8L, distance = 2L)) |>
    prep() |>
    bake(new_data = NULL)
  expect_shape(finalized, ncol = 8)
})

test_that("tidy() works for an untrained step that is tuned", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img, levels = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 7L)
})

test_that("the tuning parameters are integer parameters", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::range_get(image_glcm_levels()),
    list(lower = 4L, upper = 64L)
  )
  expect_identical(
    dials::range_get(image_glcm_distance()),
    list(lower = 1L, upper = 5L)
  )
  expect_identical(image_glcm_levels()$type, "integer")
  expect_identical(image_glcm_distance()$type, "integer")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_glcm(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_glcm()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_glcm(path)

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
    step_image_glcm() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_glcm()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_glcm(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 8))
  expect_shape(res1, dim = c(1, 8))
})

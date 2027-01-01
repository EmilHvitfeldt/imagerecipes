test_that("a constant image has no gradient", {
  expect_identical(sobel_magnitude(matrix(0.3, 6, 7)), matrix(0, 6, 7))
})

test_that("a straight black to white edge has a magnitude of 4 over sqrt(20)", {
  m <- sobel_magnitude(local_edge_matrix("vertical", 16))

  expect_equal(max(m), 4 / sqrt(20), tolerance = 1e-12)
  expect_equal(m[5, 8:9], rep(4 / sqrt(20), 2), tolerance = 1e-12)
  expect_identical(m[5, c(1:7, 10:16)], rep(0, 14))
})

test_that("horizontal and vertical edges give the same magnitude", {
  expect_equal(
    sobel_magnitude(local_edge_matrix("horizontal", 16)),
    t(sobel_magnitude(local_edge_matrix("vertical", 16))),
    tolerance = 1e-12
  )
})

test_that("the largest possible magnitude is 1", {
  gx <- c(-1, 0, 1, -2, 0, 2, -1, 0, 1)
  gy <- c(-1, -2, -1, 0, 0, 0, 1, 2, 1)
  patterns <- as.matrix(expand.grid(rep(list(0:1), 9)))

  expect_equal(
    max(sqrt((patterns %*% gx)^2 + (patterns %*% gy)^2)) /
      sobel_max_response,
    1,
    tolerance = 1e-12
  )
})

test_that("a ramp has a gradient in proportion to its slope", {
  m <- sobel_magnitude(ramp_x(32))

  expect_equal(m[5, 10], 8 * (1 / 32) / sobel_max_response, tolerance = 1e-12)
})

test_that("the gradient does not change with the brightness and scales with the contrast", {
  g <- local_texture_matrix(20, 20) * 0.5

  expect_equal(sobel_magnitude(g + 0.25), sobel_magnitude(g), tolerance = 1e-12)
  expect_equal(
    sobel_magnitude(g * 2),
    sobel_magnitude(g) * 2,
    tolerance = 1e-12
  )
})

test_that("the sobel density is the share of pixels from the threshold", {
  g <- local_edge_matrix("vertical", 16)

  expect_identical(edges_gray(g, "sobel", 0.5, "density"), 2 * 16 / 256)
  expect_identical(edges_gray(g, "sobel", 0.95, "density"), 0)
  expect_identical(edges_gray(g, "sobel", 0, "density"), 1)
})

test_that("the statistics are those of the magnitude", {
  g <- local_texture_matrix(20, 20)
  m <- as.numeric(sobel_magnitude(g))

  expect_equal(
    edges_gray(g, "sobel", 0.1, edge_statistics),
    c(
      mean(m),
      stats::sd(m),
      max(m),
      stats::median(m),
      unname(stats::quantile(m, 0.9)),
      mean(m >= 0.1)
    ),
    tolerance = 1e-12
  )
})

test_that("features follow the order of the labels", {
  g <- local_texture_matrix(20, 20)

  all <- edges_gray(g, "sobel", 0.1, edge_statistics)
  one <- edges_gray(g, "sobel", 0.1, "q90")

  expect_length(all, 6)
  expect_identical(all[[5]], one)
  expect_identical(
    edge_labels(edge_statistics),
    c(
      "edges_mean",
      "edges_sd",
      "edges_max",
      "edges_median",
      "edges_q90",
      "edges_density"
    )
  )
})

test_that("a constant image has no canny edges", {
  expect_identical(
    edges_gray(matrix(0.4, 8, 8), "canny", 0.1, "density"),
    0
  )
  expect_identical(canny_map(matrix(0, 8, 8), 0.1), matrix(FALSE, 8, 8))
})

test_that("canny draws a thin line at a step edge", {
  m <- canny_map(local_edge_matrix("vertical", 32), 0.1)

  expect_identical(which(m[16, ]), 16L)
  expect_identical(sum(m), 32L)
})

test_that("a higher canny threshold gives fewer edges", {
  g <- local_texture_matrix(32, 32)

  low <- edges_gray(g, "canny", 0.05, "density")
  high <- edges_gray(g, "canny", 0.5, "density")

  expect_gt(low, high)
})

test_that("canny only changes the density", {
  g <- local_texture_matrix(20, 20)
  stats <- setdiff(edge_statistics, "density")

  expect_identical(
    edges_gray(g, "canny", 0.1, stats),
    edges_gray(g, "sobel", 0.1, stats)
  )
  expect_gt(
    abs(
      edges_gray(g, "canny", 0.1, "density") -
        edges_gray(g, "sobel", 0.1, "density")
    ),
    0
  )
})

test_that("a missing pixel gives NA for every feature", {
  g <- local_texture_matrix(16, 16)
  g[5, 5] <- NA

  expect_all_equal(edges_gray(g, "sobel", 0.1, edge_statistics), NA_real_)
  expect_all_equal(edges_gray(g, "canny", 0.1, edge_statistics), NA_real_)
})

test_that("very small images give values and not an error", {
  expect_length(
    edges_gray(matrix(c(0, 1), 1, 2), "sobel", 0.1, edge_statistics),
    6
  )
  expect_identical(
    edges_gray(matrix(0.5, 1, 1), "canny", 0.1, c("mean", "density")),
    c(0, 0)
  )
  expect_length(
    edges_gray(matrix(c(0, 1), 1, 2), "canny", 0.1, edge_statistics),
    6
  )
})

test_that("step_image_edges() gives 6 columns by default", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(32, 32))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_edges(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "img_edges_mean",
      "img_edges_sd",
      "img_edges_max",
      "img_edges_median",
      "img_edges_q90",
      "img_edges_density"
    )
  )
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("arguments change the columns and the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(32, 32))),
    y = 1L
  )
  bake_edges <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_edges(img, ...) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_named(
    bake_edges(statistics = c("density", "mean")),
    c("y", "img_edges_mean", "img_edges_density")
  )
  expect_gt(
    abs(
      bake_edges(threshold = 0.3)$img_edges_density -
        bake_edges()$img_edges_density
    ),
    0
  )
  expect_gt(
    abs(
      bake_edges(method = "canny")$img_edges_density -
        bake_edges()$img_edges_density
    ),
    0
  )
})

test_that("color images give the features of their gray conversion", {
  color <- local_texture_pixels(24, 24, channels = 3, phase = 1)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_edges(img) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- edges_gray(matrix(gray, 24, 24), "sobel", 0.1, edge_statistics)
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
    step_image_edges(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, dim = c(2, 7))
  expect_all_equal(is.na(unlist(res[-1])), FALSE)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 32, height = 32) |>
    step_image_edges(path, statistics = "mean") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "path_edges_mean"))
  expect_all_equal(is.na(res$path_edges_mean), FALSE)
})

test_that("every selected column gets its own features", {
  dat <- tibble::tibble(
    a = as_image(list(local_texture_pixels(16, 16))),
    b = as_image(list(local_texture_pixels(16, 24))),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_edges(a, b, statistics = c("mean", "sd")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c("y", "a_edges_mean", "a_edges_sd", "b_edges_mean", "b_edges_sd")
  )
})

test_that("missing and unreadable images give NA for every column", {
  px <- local_texture_pixels(16, 16)
  dat <- tibble::tibble(img = as_image(list(px, NULL, px)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_edges(img) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_shape(features, dim = c(3, 6))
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
    step_image_edges(path) |>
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
    step_image_edges(img, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_contains(names(res), "img")
  expect_shape(res, ncol = 8)
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = dat) |>
    step_image_edges(img) |>
    prep()
  roles <- summary(prepped)

  expect_all_equal(
    roles$role[startsWith(roles$variable, "img_edges")],
    "predictor"
  )
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_edges(img, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
  expect_shape(res, ncol = 6)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_edges(img, ...)
  }

  expect_snapshot(prep(rec(threshold = 1.5)), error = TRUE)
  expect_snapshot(prep(rec(threshold = -0.1)), error = TRUE)
  expect_snapshot(prep(rec(threshold = "a")), error = TRUE)
  expect_snapshot(rec(method = "prewitt"), error = TRUE)
  expect_snapshot(rec(statistics = "range"), error = TRUE)
  expect_snapshot(rec(statistics = character()), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("a column without readable images has columns of NA", {
  none <- tibble::tibble(img = as_image(list(NULL, NULL)), y = 1:2)

  res <- recipe(y ~ img, data = none) |>
    step_image_edges(img, statistics = c("mean", "density")) |>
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
    step_image_edges(img, statistics = c("mean", "density"), id = "e")
  expected <- tibble::tibble(
    terms = "img",
    value = c("edges_mean", "edges_density"),
    id = "e"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    img_edges_mean = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_edges(img)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes the threshold", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edges(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "threshold")
  expect_identical(info$component, "step_image_edges")
  expect_identical(info$component_id, rec$steps[[1]]$id)
  expect_identical(
    purrr::map_chr(info$call_info, "fun"),
    "image_edge_threshold"
  )
})

test_that("the threshold can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_edges(img, threshold = tune::tune())

  expect_identical(tune::tunable(rec)$name, "threshold")

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 3
  )
  expect_identical(names(grid), "threshold")
  expect_identical(nrow(grid), 3L)

  finalized <- rec |>
    tune::finalize_recipe(list(threshold = 0.2)) |>
    prep() |>
    bake(new_data = NULL)
  expect_shape(finalized, ncol = 7)
})

test_that("the tuning parameter has the right type and range", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::range_get(image_edge_threshold()),
    list(lower = 0.02, upper = 0.5)
  )
  expect_identical(image_edge_threshold()$type, "double")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edges(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edges()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_edges(path)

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
    step_image_edges() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edges()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_edges(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_edges(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 7))
  expect_shape(res1, dim = c(1, 7))
})

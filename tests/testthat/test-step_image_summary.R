test_that("step_image_summary() computes the statistics of a gray image", {
  px <- array(as.raw(c(0, 51, 102, 153, 204, 255)), dim = c(2, 3, 1))
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_summary(img, probs = c(0.1, 0.5, 0.9)) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "img_gray_mean",
      "img_gray_sd",
      "img_gray_p10",
      "img_gray_p50",
      "img_gray_p90",
      "img_gray_entropy"
    )
  )
  expect_equal(res$img_gray_mean, 0.5, tolerance = 1e-8)
  expect_equal(res$img_gray_sd, sd(0:5) / 5, tolerance = 1e-8)
  expect_equal(res$img_gray_p10, 0.1, tolerance = 1e-8)
  expect_equal(res$img_gray_p50, 0.5, tolerance = 1e-8)
  expect_equal(res$img_gray_p90, 0.9, tolerance = 1e-8)
  expect_equal(res$img_gray_entropy, log2(6), tolerance = 1e-8)
})

test_that("color images give one set of columns per channel", {
  px <- local_pixels_channels(3)
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_summary(img, stats = c("mean", "sd")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "img_r_mean",
      "img_r_sd",
      "img_g_mean",
      "img_g_sd",
      "img_b_mean",
      "img_b_sd"
    )
  )
  expect_equal(
    unlist(res[c("img_r_mean", "img_g_mean", "img_b_mean")], use.names = FALSE),
    apply(px, 3, \(x) mean(as.integer(x))) / 255,
    tolerance = 1e-8
  )
})

test_that("every selected column is summarized", {
  px <- local_pixels_channels(1)
  dat <- tibble::tibble(
    a = as_image(list(px)),
    b = as_image(list(px)),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_summary(a, b, stats = "mean") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "a_gray_mean", "b_gray_mean"))
})

test_that("stats picks the feature families", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  names_for <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_summary(img, ...) |>
      prep() |>
      bake(new_data = NULL) |>
      names()
  }

  expect_identical(names_for(stats = "mean"), c("y", "img_gray_mean"))
  expect_identical(
    names_for(stats = "percentile", probs = 0.5),
    c("y", "img_gray_p50")
  )
  expect_identical(
    names_for(stats = c("entropy", "sd")),
    c("y", "img_gray_sd", "img_gray_entropy")
  )
})

test_that("percentile names are padded to the same width", {
  expect_identical(percentile_names(c(0.05, 0.5)), c("p05", "p50"))
  expect_identical(percentile_names(c(1, 0.5)), c("p050", "p100"))
  expect_identical(percentile_names(c(0.5, 0.025)), c("p02_5", "p50"))
  expect_identical(percentile_names(numeric()), character())
})

test_that("probs are sorted in the columns and the step", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  prepped <- recipe(y ~ img, data = dat) |>
    step_image_summary(img, stats = "percentile", probs = c(0.9, 0.1)) |>
    prep()

  expect_identical(
    names(bake(prepped, new_data = NULL)),
    c("y", "img_gray_p10", "img_gray_p90")
  )
  expect_identical(prepped$steps[[1]]$probs, c(0.1, 0.9))
})

test_that("an image with one pixel has no standard deviation", {
  px <- array(as.raw(c(10, 20, 30)), dim = c(1, 1, 3))

  expect_identical(
    summary_one(px, stats = c("mean", "sd"), probs = 0.5)[c(2, 4, 6)],
    rep(NA_real_, 3)
  )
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
    step_image_summary(path) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_identical(nrow(res), 4L)
  expect_identical(ncol(features), 18L)
  expect_all_equal(unlist(features[1, ]) |> is.na(), FALSE)
  expect_all_equal(unlist(features[2:4, ]) |> is.na(), TRUE)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  kept <- rec |>
    step_image_summary(path, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)
  dropped <- rec |>
    step_image_summary(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(format(kept$path), paste0("ref: img0", 1:3, ".png"))
  expect_false("path" %in% names(dropped))
})

test_that("the new columns are predictors", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  prepped <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_summary(path, stats = "mean") |>
    prep()
  roles <- summary(prepped)

  expect_identical(
    roles$role[roles$variable %in% c("path_r_mean", "path_g_mean")],
    c("predictor", "predictor")
  )
})

test_that("statistics apply the recorded normalization", {
  a <- local_pixels_channels(3)
  b <- array(rev(a), dim = dim(a))
  dat <- tibble::tibble(img = as_image(list(a, b)), y = 1:2)
  rec <- recipe(y ~ img, data = dat)
  stats <- c("mean", "entropy")

  plain <- rec |>
    step_image_summary(img, stats = stats) |>
    prep() |>
    bake(new_data = NULL)
  normalized <- rec |>
    step_image_normalize(img) |>
    step_image_summary(img, stats = stats) |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(mean(normalized$img_r_mean), 0, tolerance = 1e-8)
  expect_false(isTRUE(all.equal(plain$img_r_mean, normalized$img_r_mean)))
  expect_equal(normalized$img_r_entropy, plain$img_r_entropy, tolerance = 1e-8)
})

test_that("a constant channel has an entropy of 0", {
  px <- array(as.raw(rep(100, 6)), dim = c(2, 3, 1))

  expect_identical(summary_one(px, stats = "entropy", probs = 0.5), 0)
})

test_that("images are coerced to the contract", {
  color <- local_image_files(2)
  gray <- local_gray_files(2)
  prepped <- recipe(~path, data = tibble::tibble(path = color)) |>
    step_image_read(path) |>
    step_image_summary(path, stats = "mean", coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = tibble::tibble(path = gray)),
    class = "imagerecipes_contract_coerced"
  )
  expect_named(res, c("path_r_mean", "path_g_mean", "path_b_mean"))
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_summary(img, ...)
  }

  expect_snapshot(rec(stats = "median"), error = TRUE)
  expect_snapshot(rec(stats = character()), error = TRUE)
  expect_snapshot(prep(rec(probs = 1.5)), error = TRUE)
  expect_snapshot(prep(rec(probs = c(0.5, 0.5))), error = TRUE)
  expect_snapshot(prep(rec(probs = "a")), error = TRUE)
  expect_snapshot(prep(rec(probs = NULL)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("prep() checks stats on an edited step", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_summary(img)
  rec$steps[[1]]$stats <- "median"

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tidy() lists the features before and after prep()", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_summary(
      img,
      stats = c("mean", "percentile"),
      probs = 0.5,
      id = "s"
    )

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "img",
      value = c("mean", "p50"),
      channel = NA_character_,
      id = "s"
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "img",
      value = rep(c("mean", "p50"), 3),
      channel = rep(c("r", "g", "b"), each = 2),
      id = "s"
    )
  )
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    img_gray_mean = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_summary(img, stats = "mean")

  expect_snapshot(prep(rec), error = TRUE)
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_summary(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_summary()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_summary(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_summary() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_summary()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_summary(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  px <- local_pixels_channels(3)
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_summary(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_identical(nrow(res0), 0L)
  expect_identical(ncol(res0), 19L)
  expect_identical(nrow(res1), 1L)
  expect_identical(ncol(res1), 19L)
})

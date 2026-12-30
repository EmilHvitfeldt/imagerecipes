norm_recipe <- function(paths, ...) {
  dat <- tibble::tibble(path = paths, y = seq_along(paths))
  recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 8, height = 8)
}

test_that("channel constants match the mean and population sd of the pixels", {
  paths <- local_image_files(4)
  rec <- norm_recipe(paths) |> step_image_normalize(path) |> prep()
  stats <- rec$steps[[3]]$stats$path
  px <- purrr::map(
    vctrs::vec_data(bake(norm_recipe(paths) |> prep(), NULL)$path),
    \(p) matrix(pixels_as_double(p), ncol = 3)
  )
  m <- do.call(rbind, px)

  expect_equal(stats$mean, colMeans(m), tolerance = 1e-12)
  expect_equal(stats$sd, nonzero_sd(population_sd(m)), tolerance = 1e-12)
})

test_that("the merged moments equal the pooled moments", {
  set.seed(1)
  parts <- list(
    matrix(runif(30), ncol = 3),
    matrix(runif(12), ncol = 3),
    matrix(runif(60), ncol = 3)
  )
  merged <- Reduce(
    merge_moments,
    purrr::map(parts, \(m) {
      list(
        n = nrow(m),
        mean = colMeans(m),
        m2 = colSums(sweep(m, 2, colMeans(m))^2)
      )
    }),
    list(n = 0, mean = rep(0, 3), m2 = rep(0, 3))
  )
  pooled <- do.call(rbind, parts)

  expect_equal(merged$mean, colMeans(pooled), tolerance = 1e-12)
  expect_equal(
    sqrt(merged$m2 / merged$n),
    population_sd(pooled),
    tolerance = 1e-12
  )
})

test_that("a near-constant channel does not give NaN", {
  px <- array(0.1 + 1e-12 * seq_len(48), dim = c(4, 4, 3))
  dat <- tibble::tibble(img = as_image(list(px, px)), y = 1:2)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img) |>
    prep()
  stats <- rec$steps[[1]]$stats$img

  expect_false(anyNA(stats$sd))
  expect_all_equal(stats$sd, 1)
})

test_that("a constant channel is centered but not scaled", {
  paths <- local_image_files(3)
  x <- bake(
    norm_recipe(paths) |> step_image_normalize(path) |> prep(),
    NULL
  )$path
  constant <- as_image(list(array(0.25, dim = c(2, 2, 3))))
  dat <- tibble::tibble(img = rep(constant, 2), y = 1:2)
  out <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img) |>
    prep() |>
    bake(NULL)

  expect_all_equal(as.vector(image_array(out$img)), 0)
  expect_identical(image_norm(out$img)$sd, c(1, 1, 1))
  expect_s3_class(x, "imagerecipes_image")
})

test_that("missing and unreadable images are ignored when estimating", {
  paths <- local_image_files(3)
  broken <- local_broken_file()
  dat <- tibble::tibble(path = c(paths, broken, NA), y = 1:5)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_normalize(path) |>
    prep()
  clean <- recipe(y ~ path, data = dat[1:3, ]) |>
    step_image_read(path) |>
    step_image_normalize(path) |>
    prep()

  expect_identical(rec$steps[[2]]$stats, clean$steps[[2]]$stats)
  expect_identical(
    is.na(bake(rec, NULL)$path),
    c(FALSE, FALSE, FALSE, FALSE, TRUE)
  )
})

test_that("a column without readable images gets neutral constants", {
  dat <- tibble::tibble(path = c(NA_character_, NA), y = 1:2)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_normalize(path) |>
    prep()

  expect_identical(
    rec$steps[[2]]$stats$path,
    list(mean = c(0, 0, 0), sd = c(1, 1, 1))
  )
})

test_that("method = 'image' standardizes each image on its own", {
  px1 <- array(runif(48), dim = c(4, 4, 3))
  px2 <- array(runif(48, 0.5, 1), dim = c(4, 4, 3))
  dat <- tibble::tibble(img = as_image(list(px1, px2)), y = 1:2)
  out <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "image") |>
    prep() |>
    bake(NULL)
  arr <- image_array(out$img)

  expect_identical(image_norm(out$img), list(per_image = TRUE))
  for (i in 1:2) {
    m <- matrix(arr[i, , , ], ncol = 3)
    expect_equal(colMeans(m), rep(0, 3), tolerance = 1e-12)
    expect_equal(population_sd(m), rep(1, 3), tolerance = 1e-12)
  }
})

test_that("method = 'image' leaves a constant image finite", {
  dat <- tibble::tibble(
    img = as_image(list(array(0.5, dim = c(2, 2, 3)))),
    y = 1
  )
  out <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "image") |>
    prep() |>
    bake(NULL)

  expect_all_equal(as.vector(image_array(out$img)), 0)
})

test_that("method = 'scale' records a neutral norm per channel", {
  gray <- tibble::tibble(img = as_image(list(local_pixels_channels(1))), y = 1)
  color <- tibble::tibble(img = as_image(list(local_pixels_channels(3))), y = 1)
  bake_norm <- function(dat) {
    out <- recipe(y ~ img, data = dat) |>
      step_image_normalize(img, method = "scale") |>
      prep() |>
      bake(NULL)
    image_norm(out$img)
  }

  expect_identical(bake_norm(gray), list(mean = 0, sd = 1))
  expect_identical(bake_norm(color), list(mean = rep(0, 3), sd = rep(1, 3)))
})

test_that("presets record the constants of the encoder", {
  dat <- tibble::tibble(img = as_image(list(local_pixels_channels(3))), y = 1)
  for (method in c("imagenet", "clip")) {
    out <- recipe(y ~ img, data = dat) |>
      step_image_normalize(img, method = method) |>
      prep() |>
      bake(NULL)

    expect_identical(image_norm(out$img), norm_presets()[[method]])
  }
})

test_that("presets are applied when the pixels are used", {
  px <- local_pixels_channels(3)
  dat <- tibble::tibble(img = as_image(list(px)), y = 1)
  out <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "imagenet") |>
    prep() |>
    bake(NULL)
  expected <- pixels_as_double(px)
  preset <- norm_presets()$imagenet
  for (k in 1:3) {
    expected[,, k] <- (expected[,, k] - preset$mean[[k]]) / preset$sd[[k]]
  }

  expect_equal(
    image_array(out$img)[1, , , ],
    as.vector(expected) |> array(dim(px)),
    tolerance = 1e-12
  )
})

test_that("presets error for a grayscale contract", {
  dat <- tibble::tibble(img = as_image(list(local_pixels_channels(1))), y = 1)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img, method = "clip")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("references stay references and pixels keep their depth", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)
  read <- recipe(y ~ path, data = dat) |> step_image_read(path)

  on_refs <- read |> step_image_normalize(path) |> prep() |> bake(NULL)
  on_pixels <- norm_recipe(paths) |>
    step_image_normalize(path) |>
    prep() |>
    bake(NULL)

  expect_identical(format(on_refs$path), paste0("ref: img0", 1:3, ".png"))
  expect_all_equal(format(on_pixels$path), "px: 8x8x3 u8")
  expect_named(image_norm(on_pixels$path), c("mean", "sd"))
})

test_that("summary steps apply the recorded normalization", {
  paths <- local_image_files(4)
  out <- norm_recipe(paths) |>
    step_image_normalize(path) |>
    step_image_summary(path, stats = "mean") |>
    prep() |>
    bake(new_data = NULL)

  expect_equal(mean(out$path_r_mean), 0, tolerance = 1e-8)
  expect_equal(mean(out$path_g_mean), 0, tolerance = 1e-8)
  expect_equal(mean(out$path_b_mean), 0, tolerance = 1e-8)
})

test_that("a column that is already normalized errors", {
  paths <- local_image_files(2)
  rec <- norm_recipe(paths) |>
    step_image_normalize(path) |>
    step_image_normalize(path, method = "scale")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("image vectors with different normalizations do not combine", {
  paths <- local_image_files(2)
  a <- image_ref(paths[[1]])
  b <- new_image(
    vctrs::vec_data(a),
    norm = list(mean = c(0, 0, 0), sd = c(1, 1, 1))
  )

  expect_snapshot(vctrs::vec_c(a, b), error = TRUE)
})

test_that("skip = TRUE leaves the column alone when baking new data", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  rec <- norm_recipe(paths) |>
    step_image_normalize(path, skip = TRUE) |>
    prep()

  expect_null(image_norm(bake(rec, new_data = dat)$path))
  expect_false(is.null(image_norm(bake(rec, new_data = NULL)$path)))
})

test_that("method is checked", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png"))

  expect_snapshot(
    step_image_normalize(rec, path, method = "zscore"),
    error = TRUE
  )
})

test_that("tidy() works", {
  paths <- local_image_files(3)
  rec <- norm_recipe(paths) |> step_image_normalize(path, id = "norm")
  untrained <- tidy(rec, number = 3)
  trained <- tidy(prep(rec), number = 3)
  per_image <- tidy(
    prep(norm_recipe(paths) |> step_image_normalize(path, method = "image")),
    number = 3
  )

  expect_identical(untrained$terms, "path")
  expect_identical(untrained$method, "channel")
  expect_identical(is.na(untrained$mean), TRUE)
  expect_identical(trained$channel, c("r", "g", "b"))
  expect_identical(trained$method, rep("channel", 3))
  expect_identical(trained$id, rep("norm", 3))
  expect_identical(nrow(per_image), 1L)
  expect_identical(per_image$mean, NA_real_)
})

test_that("tidy() uses the gray channel name", {
  dat <- tibble::tibble(img = as_image(list(local_pixels_channels(1))), y = 1)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img) |>
    prep()

  expect_identical(tidy(rec, number = 1)$channel, "gray")
})

# Infrastructure ---------------------------------------------------------------

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_normalize(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty printing", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_normalize()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_normalize()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_pixels_channels(1))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = as_image(list(local_pixels_channels(3))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_normalize(img) |>
    prep()

  expect_identical(nrow(bake(rec, new_data = dat[0, ])), 0L)
  expect_identical(nrow(bake(rec, new_data = dat[1, ])), 1L)
})

test_that("printing", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_normalize(path)

  expect_snapshot(print(rec))
})

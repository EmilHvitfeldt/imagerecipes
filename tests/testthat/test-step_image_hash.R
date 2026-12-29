test_that("the difference hash is 1 where a pixel is brighter than its left neighbor", {
  expect_identical(hash_compute(ramp_x(), "difference", 8), rep(1L, 64))
  expect_identical(hash_compute(ramp_y(), "difference", 8), rep(0L, 64))
  expect_identical(hash_compute(1 - ramp_x(), "difference", 8), rep(0L, 64))
})

test_that("the average hash is 1 where a pixel is brighter than the mean", {
  expect_identical(
    hash_compute(ramp_x(), "average", 8),
    rep(c(0L, 0L, 0L, 0L, 1L, 1L, 1L, 1L), 8)
  )
  expect_identical(
    hash_compute(ramp_y(), "average", 8),
    rep(c(0L, 1L), each = 32)
  )
})

test_that("the wavelet hash is 1 where the low-pass band is above its median", {
  expect_identical(
    hash_compute(ramp_x(), "wavelet", 8),
    rep(c(0L, 0L, 0L, 0L, 1L, 1L, 1L, 1L), 8)
  )
  expect_identical(
    hash_compute(ramp_y(), "wavelet", 8),
    rep(c(0L, 1L), each = 32)
  )
})

test_that("the perceptual hash follows the low frequencies", {
  grid <- \(m) matrix(hash_compute(m, "perceptual", 8), nrow = 8, byrow = TRUE)

  # A ramp along x loads on the first horizontal frequency, with the sign of the
  # slope. The first coefficient is the mean brightness.
  expect_identical(grid(ramp_x())[1, 1:2], c(1L, 0L))
  expect_identical(grid(1 - ramp_x())[1, 1:2], c(1L, 1L))
  expect_identical(grid(ramp_y())[1:2, 1], c(1L, 0L))
  expect_identical(grid(1 - ramp_y())[1:2, 1], c(1L, 1L))
})

test_that("every method gives size^2 bits of 0 and 1", {
  m <- local_texture_matrix()
  for (method in hash_methods) {
    for (size in c(2L, 5L, 8L)) {
      bits <- hash_compute(m, method, size)
      expect_identical(typeof(bits), "integer")
      expect_identical(length(bits), size * size)
      expect_in(bits, 0:1)
    }
  }
})

test_that("a constant image gives all zero bits, except the perceptual DC bit", {
  m <- matrix(0.37, 32, 32)
  for (method in setdiff(hash_methods, "perceptual")) {
    expect_all_equal(hash_compute(m, method, 8), 0L)
  }
  phash <- hash_compute(m, "perceptual", 8)
  expect_identical(phash[[1]], 1L)
  expect_all_equal(phash[-1], 0L)
  expect_all_equal(hash_compute(matrix(0, 32, 32), "perceptual", 8), 0L)
})

test_that("hashes do not change with brightness and contrast", {
  m <- local_texture_matrix()
  for (method in hash_methods) {
    expect_identical(
      hash_compute(m * 0.5 + 0.2, method, 8),
      hash_compute(m, method, 8)
    )
  }
})

test_that("hashes do not change when the image is scaled up", {
  m <- local_texture_matrix()
  big <- kronecker(m, matrix(1, 2, 2))
  for (method in c("average", "perceptual", "wavelet")) {
    expect_identical(hash_compute(big, method, 8), hash_compute(m, method, 8))
  }
})

test_that("different images give different hashes", {
  a <- local_texture_matrix(phase = 0)
  b <- local_texture_matrix(phase = 2)
  for (method in hash_methods) {
    expect_gt(sum(hash_compute(a, method, 8) != hash_compute(b, method, 8)), 0L)
  }
})

test_that("labels are zero-padded and named by hash", {
  expect_identical(hash_labels("difference", 2, "bits"), paste0("dhash_", 1:4))
  expect_identical(
    hash_labels("average", 4, "bits"),
    paste0("ahash_", sprintf("%02d", 1:16))
  )
  expect_identical(hash_labels("perceptual", 8, "string"), "phash")
  expect_identical(hash_names("img", "wavelet", 2, "bits")[1], "img_whash_1")
})

test_that("step_image_hash() gives size^2 integer columns", {
  dat <- tibble::tibble(
    img = as_image(list(
      local_texture_pixels(phase = 0),
      local_texture_pixels(phase = 2)
    )),
    y = 1:2
  )
  res <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, size = 4) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("img_dhash_", sprintf("%02d", 1:16))))
  expect_all_equal(
    vapply(res[-1], typeof, character(1), USE.NAMES = FALSE),
    "integer"
  )
  expect_identical(
    unlist(res[1, -1], use.names = FALSE),
    hash_compute(local_texture_matrix(phase = 0), "difference", 4)
  )
  expect_identical(
    unlist(res[2, -1], use.names = FALSE),
    hash_compute(local_texture_matrix(phase = 2), "difference", 4)
  )
})

test_that("each method is named by its hash", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  for (method in hash_methods) {
    res <- recipe(y ~ img, data = dat) |>
      step_image_hash(img, method = method, size = 2) |>
      prep() |>
      bake(new_data = NULL)
    expect_named(res, c("y", paste0("img_", hash_prefixes[[method]], "_", 1:4)))
  }
})

test_that("color images are hashed as gray", {
  gray <- tibble::tibble(
    img = as_image(list(local_texture_pixels(channels = 1))),
    y = 1L
  )
  color <- tibble::tibble(
    img = as_image(list(local_texture_pixels(channels = 3))),
    y = 1L
  )
  hash <- function(dat) {
    recipe(y ~ img, data = dat) |>
      step_image_hash(img, method = "average") |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_identical(hash(color), hash(gray))
})

test_that("output = 'string' gives the bits as one string", {
  dat <- tibble::tibble(
    img = as_image(list(
      local_texture_pixels(phase = 0),
      local_texture_pixels(phase = 2)
    )),
    y = 1:2
  )
  rec <- recipe(y ~ img, data = dat)
  bits <- rec |>
    step_image_hash(img, method = "average", size = 3) |>
    prep() |>
    bake(new_data = NULL)
  string <- rec |>
    step_image_hash(img, method = "average", size = 3, output = "string") |>
    prep() |>
    bake(new_data = NULL)

  expect_named(string, c("y", "img_ahash"))
  expect_identical(
    string$img_ahash,
    do.call(paste0, unname(as.list(bits[-1])))
  )
  expect_identical(nchar(string$img_ahash), c(9L, 9L))
})

test_that("images of different sizes get hashes of the same length", {
  dat <- tibble::tibble(
    img = as_image(list(
      local_texture_pixels(20, 30),
      local_texture_pixels(64, 48),
      local_texture_pixels(5, 5)
    )),
    y = 1:3
  )
  res <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, size = 4) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(dim(res), c(3L, 17L))
  expect_identical(sum(is.na(res)), 0L)
})

test_that("missing, NA and broken images give NA for every column", {
  paths <- c(
    local_image_files(1),
    "does-not-exist.png",
    NA,
    local_broken_file()
  )
  dat <- tibble::tibble(path = paths, y = 1:4)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  bits <- rec |>
    step_image_hash(path, size = 3) |>
    prep() |>
    bake(new_data = NULL)
  string <- rec |>
    step_image_hash(path, size = 3, output = "string") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(dim(bits), c(4L, 10L))
  expect_all_equal(is.na(unlist(bits[1, -1])), FALSE)
  expect_all_equal(is.na(unlist(bits[2:4, -1])), TRUE)
  expect_identical(is.na(string$path_dhash), c(FALSE, TRUE, TRUE, TRUE))
  expect_identical(typeof(string$path_dhash), "character")
})

test_that("a column without any readable image still gets columns", {
  dat <- tibble::tibble(path = c(NA_character_, "does-not-exist.png"), y = 1:2)
  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_hash(path, size = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("path_dhash_", 1:4)))
  expect_all_equal(is.na(unlist(res[-1])), TRUE)
})

test_that("references are decoded without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  kept <- rec |>
    step_image_hash(path, size = 2, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)
  dropped <- rec |>
    step_image_hash(path, size = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(format(kept$path), paste0("ref: img0", 1:3, ".png"))
  expect_named(dropped, c("y", paste0("path_dhash_", 1:4)))
})

test_that("every selected column is hashed", {
  dat <- tibble::tibble(
    a = as_image(list(local_texture_pixels())),
    b = as_image(list(local_texture_pixels(phase = 2))),
    y = 1L
  )
  res <- recipe(y ~ a + b, data = dat) |>
    step_image_hash(a, b, size = 2) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("a_dhash_", 1:4), paste0("b_dhash_", 1:4)))
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  roles <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, size = 2) |>
    prep() |>
    summary()

  expect_identical(
    roles$role[roles$variable %in% c("img_dhash_1", "img_dhash_4")],
    c("predictor", "predictor")
  )
})

test_that("images are coerced to the contract", {
  color <- local_image_files(2)
  gray <- local_gray_files(2)
  prepped <- recipe(~path, data = tibble::tibble(path = color)) |>
    step_image_read(path) |>
    step_image_hash(path, size = 2, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = tibble::tibble(path = gray)),
    class = "imagerecipes_contract_coerced"
  )
  expect_identical(ncol(res), 4L)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_hash(img, ...)
  }

  expect_snapshot(rec(method = "nope"), error = TRUE)
  expect_snapshot(rec(output = "nope"), error = TRUE)
  expect_snapshot(prep(rec(size = 1)), error = TRUE)
  expect_snapshot(prep(rec(size = 33)), error = TRUE)
  expect_snapshot(prep(rec(size = 2.5)), error = TRUE)
  expect_snapshot(prep(rec(size = "a")), error = TRUE)
  expect_snapshot(prep(rec(size = NULL)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("tidy() lists the features before and after prep()", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, method = "average", size = 2, id = "h")
  expected <- tibble::tibble(
    terms = "img",
    value = paste0("ahash_", 1:4),
    id = "h"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("tidy() has one row for a string output", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, method = "wavelet", output = "string", id = "h")

  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(terms = "img", value = "whash", id = "h")
  )
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    img_dhash_1 = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |> step_image_hash(img, size = 2)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes size", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hash(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "size")
  expect_identical(info$component, "step_image_hash")
  expect_identical(info$component_id, rec$steps[[1]]$id)
  expect_identical(info$call_info[[1]]$fun, "image_hash_size")
})

test_that("size can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, size = tune::tune())

  expect_identical(tune::tunable(rec)$name, "size")

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 3
  )
  expect_identical(names(grid), "size")
  expect_identical(nrow(grid), 3L)
})

test_that("tidy() works for an untrained step that is tuned", {
  skip_if_not_installed("tune")
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash(img, size = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
})

test_that("image_hash_size() is an integer parameter", {
  skip_if_not_installed("dials")
  param <- image_hash_size()

  expect_s3_class(param, "quant_param")
  expect_identical(param$type, "integer")
  expect_identical(dials::range_get(param), list(lower = 4L, upper = 16L))
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hash(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hash()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_hash(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hash()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels())),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(channels = 3))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hash(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_identical(nrow(res0), 0L)
  expect_identical(ncol(res0), 65L)
  expect_identical(nrow(res1), 1L)
  expect_identical(ncol(res1), 65L)
})

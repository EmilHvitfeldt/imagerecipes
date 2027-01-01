test_that("the sobel map is the gradient magnitude as 8-bit gray", {
  g <- local_edge_matrix("vertical", 16)
  px <- array(as.raw(round(g * 255)), dim = c(16, 16, 1))

  res <- edge_map_pixels(px, "sobel", 0.1)

  expect_identical(dim(res), c(16L, 16L, 1L))
  expect_identical(typeof(res), "raw")
  expect_identical(
    as.integer(res[5, , 1]),
    as.integer(round(sobel_magnitude(g)[5, ] * 255))
  )
  expect_identical(res[5, 8, 1], as.raw(228L))
})

test_that("the canny map is black and white lines", {
  g <- local_edge_matrix("vertical", 32)
  px <- array(as.raw(round(g * 255)), dim = c(32, 32, 1))

  res <- edge_map_pixels(px, "canny", 0.1)

  expect_identical(sort(unique(as.integer(res))), c(0L, 255L))
  expect_identical(which(res[16, , 1] == as.raw(255L)), 16L)
})

test_that("the threshold changes the canny map and not the sobel map", {
  px <- local_texture_pixels(32, 32)

  expect_identical(
    edge_map_pixels(px, "sobel", 0.05),
    edge_map_pixels(px, "sobel", 0.5)
  )
  expect_gt(
    sum(edge_map_pixels(px, "canny", 0.05) == as.raw(255L)),
    sum(edge_map_pixels(px, "canny", 0.5) == as.raw(255L))
  )
})

test_that("an image with a missing pixel gives a missing map", {
  px <- array(c(0.1, NA, 0.4, 0.8), dim = c(2, 2, 1))

  expect_null(edge_map_pixels(px, "sobel", 0.1))
})

test_that("step_image_edge_map() gives one gray channel of the same size", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(20, 30, channels = 3))),
    y = 1L
  )

  for (method in c("sobel", "canny")) {
    res <- recipe(y ~ img, data = dat) |>
      step_image_edge_map(img, method = method) |>
      prep() |>
      bake(new_data = NULL)
    px <- vctrs::vec_data(res$img)[[1]]

    expect_named(res, c("img", "y"))
    expect_identical(dim(px), c(20L, 30L, 1L))
    expect_identical(typeof(px), "raw")
  }
})

test_that("color images give the map of their gray conversion", {
  color <- local_texture_pixels(24, 24, channels = 3, phase = 1)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_edge_map(img) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- edge_map_pixels(array(gray, dim = c(24, 24, 1)), "sobel", 0.1)
  expect_identical(vctrs::vec_data(res$img)[[1]], expected)
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 16, height = 16) |>
    step_image_edge_map(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_s3_class(res$path, "imagerecipes_image")
  expect_identical(dim(vctrs::vec_data(res$path)[[1]]), c(16L, 16L, 1L))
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
    step_image_resize(path, width = 16, height = 16) |>
    step_image_edge_map(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("the map keeps the path of the pixels", {
  px <- local_texture_pixels(16, 16)
  attr(px, "path") <- "a.png"
  dat <- tibble::tibble(img = as_image(list(px)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_edge_map(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(attr(vctrs::vec_data(res$img)[[1]], "path"), "a.png")
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_texture_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_edge_map(img, coercion = "warn") |>
    prep()

  expect_warning(
    bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_edge_map(img, ...)
  }

  expect_snapshot(prep(rec(threshold = 1.5)), error = TRUE)
  expect_snapshot(prep(rec(threshold = "a")), error = TRUE)
  expect_snapshot(rec(method = "prewitt"), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )

  rec <- recipe(y ~ img, data = dat) |> step_image_edge_map(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the method and threshold", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_edge_map(img, method = "canny", threshold = 0.2, id = "m")
  expected <- tibble::tibble(
    terms = "img",
    method = "canny",
    threshold = 0.2,
    id = "m"
  )

  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("tunable() exposes the threshold", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edge_map(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, "threshold")
  expect_identical(info$component, "step_image_edge_map")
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
    step_image_edge_map(img, method = "canny", threshold = tune::tune())

  expect_identical(tune::tunable(rec)$name, "threshold")

  finalized <- rec |>
    tune::finalize_recipe(list(threshold = 0.2)) |>
    prep()
  expect_identical(finalized$steps[[1]]$threshold, 0.2)
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edge_map(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edge_map()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_edge_map(path)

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
    step_image_edge_map() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_edge_map()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_edge_map(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_texture_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_edge_map(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

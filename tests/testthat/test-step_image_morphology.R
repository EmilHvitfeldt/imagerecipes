test_that("dilating one pixel grows it into the structuring element", {
  px <- block_pixels()
  counts <- c(square = 9, cross = 5, disk = 5)

  for (shape in names(counts)) {
    out <- morphology_bake(px, operation = "dilate", shape = shape)

    expect_identical(nrow(white_cells(out)), as.integer(counts[[shape]]))
  }
})

test_that("the shapes differ for a larger radius", {
  px <- block_pixels(size = 13, at = list(c(7, 7)))
  counts <- c(square = 25, cross = 9, disk = 13)

  for (shape in names(counts)) {
    out <- morphology_bake(px, operation = "dilate", shape = shape, radius = 2)

    expect_identical(nrow(white_cells(out)), as.integer(counts[[shape]]))
  }
})

test_that("eroding shrinks a block and removes a single pixel", {
  cells <- lapply(
    expand.grid(r = 4:6, c = 4:6) |> asplit(1),
    \(x) unname(x)
  )
  block <- block_pixels(at = cells)

  out <- morphology_bake(block, operation = "erode")

  expect_identical(unname(white_cells(out)), matrix(5L, 1L, 2L))
  expect_identical(nrow(white_cells(morphology_bake(block_pixels()))), 0L)
})

test_that("opening removes specks and keeps blocks", {
  cells <- lapply(
    expand.grid(r = 3:7, c = 3:7) |> asplit(1),
    \(x) unname(x)
  )
  clean <- block_pixels(size = 13, at = cells)
  noisy <- block_pixels(size = 13, at = c(cells, list(c(11, 11))))

  out <- morphology_bake(noisy, operation = "open")

  expect_identical(out, clean)
})

test_that("closing fills holes", {
  cells <- lapply(
    expand.grid(r = 4:8, c = 4:8) |> asplit(1),
    \(x) unname(x)
  )
  solid <- block_pixels(size = 13, at = cells)
  holed <- block_pixels(size = 13, at = cells[-13])

  out <- morphology_bake(holed, operation = "close")

  expect_identical(out, solid)
})

test_that("opening is idempotent", {
  m <- matrix(0, 16, 16)
  m[4:13, 4:13] <- withr::with_seed(2, rbinom(100, 1, 0.6))
  px <- gray_pixels(m)

  once <- morphology_bake(px, operation = "open", radius = 1)
  twice <- morphology_bake(once, operation = "open", radius = 1)

  expect_identical(once, twice)
})

test_that("erosion lowers and dilation raises gray values", {
  px <- noisy_flat(1)

  eroded <- morphology_bake(px, operation = "erode")
  dilated <- morphology_bake(px, operation = "dilate")

  expect_all_true(as.integer(eroded) <= as.integer(px))
  expect_all_true(as.integer(dilated) >= as.integer(px))
})

test_that("iterations repeat the operation", {
  px <- noisy_flat(1)

  for (operation in c("erode", "dilate")) {
    once <- morphology_bake(px, operation = operation)
    twice <- morphology_bake(once, operation = operation)

    expect_identical(
      morphology_bake(px, operation = operation, iterations = 2),
      twice
    )
  }
})

test_that("a radius larger than the image works", {
  px <- noisy_flat(1, 4, 4)

  out <- morphology_bake(px, operation = "dilate", radius = 6)

  expect_identical(dim(out), dim(px))
})

test_that("the depth and channels are kept", {
  px8 <- noisy_flat(3)
  px16 <- array(as.integer(round(pixels_as_double(px8) * 65535)), dim(px8))
  pxf <- array(pixels_as_double(px8), dim(px8))

  for (px in list(px8, px16, pxf)) {
    out <- morphology_bake(px, operation = "close")

    expect_identical(dim(out), dim(px))
    expect_identical(typeof(out), typeof(px))
  }
})

test_that("the path of the pixels is kept", {
  px <- noisy_flat(1)
  attr(px, "path") <- "a.png"

  out <- morphology_bake(px)

  expect_identical(attr(out, "path"), "a.png")
})

test_that("alpha is composited onto the background", {
  rgba <- array(as.raw(rep(c(100, 100, 100, 0), each = 4)), dim = c(2, 2, 4))

  white <- morphology_one(rgba, "erode", "square", 1L, 1L, "white")
  black <- morphology_one(rgba, "erode", "square", 1L, 1L, "black")

  expect_identical(dim(white), c(2L, 2L, 3L))
  expect_all_equal(as.integer(white), 255L)
  expect_all_equal(as.integer(black), 0L)
})

test_that("a norm for the channels before alpha is composited errors", {
  rgba <- array(as.raw(rep(c(100, 100, 100, 0), each = 4)), dim = c(2, 2, 4))
  img <- new_image(list(rgba), norm = list(mean = rep(0, 4), sd = rep(1, 4)))
  dat <- tibble::tibble(img = img, y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img)

  expect_error(
    bake(prep(rec), new_data = NULL),
    class = "imagerecipes_norm_channels"
  )
})

test_that("a double image with a missing pixel gives a missing image", {
  px <- array(c(NA, rep(0.5, 8)), dim = c(3, 3, 1))

  expect_null(morphology_one(px, "erode", "square", 1L, 1L, "white"))
})

test_that("an unknown shape errors in the constructor", {
  dat <- tibble::tibble(img = as_image(list(block_pixels())), y = 1L)
  rec <- recipe(y ~ img, data = dat)

  expect_snapshot(step_image_morphology(rec, img, shape = "star"), error = TRUE)
})

test_that("a threshold and morphology work in one recipe", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(3))), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_threshold(img) |>
    step_image_morphology(img, operation = "open", shape = "disk") |>
    prep() |>
    bake(new_data = NULL)

  out <- vctrs::vec_data(res$img)[[1]]
  expect_in(as.integer(out), c(0L, 255L))
})

test_that("references are decoded into pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_morphology(path) |>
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
    step_image_morphology(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE, TRUE))
})

test_that("bad arguments error", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_morphology(img, ...)
  }

  expect_snapshot(rec(operation = "nope"), error = TRUE)
  expect_snapshot(rec(shape = "nope"), error = TRUE)
  expect_snapshot(prep(rec(radius = 0)), error = TRUE)
  expect_snapshot(prep(rec(radius = 1.5)), error = TRUE)
  expect_snapshot(prep(rec(iterations = 0)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
})

test_that("the role is NA", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)

  rec <- recipe(y ~ img, data = dat) |> step_image_morphology(img)

  expect_identical(rec$steps[[1]]$role, NA)
})

test_that("tidy() lists the arguments", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img, operation = "open", shape = "disk", id = "m")

  expected <- tibble::tibble(
    terms = "img",
    operation = "open",
    shape = "disk",
    radius = 1L,
    iterations = 1L,
    id = "m"
  )
  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("tunable() lists operation and radius", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img, id = "m")

  res <- tunable(rec$steps[[1]])

  expect_identical(res$name, c("operation", "radius"))
  expect_identical(res$component_id, c("m", "m"))
})

test_that("operation can be a tune() placeholder", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img, operation = hardhat::tune())

  expect_identical(rec$steps[[1]]$operation, quote(tune()))
})

test_that("the tuning parameters are dials parameters", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::value_seq(image_morphology_operation(), 4),
    c("erode", "dilate", "open", "close")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_morphology(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_morphology()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_morphology(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_morphology()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = as_image(list(noisy_flat(1))), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_morphology(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 2))
  expect_shape(res1, dim = c(1, 2))
})

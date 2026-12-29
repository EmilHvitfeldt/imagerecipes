test_that("step_image_hog() gives 3780 columns for a 64 by 128 image", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(128, 64))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep() |>
    bake(new_data = NULL)

  expect_shape(res, ncol = 3781)
  expect_identical(
    names(res)[c(1, 2, 3781)],
    c("y", "img_hog_0001", "img_hog_3780")
  )
})

test_that("the number of columns follows the documented formula", {
  grid <- expand.grid(
    cell_size = c(4, 8),
    block_size = c(1, 2, 3),
    orientations = c(6, 9)
  )
  gray <- matrix(seq(0, 1, length.out = 32 * 24)^2, 32, 24)

  for (i in seq_len(nrow(grid))) {
    g <- grid[i, ]
    blocks <- (24 / g$cell_size - g$block_size + 1) *
      (32 / g$cell_size - g$block_size + 1)
    expected <- blocks * g$block_size^2 * g$orientations

    expect_identical(
      length(hog_compute(
        gray,
        g$cell_size,
        g$block_size,
        g$orientations
      )),
      as.integer(expected)
    )
    expect_identical(
      hog_ncols(24, 32, g$cell_size, g$block_size, g$orientations),
      as.numeric(expected)
    )
  }
})

test_that("a constant image gives all zeros", {
  expect_all_equal(hog_compute(matrix(0.5, 32, 32)), 0)
})

test_that("the edge orientation picks the bin", {
  horizontal <- hog_cells(local_edge_matrix("horizontal"), 8, 9, signed = FALSE)
  vertical <- hog_cells(local_edge_matrix("vertical"), 8, 9, signed = FALSE)

  expect_identical(apply(horizontal, 1, sum), c(0, 0, 0, 0, 64, 0, 0, 0, 0))
  expect_identical(apply(vertical, 1, sum), c(32, 0, 0, 0, 0, 0, 0, 0, 32))
})

test_that("features do not change with the contrast", {
  g <- matrix(((seq_len(32 * 32) * 37) %% 101) / 101, 32, 32)

  expect_equal(hog_compute(g), hog_compute(g * 0.5), tolerance = 1e-6)
})

test_that("blocks are normalized by norm", {
  g <- matrix(((seq_len(32 * 32) * 37) %% 101) / 101, 32, 32)
  blocks <- hog_blocks(hog_cells(g, 8, 9, FALSE), 2)

  l2 <- hog_normalize(blocks, "L2")
  hys <- hog_normalize(blocks, "L2-Hys")
  l1 <- hog_normalize(blocks, "L1")

  expect_equal(sqrt(rowSums(l2^2)), rep(1, nrow(blocks)), tolerance = 1e-6)
  expect_equal(sqrt(rowSums(hys^2)), rep(1, nrow(blocks)), tolerance = 1e-6)
  expect_lte(max(hys), 1)
  expect_equal(rowSums(l1), rep(1, nrow(blocks)), tolerance = 1e-6)
})

test_that("L2-Hys clips large values", {
  blocks <- matrix(c(10, 0.1, 0.1, 0.1), 1)

  res <- hog_normalize(blocks, "L2-Hys")

  expect_lt(res[1] / res[2], 10 / 0.1)
  expect_equal(sum(res^2), 1, tolerance = 1e-6)
})

test_that("blocks are ordered by block row, block column, cell row, cell column and orientation", {
  cells <- array(seq_len(2 * 3 * 2), dim = c(2, 3, 2))

  blocks <- hog_blocks(cells, 2)

  expect_identical(
    blocks[1, ],
    c(cells[, 1, 1], cells[, 2, 1], cells[, 1, 2], cells[, 2, 2])
  )
  expect_identical(
    blocks[2, ],
    c(cells[, 2, 1], cells[, 3, 1], cells[, 2, 2], cells[, 3, 2])
  )
  expect_identical(nrow(hog_blocks(array(1, dim = c(1, 2, 3)), 1)), 6L)
})

test_that("a pixel votes between the two nearest bins", {
  # A gradient of 45 degrees, with 9 bins of 20 degrees. It lies between the
  # centers 30 (bin 2) and 50 (bin 3), and is 15 degrees from the first and 5
  # from the second. The cell in the middle has no border pixels.
  g <- outer(1:32, 1:32, \(i, j) i + j) / 64
  cell <- hog_cells(g, 8, 9, signed = FALSE)[, 2, 2]

  expect_identical(which(cell > 0), 2:3)
  expect_equal(cell[[2]] / cell[[3]], 5 / 15, tolerance = 1e-6)
})

test_that("signed = TRUE tells a dark to light edge from a light to dark edge", {
  edge <- local_edge_matrix("vertical")
  rising <- hog_cells(edge, 8, 9, signed = TRUE)
  falling <- hog_cells(1 - edge, 8, 9, signed = TRUE)

  expect_identical(which(apply(rising, 1, sum) > 0), c(1L, 9L))
  expect_identical(which(apply(falling, 1, sum) > 0), 5L)
  expect_identical(
    hog_cells(edge, 8, 9, signed = FALSE),
    hog_cells(1 - edge, 8, 9, signed = FALSE)
  )
})

test_that("color images give the features of their gray conversion", {
  color <- local_hog_pixels(16, 16, channels = 3)
  dat <- tibble::tibble(img = as_image(list(color)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep() |>
    bake(new_data = NULL)

  gray <- convert_channels(pixels_as_double(color), 1L, "white")
  expected <- hog_compute(matrix(gray, 16, 16))
  expect_identical(unlist(res[-1], use.names = FALSE), expected)
})

test_that("arguments change the features", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  bake_hog <- function(...) {
    recipe(y ~ img, data = dat) |>
      step_image_hog(img, ...) |>
      prep() |>
      bake(new_data = NULL)
  }

  expect_shape(bake_hog(cell_size = 4), ncol = 1 + 3 * 3 * 4 * 9)
  expect_shape(bake_hog(block_size = 1), ncol = 1 + 4 * 9)
  expect_shape(bake_hog(orientations = 6), ncol = 1 + 4 * 6)
  expect_equal(sum(bake_hog(norm = "L1")[-1]), 1, tolerance = 1e-6)
  expect_gt(sum(abs(bake_hog(signed = TRUE)[-1] - bake_hog()[-1])), 0)
})

test_that("references are decoded and resized without storing pixels", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 16, height = 16) |>
    step_image_hog(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("path_hog_", sprintf("%02d", 1:36))))
})

test_that("every selected column gets its own features", {
  dat <- tibble::tibble(
    a = as_image(list(local_hog_pixels(16, 16))),
    b = as_image(list(local_hog_pixels(16, 24))),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_hog(a, b, block_size = 1, cell_size = 8) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(
    names(res),
    c(
      "y",
      paste0("a_hog_", sprintf("%02d", 1:36)),
      paste0("b_hog_", sprintf("%02d", 1:54))
    )
  )
})

test_that("missing and unreadable images give NA for every column", {
  px <- local_hog_pixels(16, 16)
  dat <- tibble::tibble(img = as_image(list(px, NULL, px)), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_shape(features, dim = c(3, 36))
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
    step_image_hog(path) |>
    prep() |>
    bake(new_data = NULL)
  features <- res[setdiff(names(res), "y")]

  expect_all_equal(is.na(unlist(features[2:4, ])), TRUE)
  expect_all_equal(is.na(unlist(features[1, ])), FALSE)
})

test_that("keep_original_cols keeps the image column", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_hog(img, keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_contains(names(res), "img")
  expect_shape(res, ncol = 38)
})

test_that("the new columns are predictors", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )

  prepped <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep()
  roles <- summary(prepped)

  expect_all_equal(
    roles$role[startsWith(roles$variable, "img_hog")],
    "predictor"
  )
})

test_that("baking an image of another size is an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  other <- tibble::tibble(
    img = as_image(list(local_hog_pixels(24, 16))),
    y = 1L
  )
  prepped <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep()

  expect_snapshot(bake(prepped, new_data = other), error = TRUE)
  expect_error(
    bake(prepped, new_data = other),
    class = "imagerecipes_contract_mismatch"
  )
})

test_that("images are coerced to the contract", {
  color <- tibble::tibble(img = as_image(list(local_hog_pixels(16, 16, 3))))
  gray <- tibble::tibble(img = as_image(list(local_hog_pixels(16, 16, 1))))
  prepped <- recipe(~img, data = color) |>
    step_image_hog(img, coercion = "warn") |>
    prep()

  expect_warning(
    res <- bake(prepped, new_data = gray),
    class = "imagerecipes_contract_coerced"
  )
  expect_shape(res, ncol = 36)
})

test_that("bad arguments error", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- function(...) {
    recipe(y ~ img, data = dat) |> step_image_hog(img, ...)
  }

  expect_snapshot(prep(rec(cell_size = 1)), error = TRUE)
  expect_snapshot(prep(rec(cell_size = 2.5)), error = TRUE)
  expect_snapshot(prep(rec(block_size = 0)), error = TRUE)
  expect_snapshot(prep(rec(orientations = 1)), error = TRUE)
  expect_snapshot(prep(rec(orientations = 181)), error = TRUE)
  expect_snapshot(prep(rec(signed = NA)), error = TRUE)
  expect_snapshot(prep(rec(background = "nope")), error = TRUE)
  expect_snapshot(rec(norm = "L3"), error = TRUE)
})

test_that("the image size must fit the cells and blocks", {
  fixed <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  mixed <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16), local_hog_pixels(24, 16))),
    y = 1:2
  )
  odd <- tibble::tibble(
    img = as_image(list(local_hog_pixels(17, 16))),
    y = 1L
  )
  big <- tibble::tibble(
    img = as_image(list(local_hog_pixels(256, 256))),
    y = 1L
  )

  expect_snapshot(
    prep(recipe(y ~ img, data = mixed) |> step_image_hog(img)),
    error = TRUE
  )
  expect_snapshot(
    prep(recipe(y ~ img, data = odd) |> step_image_hog(img)),
    error = TRUE
  )
  expect_snapshot(
    prep(recipe(y ~ img, data = fixed) |> step_image_hog(img, block_size = 3)),
    error = TRUE
  )
  expect_snapshot(
    prep(
      recipe(y ~ img, data = big) |>
        step_image_hog(img, cell_size = 2, orientations = 180)
    ),
    error = TRUE
  )
  expect_error(
    prep(recipe(y ~ img, data = mixed) |> step_image_hog(img)),
    class = "imagerecipes_hog_size"
  )
})

test_that("a column without readable images has no features", {
  none <- tibble::tibble(img = as_image(list(NULL, NULL)), y = 1:2)
  trained <- prep(recipe(y ~ img, data = none) |> step_image_hog(img))

  expect_identical(names(bake(trained, new_data = NULL)), "y")
  expect_identical(nrow(tidy(trained, number = 1)), 0L)
})

test_that("tidy() lists the features after prep() only", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hog(img, block_size = 1, id = "h")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = character(),
      value = character(),
      id = character()
    )
  )
  expect_identical(
    tidy(prep(rec), number = 1),
    tibble::tibble(
      terms = "img",
      value = paste0("hog_", sprintf("%02d", 1:36)),
      id = "h"
    )
  )
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    img_hog_01 = 1,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_hog(img, block_size = 1)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tunable() exposes the cell size, block size and orientations", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hog(img)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, c("cell_size", "block_size", "orientations"))
  expect_identical(info$component, rep("step_image_hog", 3))
  expect_identical(info$component_id, rep(rec$steps[[1]]$id, 3))
  expect_identical(
    purrr::map_chr(info$call_info, "fun"),
    c("image_cell_size", "image_block_size", "image_orientations")
  )
})

test_that("the arguments can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hog(
      img,
      cell_size = tune::tune(),
      block_size = tune::tune(),
      orientations = tune::tune()
    )

  expect_identical(
    tune::tunable(rec)$name,
    c("cell_size", "block_size", "orientations")
  )

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 2
  )
  expect_identical(names(grid), c("cell_size", "block_size", "orientations"))
  expect_identical(nrow(grid), 8L)
})

test_that("tidy() works for an untrained step that is tuned", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hog(img, cell_size = tune::tune())

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
})

test_that("the tuning parameters are integer parameters", {
  skip_if_not_installed("dials")

  expect_identical(
    dials::range_get(image_cell_size()),
    list(lower = 4L, upper = 16L)
  )
  expect_identical(
    dials::range_get(image_block_size()),
    list(lower = 1L, upper = 4L)
  )
  expect_identical(
    dials::range_get(image_orientations()),
    list(lower = 6L, upper = 18L)
  )
  expect_identical(image_cell_size()$type, "integer")
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hog(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hog()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_hog(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hog() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |> step_image_hog()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(
    img = as_image(list(local_hog_pixels(16, 16))),
    y = 1L
  )
  rec <- recipe(y ~ img, data = dat) |>
    step_image_hog(img) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_shape(res0, dim = c(0, 37))
  expect_shape(res1, dim = c(1, 37))
})

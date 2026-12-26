test_that("image_contract() learns the channels and depth of pixels", {
  rgb <- as_image(list(local_pixels_channels(3), local_pixels_channels(3)))
  gray <- as_image(list(local_pixels_channels(1)))

  expect_identical(image_contract(rgb)$channels, 3L)
  expect_identical(image_contract(rgb)$depth, "raw")
  expect_identical(image_contract(gray)$channels, 1L)
  expect_null(image_contract(rgb)$size)
})

test_that("image_contract() reads references without keeping pixels", {
  color <- image_ref(local_image_files(2))
  gray <- image_ref(local_gray_files(2))

  expect_identical(image_contract(color)$channels, 3L)
  expect_identical(image_contract(gray)$channels, 1L)
  expect_identical(image_contract(gray)$depth, NA_character_)
})

test_that("image_contract() counts alpha channels as composited away", {
  x <- as_image(list(local_pixels_channels(4), local_pixels_channels(4)))

  expect_identical(image_contract(x)$channels, 3L)
  expect_identical(
    image_contract(as_image(local_pixels_channels(2)))$channels,
    1L
  )
})

test_that("image_contract() uses the most common channels and warns", {
  x <- as_image(list(
    local_pixels_channels(1),
    local_pixels_channels(3),
    local_pixels_channels(3)
  ))

  expect_snapshot(contract <- image_contract(x))
  expect_identical(contract$channels, 3L)
  expect_warning(
    image_contract(x),
    class = "imagerecipes_contract_mixed"
  )
})

test_that("image_contract() records the most common size on request", {
  x <- as_image(list(
    local_pixels_channels(3, height = 2, width = 3),
    local_pixels_channels(3, height = 4, width = 4),
    local_pixels_channels(3, height = 4, width = 4)
  ))

  expect_identical(image_contract(x, size = TRUE)$size, c(4L, 4L))
  expect_null(image_contract(x)$size)
})

test_that("image_contract() skips missing and unreadable images", {
  x <- as_image(list(NULL, local_broken_file(), local_pixels_channels(1)))

  expect_identical(image_contract(x)$channels, 1L)
  expect_identical(image_contract(image_ref(NA))$channels, NA_integer_)
  expect_identical(image_contract(as_image(list()))$channels, NA_integer_)
})

test_that("image_contract() checks its arguments", {
  expect_snapshot(image_contract("a.png"), error = TRUE)
  expect_snapshot(image_contract(image_ref("a.png"), size = 1), error = TRUE)
})

test_that("a gray image with alpha on a colored background is color", {
  path <- local_gray_alpha_file()

  expect_identical(image_contract(image_ref(path))$channels, 1L)
  expect_identical(
    image_contract(image_ref(path), background = "red")$channels,
    3L
  )
})

test_that("the background must be a color", {
  x <- image_ref("a.png")

  expect_snapshot(image_contract(x, background = "not a color"), error = TRUE)
  expect_snapshot(image_contract(x, background = 1), error = TRUE)
  expect_snapshot(
    check_image_contract(x, new_image_contract(3, "raw"), background = NA),
    error = TRUE
  )
})

test_that("contracts print", {
  x <- as_image(list(local_pixels_channels(3)))

  expect_snapshot(image_contract(x, size = TRUE))
  expect_snapshot(image_contract(image_ref(NA)))
})

# Checking ---------------------------------------------------------------------

test_that("check_image_contract() returns its input invisibly", {
  x <- as_image(list(local_pixels_channels(3), NULL, local_pixels_channels(1)))
  contract <- image_contract(x[1])

  expect_invisible(out <- check_image_contract(x, contract))
  expect_identical(out, x)
})

test_that("check_image_contract() errors on channels that can't be coerced", {
  contract <- image_contract(as_image(list(local_pixels_channels(3))))
  x <- as_image(list(local_pixels_channels(3), local_pixels_channels(5)))

  expect_snapshot(check_image_contract(x, contract, arg = "path"), error = TRUE)
  expect_error(
    check_image_contract(x, contract),
    class = "imagerecipes_contract_mismatch"
  )
})

test_that("the contract error carries the column, contracts and row", {
  contract <- image_contract(as_image(list(local_pixels_channels(3))))
  x <- as_image(list(local_pixels_channels(3), local_pixels_channels(5)))

  err <- expect_error(
    check_image_contract(x, contract, arg = "path"),
    class = "imagerecipes_contract_mismatch"
  )

  expect_identical(err$column, "path")
  expect_identical(err$row, 2L)
  expect_identical(err$expected, contract)
  expect_identical(err$actual$channels, 5L)
})

test_that("check_image_contract() errors on a different size when recorded", {
  x <- as_image(list(
    local_pixels_channels(3, height = 2, width = 3),
    local_pixels_channels(3, height = 4, width = 4)
  ))
  contract <- image_contract(x[1], size = TRUE)

  expect_snapshot(check_image_contract(x, contract), error = TRUE)
  expect_identical(check_image_contract(x, image_contract(x[1])), x)
})

test_that("check_image_contract() checks references from their headers", {
  paths <- local_image_files(2)
  contract <- image_contract(image_ref(paths[[1]]), size = TRUE)

  expect_error(
    check_image_contract(image_ref(paths), contract),
    class = "imagerecipes_contract_mismatch"
  )
  expect_identical(
    check_image_contract(image_ref(c(paths[[1]], NA)), contract),
    image_ref(c(paths[[1]], NA))
  )
})

test_that("check_image_contract() checks its arguments", {
  x <- as_image(list(local_pixels_channels(3)))

  expect_snapshot(check_image_contract(x, "contract"), error = TRUE)
  expect_snapshot(
    check_image_contract("a.png", image_contract(x)),
    error = TRUE
  )
})

# Coercion ---------------------------------------------------------------------

test_that("grayscale is replicated to three channels", {
  gray <- local_pixels_channels(1)
  contract <- new_image_contract(3, "raw")

  out <- coerce_pixels(gray, contract, column = "x", row = 1)

  expect_identical(dim(out), c(2L, 3L, 3L))
  expect_identical(out[,, 1], out[,, 3])
  expect_identical(out[,, 1], gray[,, 1])
})

test_that("color is converted to grayscale with luma weights", {
  color <- local_pixels_channels(3)
  contract <- new_image_contract(1, "raw")

  out <- coerce_pixels(color, contract, column = "x", row = 1)
  expected <- 0.2126 *
    as.integer(color[,, 1]) +
    0.7152 * as.integer(color[,, 2]) +
    0.0722 * as.integer(color[,, 3])

  expect_identical(dim(out), c(2L, 3L, 1L))
  expect_identical(as.integer(out), as.integer(floor(expected + 0.5)))
})

test_that("alpha is composited onto white and then converted", {
  px <- array(as.raw(c(255, 0, 0, 128)), dim = c(1, 1, 4))
  px[1, 1, 4] <- as.raw(0)
  contract <- new_image_contract(3, "raw")

  out <- coerce_pixels(px, contract, column = "x", row = 1)
  expect_identical(out[1, 1, ], as.raw(c(255, 255, 255)))

  px[1, 1, 4] <- as.raw(255)
  out <- coerce_pixels(px, contract, column = "x", row = 1)
  expect_identical(out[1, 1, ], as.raw(c(255, 0, 0)))
})

test_that("alpha is composited onto the background", {
  px <- array(as.raw(c(100, 200, 50, 0)), dim = c(1, 1, 4))
  contract <- new_image_contract(3, "raw")

  out <- coerce_pixels(px, contract, "x", 1, background = "black")

  expect_identical(out[1, 1, ], as.raw(c(0, 0, 0)))
})

test_that("grayscale with alpha is composited to one channel", {
  px <- array(as.raw(c(0, 128)), dim = c(1, 1, 2))
  contract <- new_image_contract(1, "raw")

  out <- coerce_pixels(px, contract, column = "x", row = 1)

  expect_identical(dim(out), c(1L, 1L, 1L))
  expect_identical(
    as.integer(out),
    as.integer(floor(255 * (1 - 128 / 255) + 0.5))
  )
})

test_that("depth is rescaled to the contract depth", {
  px <- array(as.raw(c(0, 255, 128)), dim = c(1, 1, 3))

  int <- coerce_pixels(px, new_image_contract(3, "integer"), "x", 1)
  dbl <- coerce_pixels(px, new_image_contract(3, "double"), "x", 1)
  back <- coerce_pixels(int, new_image_contract(3, "raw"), "x", 1)

  expect_identical(as.vector(int), c(0L, 65535L, 32896L))
  expect_identical(as.vector(dbl), c(0, 1, 128 / 255))
  expect_identical(back, px)
})

test_that("pixels that already match pass through untouched", {
  px <- local_pixels_channels(3)
  attr(px, "path") <- "a.png"

  expect_identical(
    coerce_pixels(px, new_image_contract(3, "raw"), "x", 1),
    px
  )
  expect_identical(
    coerce_pixels(px, new_image_contract(3, NA_character_), "x", 1),
    px
  )
  expect_identical(
    coerce_pixels(px, new_image_contract(NA_integer_, NA_character_), "x", 1),
    px
  )
})

test_that("coercion keeps the path of the pixels", {
  px <- local_pixels_channels(1)
  attr(px, "path") <- "a.png"

  out <- coerce_pixels(px, new_image_contract(3, "raw"), "x", 1)

  expect_identical(attr(out, "path"), "a.png")
})

test_that("coerce_pixels() errors on channels that can't be coerced", {
  expect_error(
    coerce_pixels(
      local_pixels_channels(5),
      new_image_contract(3, "raw"),
      column = "x",
      row = 4
    ),
    class = "imagerecipes_contract_mismatch"
  )
})

test_that("files are decoded and coerced to the contract", {
  gray <- image_decode_one(local_gray_files(1))
  color <- image_decode_one(local_image_files(1))

  expect_identical(
    dim(decode_for_contract(
      local_gray_files(1),
      new_image_contract(3, "raw"),
      "x",
      1
    ))[3],
    3L
  )
  expect_identical(
    dim(decode_for_contract(
      local_image_files(1),
      new_image_contract(1, "raw"),
      "x",
      1
    ))[3],
    1L
  )
  expect_identical(dim(gray)[3], 1L)
  expect_identical(dim(color)[3], 3L)
  expect_null(
    decode_for_contract(
      local_broken_file(),
      new_image_contract(3, "raw"),
      "x",
      1
    )
  )
})

# Warnings ---------------------------------------------------------------------

test_that("coercion is silent by default", {
  x <- as_image(list(local_pixels_channels(1), local_pixels_channels(1)))

  expect_no_warning(
    map_contract(x, identity, new_image_contract(3, "raw"), column = "x")
  )
})

test_that("coercion warns once per column when asked to", {
  x <- as_image(list(
    local_pixels_channels(1),
    local_pixels_channels(3),
    local_pixels_channels(1),
    NULL
  ))

  expect_snapshot(
    out <- map_contract(
      x,
      identity,
      new_image_contract(3, "raw"),
      column = "x",
      coercion = "warn"
    )
  )
  expect_identical(lengths(out), c(18L, 18L, 18L, 0L))
})

test_that("the warning is not given when nothing is coerced", {
  x <- as_image(list(local_pixels_channels(3)))

  expect_no_warning(
    map_contract(
      x,
      identity,
      new_image_contract(3, "raw"),
      column = "x",
      coercion = "warn"
    )
  )
})

test_that("a recipe composites alpha onto the background argument", {
  path <- local_rgba_file()
  rec <- recipes::recipe(~path, data = tibble::tibble(path = path)) |>
    step_image_read(path) |>
    step_image_summary(
      path,
      background = "black",
      keep_original_cols = FALSE
    ) |>
    recipes::prep()

  baked <- recipes::bake(rec, new_data = NULL)

  expect_equal(baked$path_mean_r, 0.5, tolerance = 0.01)
  expect_identical(baked$path_mean_g, 0)
})

test_that("the step background must be a color", {
  rec <- recipes::recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_read(path)

  expect_snapshot(
    recipes::prep(step_image_resize(rec, path, background = "nope")),
    error = TRUE
  )
  expect_snapshot(
    recipes::prep(step_image_normalize(rec, path, background = 1)),
    error = TRUE
  )
  expect_snapshot(
    recipes::prep(step_image_summary(rec, path, background = NA)),
    error = TRUE
  )
})

test_that("the step coercion must be silent or warn", {
  rec <- recipes::recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_read(path)

  expect_snapshot(step_image_resize(rec, path, coercion = "loud"), error = TRUE)
  expect_snapshot(step_image_normalize(rec, path, coercion = 1), error = TRUE)
  expect_snapshot(step_image_summary(rec, path, coercion = NA), error = TRUE)
})

# Steps ------------------------------------------------------------------------

test_that("a color recipe coerces grayscale images when baked", {
  color <- local_image_files(3)
  gray <- local_gray_files(2)
  rec <- recipes::recipe(~path, data = tibble::tibble(path = color)) |>
    step_image_read(path) |>
    step_image_resize(path, width = 4, height = 4) |>
    step_image_summary(path, keep_original_cols = FALSE) |>
    recipes::prep()

  baked <- recipes::bake(rec, new_data = tibble::tibble(path = gray))

  expect_named(baked, c("path_mean_r", "path_mean_g", "path_mean_b"))
  expect_identical(baked$path_mean_r, baked$path_mean_b)
  expect_identical(
    rec$steps[[2]]$contracts$path$channels,
    3L
  )
})

test_that("a grayscale recipe coerces color images when baked", {
  color <- local_image_files(2)
  gray <- local_gray_files(3)
  rec <- recipes::recipe(~path, data = tibble::tibble(path = gray)) |>
    step_image_read(path) |>
    step_image_resize(path, width = 4, height = 4) |>
    step_image_summary(path, keep_original_cols = FALSE) |>
    recipes::prep()

  baked <- recipes::bake(rec, new_data = tibble::tibble(path = color))

  expect_named(baked, "path_mean_gray")
  expect_identical(nrow(baked), 2L)
  expect_false(anyNA(baked$path_mean_gray))
})

test_that("normalization has one constant per channel of the contract", {
  gray <- local_gray_files(3)
  rec <- recipes::recipe(~path, data = tibble::tibble(path = gray)) |>
    step_image_read(path) |>
    step_image_normalize(path) |>
    recipes::prep()

  stats <- rec$steps[[2]]$stats$path

  expect_length(stats$mean, 1L)
  expect_length(stats$sd, 1L)
})

test_that("a recipe warns about coercion when asked to", {
  rec <- recipes::recipe(
    ~path,
    data = tibble::tibble(path = local_image_files(3))
  ) |>
    step_image_read(path) |>
    step_image_resize(path, width = 4, height = 4, coercion = "warn") |>
    recipes::prep()

  expect_warning(
    recipes::bake(rec, new_data = tibble::tibble(path = local_gray_files(2))),
    class = "imagerecipes_contract_coerced"
  )
})

test_that("missing images stay missing through a contract", {
  rec <- recipes::recipe(
    ~path,
    data = tibble::tibble(path = local_image_files(3))
  ) |>
    step_image_read(path) |>
    step_image_resize(path, width = 4, height = 4) |>
    recipes::prep()

  baked <- recipes::bake(
    rec,
    new_data = tibble::tibble(
      path = c(local_gray_files(1), NA, local_broken_file())
    )
  )

  expect_identical(is.na(baked$path), c(FALSE, TRUE, TRUE))
})

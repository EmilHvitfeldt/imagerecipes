resize_dat <- function(px) {
  tibble::tibble(img = as_image(list(px)), y = 1L)
}

resize_bake <- function(px, ...) {
  dat <- resize_dat(px)
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, ...) |>
    recipes::prep()
  vctrs::vec_data(recipes::bake(rec, new_data = NULL)$img)[[1]]
}

# A 4 x 4 single channel image with samples 0, 16, 32, ..., 240.
resize_gradient <- function() {
  array(as.raw(seq(0L, 240L, by = 16L)), dim = c(4, 4, 1))
}

test_that("output has the target size for each fit", {
  for (fit in c("distort", "crop", "pad")) {
    for (dims in list(c(6, 12), c(12, 6), c(8, 8))) {
      px <- array(as.raw(1L), dim = c(dims, 3))
      res <- resize_bake(px, width = 5, height = 7, fit = fit)
      expect_identical(dim(res), c(7L, 5L, 3L))
    }
  }
})

test_that("nearest gives exact pixels for an integer downscale and upscale", {
  px <- resize_gradient()
  down <- resize_bake(px, width = 2, height = 2, interpolation = "nearest")
  expect_identical(as.integer(down), as.integer(px[c(2, 4), c(2, 4), 1]))

  up <- resize_bake(px, width = 8, height = 8, interpolation = "nearest")
  expect_all_equal(as.integer(up[1:2, 1:2, 1]), as.integer(px[1, 1, 1]))
  expect_identical(up[8, 8, 1], px[4, 4, 1])
})

test_that("a constant image stays constant for every interpolation", {
  px <- array(as.raw(100L), dim = c(6, 8, 3))
  for (interpolation in c(
    "bilinear",
    "nearest",
    "bicubic",
    "lanczos",
    "area"
  )) {
    for (antialias in c(TRUE, FALSE)) {
      res <- resize_bake(
        px,
        width = 3,
        height = 4,
        interpolation = interpolation,
        antialias = antialias
      )
      expect_all_equal(as.integer(res), 100L)
    }
  }
})

test_that("upscaling gives values within the source range", {
  px <- resize_gradient()
  for (interpolation in c("bilinear", "area")) {
    res <- resize_bake(px, width = 9, height = 9, interpolation = interpolation)
    expect_gte(min(as.integer(res)), 0L)
    expect_lte(max(as.integer(res)), 240L)
  }
})

test_that("antialias changes a downscale of fine detail but not an upscale", {
  stripes <- array(
    as.raw(rep(c(0L, 255L), length.out = 16 * 16)),
    dim = c(16, 16, 1)
  )
  on <- resize_bake(stripes, width = 4, height = 4, antialias = TRUE)
  off <- resize_bake(stripes, width = 4, height = 4, antialias = FALSE)
  expect_failure(expect_identical(on, off))

  px <- resize_gradient()
  on <- resize_bake(px, width = 8, height = 8, antialias = TRUE)
  off <- resize_bake(px, width = 8, height = 8, antialias = FALSE)
  expect_identical(as.integer(on), as.integer(off))
})

test_that("area averages the covered pixels", {
  px <- resize_gradient()
  res <- resize_bake(px, width = 2, height = 2, interpolation = "area")
  expected <- c(
    mean(as.integer(px[1:2, 1:2, 1])),
    mean(as.integer(px[3:4, 1:2, 1])),
    mean(as.integer(px[1:2, 3:4, 1])),
    mean(as.integer(px[3:4, 3:4, 1]))
  )
  expect_equal(as.integer(res), expected, tolerance = 1)
})

test_that("geometry of crop and pad", {
  expect_identical(
    resize_geometry(10, 20, 10, 10, "crop"),
    list(h = 10L, w = 20L, top = 0L, left = 5L)
  )
  expect_identical(
    resize_geometry(20, 10, 10, 10, "crop"),
    list(h = 20L, w = 10L, top = 5L, left = 0L)
  )
  expect_identical(
    resize_geometry(10, 20, 10, 10, "pad"),
    list(h = 5L, w = 10L, top = 2L, left = 0L)
  )
  expect_identical(
    resize_geometry(10, 20, 4, 10, "distort"),
    list(h = 4L, w = 10L, top = 0L, left = 0L)
  )
})

test_that("pad fills with the background and centers the image", {
  px <- array(as.raw(0L), dim = c(2, 4, 3))
  res <- resize_bake(
    px,
    width = 4,
    height = 4,
    fit = "pad",
    interpolation = "nearest",
    background = "white"
  )
  expect_all_equal(as.integer(res[1, , ]), 255L)
  expect_all_equal(as.integer(res[2:3, , ]), 0L)
  expect_all_equal(as.integer(res[4, , ]), 255L)

  res <- resize_bake(
    px,
    width = 4,
    height = 4,
    fit = "pad",
    interpolation = "nearest",
    background = "black"
  )
  expect_all_equal(as.integer(res), 0L)
})

test_that("pad on gray uses the Rec. 709 luma of the background", {
  px <- array(as.raw(0L), dim = c(2, 4, 1))
  res <- resize_bake(
    px,
    width = 4,
    height = 4,
    fit = "pad",
    interpolation = "nearest",
    background = "red"
  )
  expect_all_equal(as.integer(res[1, , ]), as.integer(round(0.2126 * 255)))
})

test_that("crop keeps the center", {
  px <- array(as.raw(0L), dim = c(2, 6, 1))
  px[1, 3:4, 1] <- as.raw(200L)
  px[2, 3:4, 1] <- as.raw(200L)
  res <- resize_bake(
    px,
    width = 2,
    height = 2,
    fit = "crop",
    interpolation = "nearest"
  )
  expect_all_equal(as.integer(res), 200L)
})

test_that("native depth is kept", {
  expect_type(
    resize_bake(local_pixels_channels(3), width = 2, height = 2),
    "raw"
  )

  px16 <- array(
    as.integer(seq(0, 65535, length.out = 12)),
    dim = c(2, 2, 3)
  )
  res <- resize_bake(px16, width = 4, height = 4)
  expect_type(res, "integer")
  expect_identical(dim(res), c(4L, 4L, 3L))

  pxf <- array(seq(0, 1, length.out = 12), dim = c(2, 2, 3))
  res <- resize_bake(pxf, width = 4, height = 4, interpolation = "nearest")
  expect_type(res, "double")
})

test_that("grayscale stays one channel", {
  res <- resize_bake(resize_gradient(), width = 2, height = 6, fit = "pad")
  expect_identical(dim(res), c(6L, 2L, 1L))
})

test_that("references are decoded and stored as pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(img = image_ref(paths), y = 1:2)
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, width = 6, height = 5) |>
    recipes::prep()
  res <- recipes::bake(rec, new_data = NULL)

  expect_all_equal(format(res$img), "px: 6x5x3 u8")
})

test_that("a missing and a broken image give a missing image", {
  paths <- c(local_image_files(1), NA, local_broken_file())
  dat <- tibble::tibble(img = image_ref(paths), y = 1:3)
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, width = 4, height = 4) |>
    recipes::prep()
  res <- recipes::bake(rec, new_data = NULL)

  expect_identical(is.na(res$img), c(FALSE, TRUE, TRUE))
})

test_that("norm on the column is kept", {
  px <- local_pixels_channels(3)
  dat <- tibble::tibble(img = as_image(list(px, px)), y = 1:2)
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, width = 2, height = 2) |>
    step_image_normalize(img) |>
    recipes::prep()
  res <- recipes::bake(rec, new_data = NULL)

  expect_type(image_norm(res$img), "list")
})

test_that("mixed channels follow the contract", {
  gray <- local_pixels_channels(1)
  color <- local_pixels_channels(3)
  dat <- tibble::tibble(
    img = as_image(list(color, color, gray)),
    y = 1:3
  )
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, width = 2, height = 2)
  expect_warning(
    rec <- recipes::prep(rec),
    class = "imagerecipes_contract_mixed"
  )
  res <- recipes::bake(rec, new_data = NULL)

  expect_all_equal(format(res$img), "px: 2x2x3 u8")
})

test_that("coercion = 'warn' warns once", {
  color <- local_pixels_channels(3)
  gray <- local_pixels_channels(1)
  dat <- tibble::tibble(img = as_image(list(color, color)), y = 1:2)
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, width = 2, height = 2, coercion = "warn") |>
    recipes::prep()
  new <- tibble::tibble(img = as_image(list(gray, gray, gray)), y = 1:3)

  expect_warning(
    recipes::bake(rec, new_data = new),
    class = "imagerecipes_contract_coerced"
  )
})

test_that("bad arguments are caught in prep()", {
  dat <- resize_dat(local_pixels_channels(3))
  rec <- recipes::recipe(y ~ img, data = dat)

  expect_snapshot(
    recipes::prep(step_image_resize(rec, img, width = 0)),
    error = TRUE
  )
  expect_snapshot(
    recipes::prep(step_image_resize(rec, img, height = 2.5)),
    error = TRUE
  )
  expect_snapshot(
    recipes::prep(step_image_resize(rec, img, antialias = NA)),
    error = TRUE
  )
  expect_snapshot(step_image_resize(rec, img, fit = "stretch"), error = TRUE)
  expect_snapshot(
    step_image_resize(rec, img, interpolation = "cubic"),
    error = TRUE
  )

  rec <- step_image_resize(rec, img)
  rec$steps[[1]]$fit <- "stretch"
  expect_snapshot(recipes::prep(rec), error = TRUE)
})

test_that("tidy() before and after prep()", {
  dat <- resize_dat(local_pixels_channels(3))
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img, width = 8, height = 4, id = "r")

  expected <- tibble::tibble(
    terms = "img",
    width = 8L,
    height = 4L,
    fit = "distort",
    interpolation = "bilinear",
    antialias = TRUE,
    id = "r"
  )
  untrained <- expected
  untrained$width <- 8
  untrained$height <- 4
  expect_identical(recipes::tidy(rec, number = 1), untrained)
  expect_identical(recipes::tidy(recipes::prep(rec), number = 1), expected)
})

test_that("tunable() exposes width and height", {
  rec <- recipes::recipe(y ~ img, data = resize_dat(resize_gradient())) |>
    step_image_resize(img, width = 8, height = 8)

  info <- tunable(rec$steps[[1]])
  expect_identical(info$name, c("width", "height"))
  expect_identical(info$component, rep("step_image_resize", 2))
  expect_identical(info$component_id, rep(rec$steps[[1]]$id, 2))
  expect_all_equal(
    vapply(info$call_info, \(x) x$fun, character(1)),
    "image_size"
  )
})

test_that("width and height can be tuned", {
  skip_if_not_installed("dials")
  skip_if_not_installed("tune")
  rec <- recipes::recipe(y ~ img, data = resize_dat(resize_gradient())) |>
    step_image_resize(img, width = tune::tune(), height = tune::tune())

  params <- tune::tunable(rec)
  expect_identical(params$name, c("width", "height"))

  grid <- dials::grid_regular(
    hardhat::extract_parameter_set_dials(rec),
    levels = 2
  )
  expect_identical(nrow(grid), 4L)
  expect_identical(names(grid), c("width", "height"))
})

test_that("image_size() is an integer parameter", {
  skip_if_not_installed("dials")
  param <- image_size()

  expect_s3_class(param, "quant_param")
  expect_identical(param$type, "integer")
  expect_identical(dials::range_get(param), list(lower = 16L, upper = 224L))
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- resize_dat(local_pixels_channels(3))
  rec <- recipes::recipe(y ~ img, data = dat) |> step_image_resize(img)

  expect_snapshot(print(rec))
  expect_snapshot(recipes::prep(rec))
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- resize_dat(local_pixels_channels(1))
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize() |>
    recipes::prep()

  expect_identical(recipes::bake(rec, new_data = NULL), dat)
  expect_identical(recipes::bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- resize_dat(local_pixels_channels(1))
  rec <- recipes::recipe(y ~ img, data = dat) |> step_image_resize()

  expect_identical(nrow(recipes::tidy(rec, number = 1)), 0L)
  expect_identical(nrow(recipes::tidy(recipes::prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- resize_dat(local_pixels_channels(1))
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img) |>
    recipes::prep()

  expect_snapshot(recipes::bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- resize_dat(local_pixels_channels(3))
  rec <- recipes::recipe(y ~ img, data = dat) |>
    step_image_resize(img) |>
    recipes::prep()

  expect_identical(nrow(recipes::bake(rec, new_data = dat[0, ])), 0L)
  expect_identical(nrow(recipes::bake(rec, new_data = dat[1, ])), 1L)
})

test_that("empty printing", {
  dat <- resize_dat(local_pixels_channels(3))
  rec <- recipes::recipe(y ~ img, data = dat) |> step_image_resize()

  expect_snapshot(rec)
  expect_snapshot(recipes::prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipes::recipe(~path, data = tibble::tibble(path = "a.png")) |>
    step_image_resize(path)

  expect_identical(
    recipes::required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

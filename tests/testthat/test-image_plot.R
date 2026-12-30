test_that("image_plot() accepts paths, image vectors, arrays and lists", {
  local_null_device()
  files <- local_image_files(2)
  px <- local_pixels8()

  expect_identical(image_plot(files), files)
  expect_identical(image_plot(image_ref(files)), image_ref(files))
  expect_identical(image_plot(px), px)
  expect_identical(
    image_plot(list(px, files[[1]], NULL)),
    list(px, files[[1]], NULL)
  )
})

test_that("image_plot() returns its input invisibly", {
  local_null_device()
  expect_invisible(image_plot(local_pixels8()))
})

test_that("image_plot() restores the graphical parameters", {
  local_null_device()
  graphics::plot.new()
  before <- graphics::par(c("mar", "bg", "mfrow"))
  image_plot(local_pixels8(), labels = "a", background = "black")
  expect_identical(graphics::par(c("mar", "bg", "mfrow")), before)
})

test_that("image_plot() draws gray, color and alpha pixels", {
  local_null_device()
  px <- list(
    local_pixels_channels(1),
    local_pixels_channels(2),
    local_pixels_channels(3),
    local_pixels_channels(4)
  )
  expect_no_error(image_plot(px, labels = c("1", "2", "3", "4")))
})

test_that("image_plot() draws 16-bit, float and normalized images", {
  local_null_device()
  expect_no_error(image_plot(image_ref(local_image16_file())))
  expect_no_error(image_plot(image_ref(local_float_file())))
  norm <- new_image(
    list(local_pixels8()),
    norm = list(mean = c(0.5, 0.5, 0.5), sd = c(0.1, 0.1, 0.1))
  )
  expect_no_error(image_plot(norm))
})

test_that("image_plot() draws a placeholder for missing and broken images", {
  local_null_device()
  files <- local_image_files(1)
  x <- c(files, local_broken_file(), file.path(tempdir(), "nope.png"))
  expect_no_error(image_plot(x))
  expect_no_error(image_plot(image_ref(c(NA, files))))
})

test_that("image_plot() accepts a factor of labels", {
  local_null_device()
  expect_no_error(image_plot(
    local_image_files(2),
    labels = factor(c("a", "b"))
  ))
})

test_that("image_plot() recycles one label", {
  local_null_device()
  expect_no_error(image_plot(local_image_files(3), labels = "same"))
})

test_that("image_plot() draws the first `max` images with a message", {
  local_null_device()
  files <- local_image_files(5)
  msg <- catch_cnd(image_plot(files, max = 2), classes = "message")
  expect_snapshot(cat(cnd_message(msg)))
  expect_message(out <- image_plot(files, max = 2))
  expect_identical(out, files)
})

test_that("image_plot() checks its arguments", {
  local_null_device()
  files <- local_image_files(2)
  expect_snapshot(error = TRUE, {
    image_plot(1)
    image_plot(character())
    image_plot(files, labels = c("a", "b", "c"))
    image_plot(files, labels = 1)
    image_plot(files, ncol = 0)
    image_plot(files, max = 0)
    image_plot(files, background = "notacolor")
    image_plot(files, cex = "big")
  })
})

test_that("plot_grid_size() picks a near-square grid", {
  expect_identical(plot_grid_size(1), list(nrow = 1, ncol = 1))
  expect_identical(plot_grid_size(2), list(nrow = 1, ncol = 2))
  expect_identical(plot_grid_size(5), list(nrow = 2, ncol = 3))
  expect_identical(plot_grid_size(16), list(nrow = 4, ncol = 4))
  expect_identical(plot_grid_size(17), list(nrow = 4, ncol = 5))
  expect_identical(plot_grid_size(10, ncol = 2), list(nrow = 5, ncol = 2))
  expect_identical(plot_grid_size(3, ncol = 8), list(nrow = 1, ncol = 3))
})

test_that("fit_cell() keeps the aspect ratio", {
  expect_identical(fit_cell(20, 10), list(width = 1, height = 0.5))
  expect_identical(fit_cell(10, 20), list(width = 0.5, height = 1))
  expect_identical(fit_cell(10, 10), list(width = 1, height = 1))
  expect_identical(fit_cell(20, 10, 2, 2), list(width = 2, height = 1))
})

test_that("pixels_to_raster() composites alpha onto the background", {
  px <- array(c(1, 1, 0, 0, 0, 0, 1, 0), dim = c(2, 1, 4))
  expect_identical(
    unclass(pixels_to_raster(px, "#000000")),
    matrix(c("#FF0000", "#000000"), nrow = 2)
  )
})

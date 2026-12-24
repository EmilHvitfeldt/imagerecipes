test_that("image_ref() makes references and NULL for missing", {
  paths <- local_image_files(2)
  x <- image_ref(c(paths, NA))

  expect_s3_class(x, "imagerecipes_image")
  expect_identical(length(x), 3L)
  expect_identical(is.na(x), c(FALSE, FALSE, TRUE))
})

test_that("image_decode_one() gives native-depth pixels with a path", {
  paths <- local_image_files(1, width = 40, height = 30)
  px <- image_decode_one(paths[[1]])

  expect_type(px, "raw")
  expect_identical(dim(px), c(31L, 41L, 3L))
  expect_identical(attr(px, "path"), paths[[1]])
})

test_that("image_decode_one() gives NULL for unreadable files", {
  expect_null(image_decode_one(local_broken_file()))
  expect_null(image_decode_one("does-not-exist.png"))
})

test_that("grayscale files are decoded to three channels", {
  path <- withr::local_tempfile(fileext = ".png")
  img <- magick::image_convert(
    magick::image_blank(10, 8, color = "gray50"),
    colorspace = "gray"
  )
  magick::image_write(img, path, format = "png")

  expect_identical(dim(image_decode_one(path)), c(8L, 10L, 3L))
})

test_that("pixels survive a trip through magick", {
  px <- image_decode_one(local_image_files(1)[[1]])
  back <- magick_to_pixels(pixels_to_magick(px))

  expect_identical(as.vector(back), as.vector(px))
})

test_that("references and pixels can be combined in one vector", {
  paths <- local_image_files(2)
  px <- new_image(list(image_decode_one(paths[[2]])))
  x <- vctrs::vec_c(image_ref(paths[[1]]), px, image_ref(NA))

  expect_s3_class(x, "imagerecipes_image")
  expect_identical(length(x), 3L)
  expect_identical(
    format(x),
    c("ref: img01.png", "px: 42x32x3 u8", NA)
  )
  expect_identical(
    vctrs::vec_slice(x, c(3, 1)),
    vctrs::vec_c(image_ref(NA), image_ref(paths[[1]]))
  )
})

test_that("image columns bind in tibbles", {
  paths <- local_image_files(2)
  a <- tibble::tibble(img = image_ref(paths[[1]]))
  b <- tibble::tibble(img = new_image(list(image_decode_one(paths[[2]]))))

  out <- vctrs::vec_rbind(a, b)

  expect_identical(nrow(out), 2L)
  expect_s3_class(out$img, "imagerecipes_image")
})

test_that("a character vector can be cast to image", {
  paths <- local_image_files(2)

  expect_identical(vctrs::vec_cast(paths, new_image()), image_ref(paths))
})

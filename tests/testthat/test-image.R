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

test_that("is.na() is FALSE for pixels and references, TRUE for NULL", {
  px <- local_pixels8()
  x <- new_image(list(px, "a.png", NULL))

  expect_identical(is.na(x), c(FALSE, FALSE, TRUE))
  expect_identical(vctrs::vec_detect_missing(x), c(FALSE, FALSE, TRUE))
})

test_that("image_decode_one() gives NULL for unreadable files", {
  expect_null(image_decode_one(local_broken_file()))
  expect_null(image_decode_one("does-not-exist.png"))
})

test_that("grayscale files are decoded to one channel", {
  path <- withr::local_tempfile(fileext = ".png")
  img <- magick::image_convert(
    magick::image_blank(10, 8, color = "gray50"),
    colorspace = "gray"
  )
  magick::image_write(img, path, format = "png")

  expect_identical(dim(image_decode_one(path)), c(8L, 10L, 1L))
})

test_that("image_decode_one() keeps rows, columns and channels in place", {
  px <- image_decode_one(local_pixels8_file())

  expect_identical(as.vector(px), as.vector(local_pixels8()))
  expect_identical(dim(px), c(2L, 3L, 3L))
  expect_identical(px[1, 3, 2], local_pixels8()[1, 3, 2])
  expect_identical(px[2, 1, 3], local_pixels8()[2, 1, 3])
})

test_that("image_decode_one() passes pixels and NULL through untouched", {
  px <- local_pixels8()

  expect_identical(image_decode_one(px), px)
  expect_null(image_decode_one(NULL))
})

test_that("pixels survive a trip through magick", {
  px <- image_decode_one(local_pixels8_file())
  back <- magick_to_pixels(pixels_to_magick(px))

  expect_identical(as.vector(back), as.vector(px))
  expect_identical(dim(back), dim(px))
})

test_that("references and pixels can be combined in one vector", {
  paths <- local_image_files(2)
  px <- new_image(list(image_decode_one(paths[[2]])))
  x <- vctrs::vec_c(image_ref(paths[[1]]), px, image_ref(NA))

  expect_s3_class(x, "imagerecipes_image")
  expect_identical(length(x), 3L)
  expect_identical(
    format(x),
    c("ref: img01.png", "px: 42x32x3 u8", "NA")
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

test_that("image_ref(orient = FALSE) decodes without the EXIF orientation", {
  path <- local_exif_file()

  expect_identical(
    dim(image_decode_one(vctrs::vec_data(image_ref(path))[[1]]))[1:2],
    c(4L, 2L)
  )
  expect_identical(
    dim(image_decode_one(vctrs::vec_data(image_ref(path, orient = FALSE))[[
      1
    ]]))[1:2],
    c(2L, 4L)
  )
  expect_snapshot(image_ref(path, orient = NA), error = TRUE)
})

test_that("image_ref() accepts factors", {
  expect_identical(image_ref(factor(c("a.png", NA))), image_ref(c("a.png", NA)))
})

test_that("new_image() validates norm", {
  expect_snapshot(new_image(norm = list(mean = 1)), error = TRUE)
  expect_snapshot(
    new_image(norm = list(mean = 1:2, sd = 1)),
    error = TRUE
  )
  expect_snapshot(new_image(norm = "imagenet"), error = TRUE)
  expect_snapshot(new_image(norm = list(1, 2)), error = TRUE)
  expect_snapshot(new_image(norm = list(mean = "a", sd = 1)), error = TRUE)
})

test_that("is_image() identifies image vectors", {
  expect_identical(is_image(image_ref("a.png")), TRUE)
  expect_identical(is_image("a.png"), FALSE)
  expect_identical(is_image(NULL), FALSE)
})

test_that("empty inputs give empty image vectors", {
  expect_identical(image_ref(character()), new_image())
  expect_identical(as_image(character()), new_image())
  expect_identical(as_image(list()), new_image())
  expect_snapshot(print(new_image()))
})

# as_image() -------------------------------------------------------------------

test_that("as_image() returns an image vector unchanged", {
  x <- new_image(list("a.png", NULL), norm = list(mean = 0, sd = 1))

  expect_identical(as_image(x), x)
})

test_that("as_image() converts paths and factors to references", {
  expect_identical(as_image(c("a.png", NA)), image_ref(c("a.png", NA)))
  expect_identical(as_image(factor("a.png")), image_ref("a.png"))
})

test_that("as_image() converts arrays and lists of arrays to pixels", {
  px <- array(as.raw(1:12), dim = c(2, 2, 3))

  expect_identical(as_image(px), new_image(list(px)))
  expect_identical(
    as_image(array(1:12, c(2, 2, 3))),
    new_image(list(array(1:12, c(2, 2, 3))))
  )
  expect_identical(
    as_image(array(c(0.1, 0.2), c(1, 2, 1))),
    new_image(list(array(c(0.1, 0.2), c(1, 2, 1))))
  )
  expect_identical(
    as_image(list(px, "a.png")),
    new_image(list(px, "a.png"))
  )
  out <- as_image(list(px, NULL, "a.png", NA))
  expect_identical(
    format(out),
    c("px: 2x2x3 u8", "NA", "ref: a.png", "NA")
  )
})

test_that("as_image() errors on unsupported input", {
  expect_snapshot(as_image(1), error = TRUE)
  expect_snapshot(as_image(matrix(1:4, 2)), error = TRUE)
  expect_snapshot(as_image(list(array("a", c(1, 1, 1)))), error = TRUE)
  expect_snapshot(as_image(list(1:3)), error = TRUE)
  expect_snapshot(as_image(array(1:16, c(2, 2, 2, 2))), error = TRUE)
})

# vctrs ------------------------------------------------------------------------

test_that("slicing keeps class, norm and element states", {
  norm <- list(mean = c(0.1, 0.2, 0.3), sd = c(1, 1, 1))
  px <- array(as.raw(1:12), dim = c(2, 2, 3))
  x <- new_image(list("a.png", px, NULL), norm = norm)

  expect_identical(
    vctrs::vec_slice(x, c(3, 1)),
    new_image(list(NULL, "a.png"), norm = norm)
  )
  expect_identical(x[2], new_image(list(px), norm = norm))
  expect_identical(rev(x), new_image(list(NULL, px, "a.png"), norm = norm))
  expect_identical(
    vctrs::vec_rep(x[1], 2),
    new_image(list("a.png", "a.png"), norm = norm)
  )
})

test_that("combining with different norm is an error", {
  a <- new_image(list("a.png"), norm = list(mean = 0, sd = 1))
  b <- image_ref("b.png")

  expect_snapshot(vctrs::vec_c(a, b), error = TRUE)
  expect_snapshot(vctrs::vec_cast(a, b), error = TRUE)
})

test_that("combining keeps a shared norm and mixes depths", {
  norm <- list(mean = c(0, 0, 0), sd = c(1, 1, 1))
  u8 <- new_image(list(array(as.raw(1:3), c(1, 1, 3))), norm = norm)
  i16 <- new_image(list(array(1:3, c(1, 1, 3))), norm = norm)
  f64 <- new_image(list(array(c(0.1, 0.2, 0.3), c(1, 1, 3))), norm = norm)

  out <- vctrs::vec_c(u8, i16, f64)

  expect_identical(image_norm(out), norm)
  expect_identical(
    format(out),
    c("px: 1x1x3 u8", "px: 1x1x3 i16", "px: 1x1x3 f64")
  )
})

test_that("character vectors combine with images as references", {
  expect_identical(
    vctrs::vec_c(image_ref("a.png"), "b.png"),
    image_ref(c("a.png", "b.png"))
  )
  expect_identical(
    vctrs::vec_c("b.png", image_ref("a.png")),
    image_ref(c("b.png", "a.png"))
  )
})

test_that("combining with character keeps norm", {
  norm <- list(mean = 0, sd = 1)
  x <- new_image(list("a.png"), norm = norm)

  expect_identical(image_norm(vctrs::vec_c(x, "b.png")), norm)
  expect_identical(image_norm(vctrs::vec_c("b.png", x)), norm)
  expect_identical(
    vctrs::vec_cast("b.png", x),
    new_image(list("b.png"), norm = norm)
  )
})

test_that("rbind of tibbles needs matching norm", {
  a <- tibble::tibble(
    img = new_image(list("a.png"), norm = list(mean = 0, sd = 1))
  )
  b <- tibble::tibble(img = image_ref("b.png"))

  expect_snapshot(vctrs::vec_rbind(a, b), error = TRUE)
  expect_identical(nrow(vctrs::vec_rbind(a, a)), 2L)
})

test_that("images survive saveRDS()", {
  paths <- local_image_files(1)
  x <- vctrs::vec_c(
    image_ref(paths),
    new_image(list(image_decode_one(paths[[1]])), norm = NULL),
    image_ref(NA)
  )
  file <- withr::local_tempfile(fileext = ".rds")

  saveRDS(x, file)

  expect_identical(readRDS(file), x)
})

test_that("images survive PSOCK workers", {
  skip_on_cran()
  paths <- local_image_files(1)
  x <- vctrs::vec_c(
    image_ref(paths),
    new_image(list(image_decode_one(paths[[1]]))),
    image_ref(NA)
  )
  skip_if_not_installed("pkgload")
  cl <- local_psock_cluster()
  worker <- function(i, v) {
    list(v[c(3, i)], format(v[c(3, i)]), imagerecipes::is_image(v))
  }
  environment(worker) <- globalenv()

  out <- parallel::parLapply(
    cl,
    1:2,
    worker,
    v = x
  )

  expect_identical(out[[1]][[1]], x[c(3, 1)])
  expect_identical(out[[2]][[1]], x[c(3, 2)])
  expect_identical(out[[1]][[2]], format(x[c(3, 1)]))
  expect_identical(out[[2]][[2]], format(x[c(3, 2)]))
  expect_identical(out[[1]][[3]], TRUE)
})

test_that("vec_unique() and vec_group_id() work on mixed columns", {
  paths <- local_image_files(2)
  px <- image_decode_one(paths[[1]])
  x <- vctrs::vec_c(
    image_ref(paths[[1]]),
    new_image(list(px)),
    image_ref(paths[[1]]),
    new_image(list(px)),
    image_ref(NA),
    image_ref(NA)
  )

  expect_identical(as.vector(vctrs::vec_group_id(x)), c(1L, 2L, 1L, 2L, 3L, 3L))
  expect_identical(vctrs::vec_size(vctrs::vec_unique(x)), 3L)
})

# Printing ---------------------------------------------------------------------

test_that("format_image_element() has a fallback for other types", {
  expect_identical(format_image_element(array(TRUE, c(1, 1, 1))), "px: 1x1x1 ?")
})

test_that("images print a header and a summary per element", {
  px <- array(as.raw(1:12), dim = c(2, 2, 3))
  x <- new_image(list("dir/a.png", px, NULL, array(1:12, dim = c(2, 2, 3))))

  expect_snapshot(print(x))
  expect_snapshot(print(tibble::tibble(img = x)))
})

test_that("a set norm is noted in the header", {
  x <- new_image(
    list("a.png"),
    norm = list(mean = c(0.4851, 0.4562, 0.4064), sd = c(0.2, 0.25, 0.3))
  )

  expect_snapshot(print(x))
})

test_that("a per-image norm is valid and noted in the header", {
  x <- new_image(list("a.png"), norm = list(per_image = TRUE))

  expect_identical(image_norm(x), list(per_image = TRUE))
  expect_snapshot(print(x))
})

# Decoding ---------------------------------------------------------------------

test_that("16-bit files are decoded to integer pixels", {
  skip_if_not(magick_has_16bit())
  px <- image_decode_one(local_image16_file())

  expect_type(px, "integer")
  expect_identical(dim(px), c(2L, 2L, 3L))
  expect_identical(
    as.vector(px),
    as.integer(floor(local_image16_values() * 65535 + 0.5))
  )
})

test_that("16-bit files with only 8-bit values are stored as raw", {
  skip_if_not(magick_has_16bit())
  px <- image_decode_one(local_image16_as8_file())

  expect_type(px, "raw")
  expect_identical(as.vector(px), as.vector(local_pixels8()))
})

test_that("16-bit files keep rows, columns and channels in place", {
  skip_if_not(magick_has_16bit())
  px <- image_decode_one(local_image16_file())
  expected <- array(
    as.integer(floor(local_image16_values() * 65535 + 0.5)),
    dim = c(2, 2, 3)
  )

  expect_identical(px[1, 2, ], expected[1, 2, ])
  expect_identical(px[2, 1, ], expected[2, 1, ])
})

test_that("CMYK files are converted to sRGB", {
  px <- image_decode_one(local_cmyk_file())

  expect_type(px, "raw")
  expect_identical(dim(px), c(3L, 4L, 3L))
  expect_identical(as.integer(px[1, 1, ]), c(51L, 102L, 153L))
})

test_that("palette files are expanded to RGB", {
  px <- image_decode_one(local_palette_file())

  expect_type(px, "raw")
  expect_identical(dim(px)[3], 3L)
})

test_that("multi-frame files use the first frame with a warning", {
  expect_snapshot(px <- image_decode_one(local_multiframe_file()))
  expect_identical(dim(px), c(3L, 4L, 3L))
  expect_identical(as.integer(px[1, 1, ]), c(255L, 0L, 0L))
})

test_that("float files are read at 16-bit depth", {
  skip_if_not(magick_has_16bit())
  px <- image_decode_one(local_float_file())

  expect_type(px, "integer")
  expect_identical(
    as.vector(px),
    as.integer(floor(local_image16_values() * 65535 + 0.5))
  )
})

test_that("alpha is composited onto white by default", {
  px <- pixels_as_double(image_decode_one(local_rgba_file()))

  expect_identical(dim(px), c(3L, 4L, 3L))
  expect_all_equal(as.vector(px[,, 1]), 1)
  expect_equal(as.vector(px[,, 2]), rep(0.5, 12), tolerance = 0.01)
  expect_equal(as.vector(px[,, 3]), rep(0.5, 12), tolerance = 0.01)
})

test_that("alpha is composited onto the background", {
  px <- pixels_as_double(image_decode_one(local_rgba_file(), "black"))

  expect_equal(as.vector(px[,, 1]), rep(0.5, 12), tolerance = 0.01)
  expect_all_equal(as.vector(px[,, 2]), 0)
  expect_all_equal(as.vector(px[,, 3]), 0)
})

test_that("grayscale with alpha is decoded to one channel", {
  px <- pixels_as_double(image_decode_one(local_gray_alpha_file()))

  expect_identical(dim(px), c(3L, 4L, 1L))
  expect_equal(as.vector(px), rep(0.75, 12), tolerance = 0.01)
})

test_that("grayscale with alpha on a colored background is decoded to color", {
  px <- pixels_as_double(image_decode_one(local_gray_alpha_file(), "red"))

  expect_identical(dim(px), c(3L, 4L, 3L))
  expect_equal(as.vector(px[,, 1]), rep(0.75, 12), tolerance = 0.01)
  expect_equal(as.vector(px[,, 2]), rep(0.25, 12), tolerance = 0.01)
})

test_that("decode_rgb_bytes() keeps 8-bit samples as raw", {
  px <- decode_rgb_bytes(as.raw(1:6), width = 2, height = 1)

  expect_identical(dim(px), c(1L, 2L, 3L))
  expect_identical(px[1, 1, ], as.raw(1:3))
  expect_identical(px[1, 2, ], as.raw(4:6))
})

test_that("decode_rgb_bytes() reads one channel", {
  px <- decode_rgb_bytes(as.raw(1:6), width = 3, height = 2, channels = 1L)

  expect_identical(dim(px), c(2L, 3L, 1L))
  expect_identical(as.vector(px[1, , 1]), as.raw(c(1, 2, 3)))
  expect_identical(as.vector(px[2, , 1]), as.raw(c(4, 5, 6)))
})

test_that("decode_rgb_bytes() stores equal-byte 16-bit samples as raw", {
  bytes <- as.raw(c(10, 10, 20, 20, 30, 30, 1, 1, 2, 2, 3, 3))

  px <- decode_rgb_bytes(bytes, width = 2, height = 1)

  expect_type(px, "raw")
  expect_identical(px[1, 1, ], as.raw(c(10, 20, 30)))
  expect_identical(px[1, 2, ], as.raw(1:3))
})

test_that("decode_rgb_bytes() reads 16-bit samples in native byte order", {
  values <- c(0L, 256L, 65535L, 1L, 513L, 40000L)
  bytes <- writeBin(values, raw(), size = 2L, endian = .Platform$endian)

  px <- decode_rgb_bytes(bytes, width = 2, height = 1)

  expect_type(px, "integer")
  expect_identical(px[1, 1, ], values[1:3])
  expect_identical(px[1, 2, ], values[4:6])
})

test_that("decode_rgb_bytes() errors on an unexpected size", {
  expect_snapshot(decode_rgb_bytes(raw(5), width = 2, height = 1), error = TRUE)
})

# Pixels for use ---------------------------------------------------------------

test_that("pixels_as_double() uses the range of each depth", {
  expect_identical(
    as.vector(pixels_as_double(array(as.raw(c(0, 255)), c(1, 2, 1)))),
    c(0, 1)
  )
  expect_identical(
    as.vector(pixels_as_double(array(c(0L, 65535L), c(1, 2, 1)))),
    c(0, 1)
  )
  expect_identical(
    as.vector(pixels_as_double(array(c(0.25, 0.5), c(1, 2, 1)))),
    c(0.25, 0.5)
  )
})

test_that("pixels_for_use() applies norm per channel", {
  px <- array(as.raw(c(255, 0, 255, 0, 255, 0)), dim = c(1, 2, 3))
  norm <- list(mean = c(0.5, 0, 1), sd = c(0.5, 1, 0.5))

  expect_identical(
    as.vector(pixels_for_use(px, norm)),
    c(1, -1, 1, 0, 0, -2)
  )
})

test_that("pixels_for_use() errors on a channel mismatch", {
  px <- array(as.raw(1:2), dim = c(1, 2, 1))

  expect_snapshot(
    pixels_for_use(px, list(mean = c(0, 0, 0), sd = c(1, 1, 1))),
    error = TRUE
  )
})

# image_array() ----------------------------------------------------------------

test_that("image_array() stacks images as unit-range doubles", {
  path <- local_image_files(2)
  x <- image_ref(rep(path[[1]], 2))

  out <- image_array(x)

  expect_identical(dim(out), c(2L, 31L, 41L, 3L))
  expect_identical(out[2, 5, 5, ], c(20, 235, 100) / 255)
})

test_that("image_array() keeps each image's pixels in place", {
  gradient <- local_pixels8_file()
  x <- vctrs::vec_c(image_ref(gradient), image_ref(gradient))

  out <- image_array(x)

  expect_identical(dim(out), c(2L, 2L, 3L, 3L))
  expect_identical(out[1, , , ], local_pixels8_unit())
  expect_identical(out[2, , , ], local_pixels8_unit())
})

test_that("image_array() orders images by position", {
  first <- local_pixels8()
  second <- array(as.raw(255L - as.integer(first)), dim(first))
  x <- new_image(list(first, second))

  out <- image_array(x)
  swapped <- image_array(rev(x))

  expect_identical(out[1, , , ], swapped[2, , , ])
  expect_identical(out[2, , , ], swapped[1, , , ])
  expect_identical(out[1, , , ], local_pixels8_unit())
})

test_that("image_array() of a 16-bit file matches its samples", {
  skip_if_not(magick_has_16bit())
  out <- image_array(image_ref(local_image16_file()))

  expect_equal(
    as.vector(out),
    floor(local_image16_values() * 65535 + 0.5) / 65535,
    tolerance = 1e-12
  )
})

test_that("image_array() applies norm to decoded files", {
  norm <- list(mean = c(0.1, 0.2, 0.3), sd = c(0.5, 0.25, 2))
  x <- new_image(list(local_pixels8_file()), norm = norm)

  out <- image_array(x)[1, , , ]

  expected <- local_pixels8_unit()
  for (k in 1:3) {
    expected[,, k] <- (expected[,, k] - norm$mean[[k]]) / norm$sd[[k]]
  }
  expect_equal(out, expected, tolerance = 1e-12)
})

test_that("image_array() applies norm", {
  px <- array(as.raw(c(255, 0)), dim = c(1, 1, 2))
  x <- new_image(list(px), norm = list(mean = c(0.5, 0.5), sd = c(0.5, 0.25)))

  expect_identical(as.vector(image_array(x)), c(1, -2))
})

test_that("image_array() mixes references and pixels", {
  path <- local_image_files(1)
  x <- vctrs::vec_c(
    image_ref(path),
    new_image(list(image_decode_one(path[[1]])))
  )

  out <- image_array(x)

  expect_identical(dim(out), c(2L, 31L, 41L, 3L))
  expect_identical(out[1, , , ], out[2, , , ])
})

test_that("image_array() errors when norm has the wrong channel count", {
  px <- array(as.raw(1:2), dim = c(1, 2, 1))
  x <- new_image(list(px), norm = list(mean = c(0, 0, 0), sd = c(1, 1, 1)))

  expect_snapshot(image_array(x), error = TRUE)
})

test_that("image_array() handles an empty vector", {
  expect_identical(dim(image_array(new_image())), c(0L, 0L, 0L, 0L))
})

test_that("image_array() errors on missing or mismatched images", {
  paths <- local_image_files(2)

  expect_snapshot(image_array(image_ref(c(paths[[1]], NA))), error = TRUE)
  expect_snapshot(image_array(image_ref("does-not-exist.png")), error = TRUE)
  expect_snapshot(
    image_array(image_ref(c(NA, sprintf("missing-%02d.png", 1:12)))),
    error = TRUE
  )
  expect_snapshot(image_array(image_ref(paths)), error = TRUE)
  expect_snapshot(image_array(1), error = TRUE)

  px <- new_image(list(image_decode_one(paths[[1]])))
  broken <- vctrs::vec_c(px, image_ref("does-not-exist.png"), px)
  expect_snapshot(image_array(broken), error = TRUE)
})

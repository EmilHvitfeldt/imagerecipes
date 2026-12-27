test_that("image_example_data() returns the path and label of each image", {
  root <- local_example_root()
  out <- image_example_data("alpha")
  expect_s3_class(out, "tbl_df")
  expect_named(out, c("path", "label"))
  expect_identical(
    out$path,
    as.character(fs::path(
      root,
      c("alpha/a/a1.png", "alpha/a/a2.png", "alpha/b/b1.png", "alpha/b/b2.JPG")
    ))
  )
  expect_identical(out$label, factor(c("a", "a", "b", "b")))
})

test_that("image_example_data() does not list files that are not images", {
  local_example_root()
  expect_false("sources.csv" %in% basename(image_example_data("alpha")$path))
})

test_that("image_example_data() is deterministic and sorted", {
  local_example_root()
  out <- image_example_data("alpha")
  expect_identical(out, image_example_data("alpha"))
  expect_identical(out$path, sort(out$path, method = "radix"))
})

test_that("the paths of image_example_data() can be read", {
  local_example_root()
  out <- image_example_data("alpha")
  px <- purrr::map(vctrs::vec_data(image_ref(out$path)), image_decode_one)
  expect_all_true(!purrr::map_lgl(px, is.null))
})

test_that("image_example_path() returns the path of one image", {
  local_example_root()
  data <- image_example_data("alpha")
  expect_identical(image_example_path("alpha"), data$path[[1]])
  expect_identical(image_example_path("alpha", 3), data$path[[3]])
  expect_identical(image_example_path("beta"), image_example_data("beta")$path)
})

test_that("image_example_data() and image_example_path() check their arguments", {
  local_example_root()
  expect_snapshot(error = TRUE, {
    image_example_data()
    image_example_data("gamma")
    image_example_data(1)
    image_example_path()
    image_example_path("gamma")
    image_example_path("alpha", index = 0)
    image_example_path("alpha", index = 5)
    image_example_path("alpha", index = "a")
  })
})

test_that("example_sets() lists the directories of the root", {
  local_example_root()
  expect_identical(example_sets(), c("alpha", "beta"))
})

test_that("example_sets() is empty when there is no example data", {
  testthat::local_mocked_bindings(example_root = \() "")
  expect_identical(example_sets(), character())
})

test_that("each shipped set lists its files in sources.csv", {
  for (name in example_sets()) {
    dir <- file.path(example_root(), name)
    sources <- utils::read.csv(file.path(dir, "sources.csv"))
    files <- sub(paste0("^", dir, "/"), "", image_example_data(name)$path)
    expect_identical(sort(sources$file, method = "radix"), files, label = name)
  }
})

test_that("each shipped set has a help topic", {
  topics <- example_topics()
  expect_in("image_example_data", topics)
  expect_in(
    purrr::map_chr(example_sets(), \(x) paste0("image_example_", x)),
    topics
  )
})

test_that("the fashion set is 50 gray 28 x 28 images", {
  out <- image_example_data("fashion")
  expect_identical(nrow(out), 50L)
  expect_all_equal(as.integer(table(out$label)), 5L)
  expect_identical(nlevels(out$label), 10L)
  dims <- purrr::map_chr(out$path, \(p) {
    paste(dim(image_decode_one(p)), collapse = "x")
  })
  expect_all_equal(dims, "28x28x1")
})

test_that("the nature set is 24 color images of different sizes", {
  out <- image_example_data("nature")
  expect_identical(nrow(out), 24L)
  expect_all_equal(as.integer(table(out$label)), 6L)
  expect_identical(levels(out$label), c("birds", "fungi", "insects", "plants"))
  dims <- purrr::map(out$path, \(p) dim(image_decode_one(p)))
  expect_all_equal(purrr::map_int(dims, 3), 3L)
  expect_gt(length(unique(dims)), 1L)
  expect_all_equal(purrr::map_int(dims, \(d) max(d[1:2])), 200L)
})

test_that("the tiles set is 50 color 64 x 64 images", {
  out <- image_example_data("tiles")
  expect_identical(nrow(out), 50L)
  expect_all_equal(as.integer(table(out$label)), 5L)
  expect_identical(nlevels(out$label), 10L)
  dims <- purrr::map_chr(out$path, \(p) {
    paste(dim(image_decode_one(p)), collapse = "x")
  })
  expect_all_equal(dims, "64x64x3")
})

test_that("the sprites set is 20 images of different sizes with alpha", {
  out <- image_example_data("sprites")
  expect_identical(nrow(out), 20L)
  expect_all_equal(as.integer(table(out$label)), 4L)
  expect_identical(
    levels(out$label),
    c("enemies", "lasers", "meteors", "power_ups", "ships")
  )
  info <- purrr::map(out$path, \(p) magick::image_info(magick::image_read(p)))
  expect_all_true(purrr::map_lgl(info, \(x) x$matte))
  expect_gt(
    length(unique(purrr::map_chr(info, \(x) paste(x$width, x$height)))),
    1L
  )
})

test_that("the leaves set is 8 color images of two shapes", {
  out <- image_example_data("leaves")
  expect_identical(nrow(out), 8L)
  expect_all_equal(as.integer(table(out$label)), 4L)
  expect_identical(levels(out$label), c("BLD", "No_BLD"))
  dims <- purrr::map(out$path, \(p) dim(image_decode_one(p)))
  expect_all_equal(purrr::map_int(dims, 3), 3L)
  expect_gt(length(unique(dims)), 1L)
  expect_all_equal(purrr::map_int(dims, \(d) max(d[1:2])), 512L)
})

test_that("step_image_read() makes references and decodes nothing", {
  paths <- local_image_files(3)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_s3_class(res$path, "imagerecipes_image")
  expect_identical(res$path, image_ref(paths))
})

test_that("string and factor path columns give the same result", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  as_string <- recipe(y ~ path, data = dat, strings_as_factors = FALSE) |>
    step_image_read(path) |>
    prep() |>
    bake(new_data = NULL)
  as_factor <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(as_string$path, as_factor$path)
})

test_that("a non-path column errors in prep()", {
  dat <- tibble::tibble(path = 1:2, y = 1:2)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("grayscale files follow mode", {
  path <- local_gray_files(1)
  dat <- tibble::tibble(path = path, y = 1L)
  channels <- function(mode) {
    res <- recipe(y ~ path, data = dat) |>
      step_image_read(path, mode = mode) |>
      prep() |>
      bake(new_data = NULL)
    dim(image_decode_one(vctrs::vec_data(res$path)[[1]]))[[3]]
  }

  expect_identical(channels("asis"), 1L)
  expect_identical(channels("gray"), 1L)
  expect_identical(channels("rgb"), 3L)
})

test_that("mode = 'gray' gives one channel for color files", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path, mode = "gray") |>
    prep() |>
    bake(new_data = NULL)
  px <- image_decode_one(vctrs::vec_data(res$path)[[1]])

  expect_identical(dim(px)[[3]], 1L)
  expect_identical(image_contract(res$path)$channels, 1L)
})

test_that("mode forces the contract without a mixed-channel warning", {
  paths <- c(local_image_files(1), local_gray_files(1))
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path, mode = "rgb") |>
    prep() |>
    bake(new_data = NULL)

  expect_no_warning(contract <- image_contract(res$path))
  expect_identical(contract$channels, 3L)
})

test_that("missing and NA paths give missing images", {
  paths <- c(local_image_files(1), "does-not-exist.png", NA)
  dat <- tibble::tibble(path = paths, y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE))
})

test_that("a broken file is found when it is decoded, not when it is read", {
  paths <- c(local_image_files(1), local_broken_file())
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path, on_error = "error") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, FALSE))
  expect_null(image_decode_one(vctrs::vec_data(res$path)[[2]]))
})

test_that("on_error = 'error' errors with the rows and paths", {
  dat <- tibble::tibble(path = c(local_image_files(1), "a.png", NA), y = 1:3)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path, on_error = "error")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("orient applies the EXIF orientation flag", {
  path <- local_exif_file()
  dat <- tibble::tibble(path = path, y = 1L)
  decode <- function(orient) {
    res <- recipe(y ~ path, data = dat) |>
      step_image_read(path, orient = orient) |>
      prep() |>
      bake(new_data = NULL)
    image_decode_one(vctrs::vec_data(res$path)[[1]])
  }

  expect_identical(dim(decode(TRUE))[1:2], c(4L, 2L))
  expect_identical(dim(decode(FALSE))[1:2], c(2L, 4L))
  expect_identical(
    image_contract(
      bake(
        prep(step_image_read(recipe(y ~ path, data = dat), path)),
        NULL
      )$path,
      size = TRUE
    )$size,
    c(4L, 2L)
  )
})

test_that("size resizes when the file is decoded", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  decode <- function(size) {
    res <- recipe(y ~ path, data = dat) |>
      step_image_read(path, size = size) |>
      prep() |>
      bake(new_data = NULL)
    list(
      px = image_decode_one(vctrs::vec_data(res$path)[[1]]),
      contract = image_contract(res$path, size = TRUE)
    )
  }

  expect_identical(dim(decode(c(8, 4))$px)[1:2], c(4L, 8L))
  expect_identical(dim(decode(6)$px)[1:2], c(6L, 6L))
  expect_identical(decode(c(8, 4))$contract$size, c(4L, 8L))
})

test_that("references carry their options and no pixels", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path, mode = "gray", orient = FALSE, size = c(8, 4)) |>
    prep() |>
    bake(new_data = NULL)
  el <- vctrs::vec_data(res$path)[[1]]

  expect_identical(
    attr(el, "decode"),
    list(mode = "gray", orient = FALSE, size = c(8L, 4L))
  )
  expect_identical(format(res$path), paste0("ref: img0", 1:2, ".png"))
})

test_that("bad arguments error in prep()", {
  dat <- tibble::tibble(path = "a.png", y = 1L)
  rec <- function(...) {
    recipe(y ~ path, data = dat) |> step_image_read(path, ...)
  }

  expect_snapshot(prep(rec(size = 0)), error = TRUE)
  expect_snapshot(prep(rec(size = c(1, 2, 3))), error = TRUE)
  expect_snapshot(prep(rec(size = 1e10)), error = TRUE)
  expect_snapshot(prep(rec(orient = NA)), error = TRUE)
  expect_snapshot(rec(mode = "cmyk"), error = TRUE)
  expect_snapshot(rec(on_error = "warn"), error = TRUE)
})

test_that("prep() checks mode and on_error on an edited step", {
  dat <- tibble::tibble(path = "a.png", y = 1L)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)
  bad_mode <- rec
  bad_mode$steps[[1]]$mode <- "cmyk"
  bad_on_error <- rec
  bad_on_error$steps[[1]]$on_error <- "warn"

  expect_snapshot(prep(bad_mode), error = TRUE)
  expect_snapshot(prep(bad_on_error), error = TRUE)
})

test_that("decode options survive slicing and combining", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path, mode = "gray", size = c(8, 4)) |>
    prep() |>
    bake(new_data = NULL)
  opts <- list(mode = "gray", orient = TRUE, size = c(8L, 4L))

  expect_identical(attr(vctrs::vec_data(res$path[2])[[1]], "decode"), opts)
  expect_identical(
    attr(vctrs::vec_data(vctrs::vec_c(res$path, res$path))[[3]], "decode"),
    opts
  )
  expect_identical(
    attr(vctrs::vec_data(as_image(vctrs::vec_data(res$path)))[[1]], "decode"),
    opts
  )
})

test_that("the read check does not decode the files", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  local_mocked_bindings(
    image_decode_one = function(...) stop("decoded")
  )

  expect_no_error(
    recipe(y ~ path, data = dat) |>
      step_image_read(path, on_error = "error") |>
      prep()
  )
})

test_that("step_indicate_na() and step_naomit() work on the column", {
  paths <- c(local_image_files(1), "does-not-exist.png", NA)
  dat <- tibble::tibble(path = paths, y = 1:3)

  indicated <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_indicate_na(path) |>
    prep() |>
    bake(new_data = NULL)
  omitted <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_naomit(path, skip = FALSE) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(indicated$na_ind_path, c(0L, 1L, 1L))
  expect_identical(omitted$y, 1L)
})

test_that("later steps pass missing images through", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  new <- tibble::tibble(path = c(paths[[1]], NA, "does-not-exist.png"), y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    step_image_resize(path, width = 4, height = 4) |>
    prep() |>
    bake(new_data = new)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE))
})

test_that("tidy() reports the options", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read(path, mode = "rgb", size = c(8, 4), id = "read")

  expect_identical(
    tidy(rec, number = 1),
    tibble::tibble(
      terms = "path",
      mode = "rgb",
      orient = TRUE,
      size = "8x4",
      id = "read"
    )
  )
  expect_identical(tidy(rec, number = 1), tidy(prep(rec), number = 1))
})

test_that("tidy() on an untrained step tolerates an invalid size", {
  rec <- function(size) {
    recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
      step_image_read(path, size = size)
  }

  expect_no_warning(res <- tidy(rec("a"), number = 1))
  expect_identical(res$size, "a")
  expect_identical(tidy(rec(2.7), number = 1)$size, "2.7x2.7")
})

test_that("printing shows the options that differ from the defaults", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read(
      path,
      mode = "gray",
      orient = FALSE,
      size = 4,
      on_error = "error"
    )

  expect_snapshot(print(rec))
})

test_that("URLs are not checked, so they never give a missing image", {
  url <- "https://example.com/a.png"
  dat <- tibble::tibble(path = url, y = 1L)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path, on_error = "error") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), FALSE)
  expect_identical(ref_path(vctrs::vec_data(res$path)[[1]]), url)
})

test_that("directories and empty strings give missing images", {
  dat <- tibble::tibble(path = c(local_image_files(1), tempdir(), ""), y = 1:3)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), c(FALSE, TRUE, TRUE))
})

test_that("unreadable files give missing images", {
  skip_on_os("windows")
  skip_on_cran()
  path <- withr::local_tempfile(fileext = ".png")
  file.copy(local_image_files(1), path)
  Sys.chmod(path, "000")
  skip_if(file.access(path, 4L) == 0L, "files are readable regardless of mode")
  dat <- tibble::tibble(path = path, y = 1L)

  res <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(is.na(res$path), TRUE)
})

test_that("on_error = 'error' reports one bad image", {
  dat <- tibble::tibble(path = c(local_image_files(1), "a.png"), y = 1:2)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path, on_error = "error")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("on_error = 'error' shows only the first 10 bad images", {
  dat <- tibble::tibble(path = paste0("missing", 1:12, ".png"), y = 1:12)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path, on_error = "error")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("on_error = 'error' also errors when baking new data", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  new <- tibble::tibble(path = c(paths[[1]], "a.png"), y = 1:2)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path, on_error = "error") |>
    prep()

  expect_snapshot(bake(rec, new_data = new), error = TRUE)
})

test_that("every selected column is read", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(a = paths, b = rev(paths), y = 1:2)

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_read(a, b) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$a, image_ref(paths))
  expect_identical(res$b, image_ref(rev(paths)))
})

test_that("on_error = 'error' names the column with the bad path", {
  dat <- tibble::tibble(a = local_image_files(2), b = c("a.png", NA), y = 1:2)
  rec <- recipe(y ~ a + b, data = dat) |>
    step_image_read(a, b, on_error = "error")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("skip = TRUE leaves new data as paths", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(path = paths, y = 1:2)
  rec <- recipe(y ~ path, data = dat, strings_as_factors = FALSE) |>
    step_image_read(path, skip = TRUE) |>
    prep()

  expect_identical(bake(rec, new_data = dat), dat)
  expect_s3_class(bake(rec, new_data = NULL)$path, "imagerecipes_image")
})

test_that("an image column is not a path column", {
  dat <- tibble::tibble(path = image_ref(local_image_files(2)), y = 1:2)
  rec <- recipe(y ~ path, data = dat) |> step_image_read(path)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("tidy() reports a missing size as NA", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read(path)

  expect_identical(tidy(rec, number = 1)$size, NA_character_)
  expect_identical(tidy(prep(rec), number = 1)$size, NA_character_)
})

# Infrastructure ---------------------------------------------------------------

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(path = "a.png", y = 1L)
  rec <- recipe(y ~ path, data = dat, strings_as_factors = FALSE) |>
    step_image_read() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("printing", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read(path)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("bake() errors when a needed column is missing", {
  paths <- local_image_files(1)
  dat <- tibble::tibble(path = paths, y = 1L)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep()

  expect_snapshot(
    bake(rec, new_data = dat[, "y"]),
    error = TRUE
  )
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(path = "a.png", y = 1L)
  rec <- recipe(y ~ path, data = dat) |>
    step_image_read(path) |>
    prep()

  expect_identical(nrow(bake(rec, new_data = dat[0, ])), 0L)
  expect_identical(nrow(bake(rec, new_data = dat[1, ])), 1L)
})

test_that("empty printing", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("required_pkgs() lists magick", {
  rec <- recipe(y ~ path, data = tibble::tibble(path = "a.png", y = 1L)) |>
    step_image_read(path)

  expect_identical(
    required_pkgs(rec$steps[[1]]),
    c("imagerecipes", "magick")
  )
})

test_that("step_image_metadata() reads the file fields", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(img = image_ref(paths), y = 1:2)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(
      img,
      fields = c("width", "height", "aspect_ratio", "file_size", "format")
    ) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(
    res,
    c(
      "y",
      "img_width",
      "img_height",
      "img_aspect_ratio",
      "img_file_size",
      "img_format"
    )
  )
  expect_identical(res$img_width, c(41L, 42L))
  expect_identical(res$img_height, c(31L, 32L))
  expect_identical(res$img_aspect_ratio, c(41 / 31, 42 / 32))
  expect_identical(res$img_file_size, as.numeric(fs::file_size(paths)))
  expect_identical(res$img_format, c("PNG", "PNG"))
})

test_that("fields come out in the order they are given", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("format", "width")) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", "img_format", "img_width"))
})

test_that("the size has the EXIF orientation applied", {
  path <- local_exif_file()
  dat <- tibble::tibble(img = image_ref(path), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("width", "height")) |>
    prep() |>
    bake(new_data = NULL)

  px <- image_decode_one(path)
  expect_identical(res$img_width, dim(px)[[2]])
  expect_identical(res$img_height, dim(px)[[1]])
})

test_that("bit_depth is the depth of the decoded samples", {
  skip_if_not(magick_has_16bit())
  paths <- c(
    local_image16_file(),
    local_image16_as8_file(),
    local_image_files(1)
  )
  dat <- tibble::tibble(img = image_ref(paths), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = "bit_depth") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_bit_depth, c(16L, 8L, 8L))
})

test_that("the original file is read after other steps", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(img = paths, y = 1:2)

  res <- recipe(y ~ img, data = dat) |>
    step_image_read(img) |>
    step_image_resize(img, width = 5, height = 5) |>
    step_image_normalize(img) |>
    step_image_metadata(img, fields = c("width", "height")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_width, c(41L, 42L))
  expect_identical(res$img_height, c(31L, 32L))
})

test_that("decoded pixels keep the path they came from", {
  paths <- local_image_files(2)
  dat <- tibble::tibble(img = paths, y = 1:2)

  res <- recipe(y ~ img, data = dat) |>
    step_image_read(img) |>
    step_image_metadata(img, fields = "width", keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_width, c(41L, 42L))
  expect_s3_class(res$img, "imagerecipes_image")
})

test_that("missing images and files give NA", {
  paths <- local_image_files(1)
  dat <- tibble::tibble(
    img = as_image(list(
      paths,
      NULL,
      "does-not-exist.png",
      local_broken_file(),
      local_pixels_channels(3)
    )),
    y = 1:5
  )

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("width", "file_size", "format")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_width, c(41L, rep(NA_integer_, 4)))
  expect_identical(res$img_format[1], "PNG")
  expect_identical(res$img_format[2:3], rep(NA_character_, 2))
  expect_identical(res$img_format[[5]], NA_character_)
  expect_identical(res$img_file_size[c(2, 3, 5)], rep(NA_real_, 3))
})

test_that("a directory gives NA", {
  dat <- tibble::tibble(img = image_ref(withr::local_tempdir()), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = "file_size") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_file_size, NA_real_)
})

test_that("existing columns with the same name are an error", {
  dat <- tibble::tibble(
    img = image_ref(local_image_files(1)),
    img_width = 1L,
    y = 1L
  )
  rec <- recipe(y ~ ., data = dat) |>
    step_image_metadata(img, fields = "width")

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("a file with several frames uses the first, with a warning", {
  dat <- tibble::tibble(img = image_ref(local_multiframe_file()), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = "width")

  expect_snapshot(res <- bake(prep(rec), new_data = NULL))
  expect_identical(res$img_width, 4L)
})

test_that("the timestamp falls back to CreateDate", {
  expect_identical(
    exif_timestamp(
      c("2020:05:06 07:08:09", NA, "bad"),
      c("2000:01:01 00:00:00", "2001:02:03 04:05:06", NA)
    ),
    as.POSIXct(
      c("2020-05-06 07:08:09", "2001-02-03 04:05:06", NA),
      tz = "UTC"
    )
  )
})

test_that("camera_name() does not repeat the make", {
  expect_identical(
    camera_name(
      c("Canon", "NIKON", "Sony", NA, "Leica", NA),
      c("Canon EOS 5D", "NIKON D850", "A7", "Pixel 8", NA, NA)
    ),
    c("Canon EOS 5D", "NIKON D850", "Sony A7", "Pixel 8", "Leica", NA)
  )
})

test_that("the EXIF fields are read", {
  dat <- tibble::tibble(img = image_ref(local_camera_file()), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = exif_fields) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("y", paste0("img_", exif_fields)))
  expect_identical(res$img_camera, "Canon EOS 5D")
  expect_identical(res$img_iso, 400)
  expect_identical(res$img_exposure, 0.004)
  expect_identical(res$img_aperture, 2.8)
  expect_identical(res$img_focal_length, 50)
  expect_identical(
    res$img_timestamp,
    as.POSIXct("2020-05-06 07:08:09", tz = "UTC")
  )
})

test_that("the EXIF fields and the file fields can be read together", {
  dat <- tibble::tibble(img = image_ref(local_camera_file()), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("height", "iso", "format")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_height, 4L)
  expect_identical(res$img_iso, 400)
  expect_identical(res$img_format, "JPEG")
})

test_that("tags a file doesn't have give NA", {
  paths <- c(
    local_camera_file(),
    local_image_files(1),
    local_camera_file(make = "")
  )
  dat <- tibble::tibble(img = image_ref(paths), y = 1:3)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("iso", "camera", "timestamp")) |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_iso, c(400, NA, 400))
  expect_identical(res$img_camera, c("Canon EOS 5D", NA, "Canon EOS 5D"))
  expect_identical(
    res$img_timestamp,
    as.POSIXct(c("2020-05-06 07:08:09", NA, "2020-05-06 07:08:09"), tz = "UTC")
  )
})

test_that("a JPEG is read at a small scale when only the EXIF fields are asked for", {
  seen <- list()
  local_mocked_bindings(
    read_first_frame = function(path, defines = NULL) {
      seen <<- c(seen, list(defines))
      magick::image_read(path, defines = defines)[1]
    }
  )
  dat <- tibble::tibble(img = image_ref(local_camera_file()), y = 1L)
  rec <- recipe(y ~ img, data = dat)

  prep(step_image_metadata(rec, img, fields = "iso"))
  prep(step_image_metadata(rec, img, fields = c("iso", "width")))

  expect_identical(seen, list(c("jpeg:size" = "1x1"), NULL))
})

test_that("file_size does not read the file with magick", {
  local_mocked_bindings(
    read_metadata_file = function(path, fields, gps) stop("read")
  )
  paths <- local_image_files(2)
  dat <- tibble::tibble(img = image_ref(paths), y = 1:2)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = "file_size") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$img_file_size, as.numeric(fs::file_size(paths)))
})

test_that("the location is only taken with gps = TRUE", {
  dat <- tibble::tibble(img = image_ref(local_camera_file()), y = 1L)
  rec <- recipe(y ~ img, data = dat)

  res <- rec |>
    step_image_metadata(img, fields = "iso") |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("y", "img_iso"))

  res <- rec |>
    step_image_metadata(img, fields = "width", gps = TRUE) |>
    prep() |>
    bake(new_data = NULL)
  expect_named(res, c("y", "img_width", "img_latitude", "img_longitude"))
  expect_identical(res$img_latitude, -40.5)
  expect_identical(res$img_longitude, -10.25)
})

test_that("exif_values() takes the location only when asked", {
  tags <- c(
    GPSLatitude = "51/1,30/1,36/1",
    GPSLatitudeRef = "N",
    GPSLongitude = "0/1,7/1,30/1",
    GPSLongitudeRef = "E"
  )

  expect_identical(exif_values(tags, "iso", FALSE), list(iso = NA_real_))
  expect_identical(
    exif_values(tags, character(), TRUE),
    list(latitude = 51.51, longitude = 0.125)
  )
})

test_that("exif_degrees() needs a reference", {
  expect_identical(exif_degrees("40/1", "S"), -40)
  expect_identical(exif_degrees("40/1,30/1", "N"), 40.5)
  expect_identical(exif_degrees("40/1,30/1,0/1", NA_character_), NA_real_)
  expect_identical(exif_degrees("40/1,30/1,0/1", "X"), NA_real_)
  expect_identical(exif_degrees("a/1", "N"), NA_real_)
  expect_identical(exif_degrees(NA_character_, "N"), NA_real_)
})

test_that("exif_number() reads numbers and rationals", {
  expect_identical(exif_number("400"), 400)
  expect_identical(exif_number("1/250"), 0.004)
  expect_identical(exif_number("1/0"), NA_real_)
  expect_identical(exif_number("fast"), NA_real_)
  expect_identical(exif_number(NA_character_), NA_real_)
})

test_that("exif_values() uses the older tag names and a fallback time", {
  tags <- c(ISOSpeedRatings = "200", DateTimeDigitized = "2001:02:03 04:05:06")

  expect_identical(
    exif_values(tags, c("iso", "timestamp"), FALSE),
    list(iso = 200, timestamp = as.POSIXct("2001-02-03 04:05:06", tz = "UTC"))
  )
})

test_that("keep_original_cols keeps the image column", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)

  res <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = "width", keep_original_cols = TRUE) |>
    prep() |>
    bake(new_data = NULL)

  expect_named(res, c("img", "y", "img_width"))
  expect_identical(res$img, dat$img)
})

test_that("every selected column is read", {
  dat <- tibble::tibble(
    a = image_ref(local_image_files(1)),
    b = image_ref(local_image_files(1, width = 10)),
    y = 1L
  )

  res <- recipe(y ~ a + b, data = dat) |>
    step_image_metadata(a, b, fields = "width") |>
    prep() |>
    bake(new_data = NULL)

  expect_identical(res$a_width, 41L)
  expect_identical(res$b_width, 11L)
})

test_that("a column that is not an image is an error", {
  dat <- tibble::tibble(img = "a.png", y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_metadata(img)

  expect_snapshot(prep(rec), error = TRUE)
})

test_that("bad arguments are errors", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat)

  expect_snapshot(
    prep(step_image_metadata(rec, img, fields = character())),
    error = TRUE
  )
  expect_snapshot(
    prep(step_image_metadata(rec, img, fields = "colour")),
    error = TRUE
  )
  expect_snapshot(
    prep(step_image_metadata(rec, img, gps = "yes")),
    error = TRUE
  )
})

test_that("tidy() lists the columns", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("width", "iso"), gps = TRUE, id = "a")

  expected <- tibble::tibble(
    terms = "img",
    value = c("width", "iso", "latitude", "longitude"),
    id = "a"
  )
  expect_identical(tidy(rec, number = 1), expected)
  expect_identical(tidy(prep(rec), number = 1), expected)
})

test_that("required_pkgs() lists magick only when it is needed", {
  rec <- recipe(~path, data = tibble::tibble(path = "a.png"))
  pkgs <- \(...) required_pkgs(step_image_metadata(rec, path, ...)$steps[[1]])

  expect_identical(pkgs(fields = "width"), c("imagerecipes", "magick"))
  expect_identical(pkgs(fields = "iso"), c("imagerecipes", "magick"))
  expect_identical(pkgs(fields = "file_size"), "imagerecipes")
  expect_identical(
    pkgs(fields = "file_size", gps = TRUE),
    c("imagerecipes", "magick")
  )
})

# Infrastructure ---------------------------------------------------------------

test_that("printing", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_metadata(img)

  expect_snapshot(print(rec))
  expect_snapshot(prep(rec))
})

test_that("empty printing", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_metadata()

  expect_snapshot(rec)
  expect_snapshot(prep(rec))
})

test_that("empty selection prep() and bake() adjust the data", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_metadata() |>
    prep()

  expect_identical(bake(rec, new_data = NULL), dat)
  expect_identical(bake(rec, new_data = dat), dat)
})

test_that("empty selection tidy() method works", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |> step_image_metadata()

  expect_identical(nrow(tidy(rec, number = 1)), 0L)
  expect_identical(nrow(tidy(prep(rec), number = 1)), 0L)
})

test_that("bake() errors when a needed column is missing", {
  dat <- tibble::tibble(img = image_ref(local_image_files(1)), y = 1L)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = "width") |>
    prep()

  expect_snapshot(bake(rec, new_data = dat[, "y"]), error = TRUE)
})

test_that("0 and 1 rows data work in bake method", {
  dat <- tibble::tibble(img = image_ref(local_image_files(2)), y = 1:2)
  rec <- recipe(y ~ img, data = dat) |>
    step_image_metadata(img, fields = c("width", "format", "timestamp")) |>
    prep()

  res0 <- bake(rec, new_data = dat[0, ])
  res1 <- bake(rec, new_data = dat[1, ])

  expect_identical(nrow(res0), 0L)
  expect_identical(ncol(res0), 4L)
  expect_identical(nrow(res1), 1L)
  expect_identical(ncol(res1), 4L)
})

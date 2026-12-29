# Writes small synthetic images to a temporary directory and returns their
# paths. Image i is a solid color that depends on i, so results are known.
local_image_files <- function(
  n = 4,
  width = 40,
  height = 30,
  env = parent.frame()
) {
  dir <- withr::local_tempdir(.local_envir = env)
  paths <- file.path(dir, sprintf("img%02d.png", seq_len(n)))
  for (i in seq_len(n)) {
    color <- sprintf("#%02x%02x%02x", i * 20, 255 - i * 20, 100)
    img <- magick::image_blank(width + i, height + i, color = color)
    magick::image_write(img, paths[[i]], format = "png")
  }
  paths
}

local_broken_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  writeLines("not an image", path)
  path
}

# A 2 x 2 PNG written at 16-bit. `local_image16_values()` are the samples.
local_image16_values <- function() {
  c(0, 0.5, 1, 0.25, 0.123456, 0.9, 0.3, 0.6, 0.7, 0.1, 0.2, 0.8)
}

local_image16_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  img <- magick::image_read(array(local_image16_values(), dim = c(2, 2, 3)))
  img <- magick::image_convert(img, type = "TrueColor")
  magick::image_write(img, path, format = "png", depth = 16)
  path
}

local_cmyk_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".tif", .local_envir = env)
  img <- magick::image_blank(4, 3, color = "#336699")
  img <- magick::image_convert(img, colorspace = "CMYK")
  magick::image_write(img, path, format = "tiff")
  path
}

local_palette_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  img <- magick::image_read("rose:")
  magick::image_write(magick::image_quantize(img, max = 8), path, "png8")
  path
}

local_multiframe_file <- function(env = parent.frame()) {
  path <- file.path(withr::local_tempdir(.local_envir = env), "frames.gif")
  frames <- magick::image_join(
    magick::image_blank(4, 3, color = "red"),
    magick::image_blank(4, 3, color = "blue")
  )
  magick::image_write(magick::image_animate(frames), path)
  path
}

# TRUE when ImageMagick can give 16 bits per sample. A Q8 build ignores `depth`.
magick_has_16bit <- function() {
  img <- magick::image_blank(1, 1, color = "#336699")
  length(magick::image_write(img, format = "rgb", depth = 16)) == 6L
}

local_rgba_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  img <- magick::image_blank(4, 3, color = "#ff000080")
  magick::image_write(img, path, format = "png32")
  path
}

local_gray_alpha_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  img <- magick::image_blank(4, 3, color = "#80808080")
  img <- magick::image_convert(img, type = "GrayscaleMatte")
  magick::image_write(img, path, format = "png")
  path
}

local_float_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".tif", .local_envir = env)
  img <- magick::image_read(array(local_image16_values(), dim = c(2, 2, 3)))
  magick::image_write(img, path, format = "tiff", depth = 32)
  path
}

# A 2 x 3 8-bit PNG where every sample differs, so any flip or transpose of
# rows, columns or channels changes the result. `local_pixels8()` is the
# expected raw array.
local_pixels8 <- function() {
  array(as.raw(seq(10L, by = 13L, length.out = 18L)), dim = c(2, 3, 3))
}

local_pixels8_unit <- function() {
  px <- local_pixels8()
  array(as.integer(px) / 255, dim = dim(px))
}

local_pixels8_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  img <- magick::image_read(local_pixels8_unit())
  magick::image_write(img, path, format = "png")
  path
}

# A 16-bit PNG whose samples are all exact 8-bit values, so nothing is lost
# when it is stored as 8-bit.
local_image16_as8_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".png", .local_envir = env)
  img <- magick::image_read(local_pixels8_unit())
  img <- magick::image_convert(img, type = "TrueColor")
  magick::image_write(img, path, format = "png", depth = 16)
  path
}

# Starts two workers that have imagerecipes loaded, from source when the tests
# run under `load_all()`.
local_psock_cluster <- function(env = parent.frame()) {
  cl <- parallel::makeCluster(2)
  withr::defer(parallel::stopCluster(cl), envir = env)
  dev <- "pkgload" %in%
    loadedNamespaces() &&
    pkgload::is_dev_package("imagerecipes")
  if (dev) {
    path <- getNamespaceInfo("imagerecipes", "path")
    parallel::clusterCall(cl, pkgload::load_all, path, quiet = TRUE)
  } else {
    parallel::clusterEvalQ(cl, library(imagerecipes))
  }
  cl
}

# Writes small solid gray PNG files, which decode to one channel.
local_gray_files <- function(n = 3, env = parent.frame()) {
  dir <- withr::local_tempdir(.local_envir = env)
  paths <- file.path(dir, sprintf("gray%02d.png", seq_len(n)))
  for (i in seq_len(n)) {
    img <- magick::image_blank(8 + i, 6 + i, color = sprintf("gray%d", i * 20))
    img <- magick::image_convert(img, colorspace = "gray")
    magick::image_write(img, paths[[i]], format = "png")
  }
  paths
}

# An 8-bit pixel array with the given number of channels, whose samples all
# differ.
local_pixels_channels <- function(channels, height = 2, width = 3) {
  n <- height * width * channels
  array(
    as.raw(seq(20L, by = 7L, length.out = n) %% 256L),
    dim = c(height, width, channels)
  )
}

# A 4 x 2 JPEG (width x height) with a blue pixel in the top left corner and an
# EXIF orientation flag of 6 (rotate 90 degrees clockwise). Decoded with
# orient = TRUE it is 2 x 4, and without it 4 x 2.
local_exif_file <- function(env = parent.frame()) {
  path <- withr::local_tempfile(fileext = ".jpg", .local_envir = env)
  img <- magick::image_blank(4, 2, color = "red")
  img <- magick::image_composite(
    img,
    magick::image_blank(1, 1, color = "blue"),
    offset = "+0+0"
  )
  jpg <- magick::image_write(img, format = "jpeg")
  exif <- as.raw(c(
    0xFF,
    0xE1,
    0x00,
    0x22,
    0x45,
    0x78,
    0x69,
    0x66,
    0x00,
    0x00,
    0x49,
    0x49,
    0x2A,
    0x00,
    0x08,
    0x00,
    0x00,
    0x00,
    0x01,
    0x00,
    0x12,
    0x01,
    0x03,
    0x00,
    0x01,
    0x00,
    0x00,
    0x00,
    0x06,
    0x00,
    0x00,
    0x00,
    0x00,
    0x00,
    0x00,
    0x00
  ))
  writeBin(c(jpg[1:2], exif, jpg[-(1:2)]), path)
  path
}

# Draws on a null PDF device, so plots write no files.
local_null_device <- function(env = parent.frame()) {
  grDevices::pdf(NULL)
  withr::defer(grDevices::dev.off(), envir = env)
}

# A small fake example-data root with two sets, and points `example_root()` at it.
# Set "alpha" has labels "a" and "b" (two images each) and set "beta" has one.
local_example_root <- function(env = parent.frame()) {
  root <- withr::local_tempdir(.local_envir = env)
  files <- c(
    "alpha/a/a1.png",
    "alpha/a/a2.png",
    "alpha/b/b1.png",
    "alpha/b/b2.JPG",
    "beta/only/o1.png"
  )
  for (i in seq_along(files)) {
    path <- file.path(root, files[[i]])
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    img <- magick::image_blank(4 + i, 3, color = "red")
    magick::image_write(img, path, format = if (i == 4) "jpeg" else "png")
  }
  writeLines("file", file.path(root, "alpha", "sources.csv"))
  testthat::local_mocked_bindings(example_root = \() root, .env = env)
  root
}

# The names of the help topics of the package, from the source or the install.
example_topics <- function() {
  path <- find.package("imagerecipes")
  rd <- if (dir.exists(file.path(path, "man"))) {
    tools::Rd_db(dir = path)
  } else {
    tools::Rd_db("imagerecipes")
  }
  sub("[.]Rd$", "", basename(names(rd)))
}

# The `no_figure` steps listed in data-raw/figures.R, without running the script.
figure_exemptions <- function() {
  exprs <- parse(test_path("../../data-raw/figures.R"))
  assignments <- Filter(
    \(e) {
      is.call(e) &&
        identical(e[[1]], as.name("<-")) &&
        identical(e[[2]], as.name("no_figure"))
    },
    exprs
  )
  eval(assignments[[1]][[3]])
}

# The bytes of a little-endian TIFF block from entries of the form
# `list(tag, type, value)`. Types are 2 (ASCII, a string), 3 (SHORT), 4 (LONG)
# and 5 (RATIONAL, a list of `c(numerator, denominator)`). `exif` and `gps` are
# the entries of the Exif and GPS IFDs, which `ifd0` points to.
tiff_bytes <- function(ifd0, exif = NULL, gps = NULL) {
  u <- function(x, size) {
    writeBin(as.integer(x), raw(), size = size, endian = "little")
  }
  encode <- function(e) {
    payload <- switch(
      as.character(e$type),
      "2" = c(charToRaw(e$value), as.raw(0)),
      "3" = u(e$value, 2),
      "4" = u(e$value, 4),
      "5" = do.call(c, lapply(e$value, \(pair) u(pair, 4)))
    )
    count <- if (e$type == 2L) length(payload) else length(e$value)
    list(tag = e$tag, type = e$type, count = count, payload = payload)
  }
  sets <- list(ifd0 = ifd0, exif = exif, gps = gps)
  sets <- Filter(Negate(is.null), sets)
  pointer <- \(tag) list(tag = tag, type = 4L, value = 0L)
  if (!is.null(exif)) {
    sets$ifd0 <- c(sets$ifd0, list(pointer(0x8769)))
  }
  if (!is.null(gps)) {
    sets$ifd0 <- c(sets$ifd0, list(pointer(0x8825)))
  }
  sets <- lapply(sets, \(entries) {
    entries <- lapply(entries, encode)
    entries[order(vapply(entries, \(e) e$tag, numeric(1)))]
  })
  sizes <- vapply(sets, \(entries) 6L + 12L * length(entries), integer(1))
  starts <- 8L + c(0L, cumsum(sizes))[seq_along(sets)]
  names(starts) <- names(sets)
  patch <- function(entries, tag, offset) {
    lapply(entries, \(e) {
      if (e$tag == tag) {
        e$payload <- u(offset, 4)
      }
      e
    })
  }
  if (!is.null(exif)) {
    sets$ifd0 <- patch(sets$ifd0, 0x8769, starts[["exif"]])
  }
  if (!is.null(gps)) {
    sets$ifd0 <- patch(sets$ifd0, 0x8825, starts[["gps"]])
  }
  data_start <- 8L + sum(sizes)
  data <- raw()
  ifds <- lapply(sets, \(entries) {
    bytes <- lapply(entries, \(e) {
      if (length(e$payload) <= 4L) {
        value <- c(e$payload, raw(4L - length(e$payload)))
      } else {
        value <- u(data_start + length(data), 4)
        data <<- c(data, e$payload, raw(length(e$payload) %% 2L))
      }
      c(u(e$tag, 2), u(e$type, 2), u(e$count, 4), value)
    })
    c(u(length(entries), 2), do.call(c, bytes), u(0L, 4))
  })
  c(charToRaw("II"), u(42L, 2), u(8L, 4), do.call(c, unname(ifds)), data)
}

# A 6 x 4 red JPEG with the EXIF tags of a camera: the make and model, the
# exposure, the ISO, the aperture, the focal length, the time and, with
# `gps = TRUE`, a location of 40.5 degrees south and 10.25 degrees west.
local_camera_file <- function(
  make = "Canon",
  model = "Canon EOS 5D",
  gps = TRUE,
  env = parent.frame()
) {
  path <- withr::local_tempfile(fileext = ".jpg", .local_envir = env)
  rational <- \(...) list(c(...))
  ifd0 <- list(
    list(tag = 0x010F, type = 2L, value = make),
    list(tag = 0x0110, type = 2L, value = model)
  )
  exif <- list(
    list(tag = 0x829A, type = 5L, value = rational(1, 250)),
    list(tag = 0x829D, type = 5L, value = rational(28, 10)),
    list(tag = 0x8827, type = 3L, value = 400L),
    list(tag = 0x9003, type = 2L, value = "2020:05:06 07:08:09"),
    list(tag = 0x920A, type = 5L, value = rational(50, 1))
  )
  gps_tags <- if (gps) {
    list(
      list(tag = 0x0001, type = 2L, value = "S"),
      list(tag = 0x0002, type = 5L, value = list(c(40, 1), c(30, 1), c(0, 1))),
      list(tag = 0x0003, type = 2L, value = "W"),
      list(tag = 0x0004, type = 5L, value = list(c(10, 1), c(15, 1), c(0, 1)))
    )
  }
  tiff <- c(charToRaw("Exif"), raw(2), tiff_bytes(ifd0, exif, gps_tags))
  size <- writeBin(length(tiff) + 2L, raw(), size = 2L, endian = "big")
  jpg <- magick::image_write(
    magick::image_blank(6, 4, color = "red"),
    format = "jpeg"
  )
  writeBin(c(jpg[1:2], as.raw(c(0xFF, 0xE1)), size, tiff, jpg[-(1:2)]), path)
  path
}

# An 8-bit pixel array of `height x width` with the given number of channels,
# every sample set to `value` (0 to 255).
local_solid_pixels <- function(value, channels = 1, height = 4, width = 4) {
  array(as.raw(value), dim = c(height, width, channels))
}

# A gray 8-bit checkerboard of 0 and 255.
local_checker_pixels <- function(height = 4, width = 4) {
  m <- outer(seq_len(height), seq_len(width), \(i, j) (i + j) %% 2 * 255)
  array(as.raw(m), dim = c(height, width, 1))
}

# A single-image data frame with a pixels column `img` and an outcome `y`.
local_quality_data <- function(...) {
  tibble::tibble(img = as_image(list(...)), y = seq_len(...length()))
}

# A gray 8-bit array of `height x width` with gradients in every direction.
local_hog_pixels <- function(height = 16, width = 16, channels = 1) {
  m <- outer(seq_len(height), seq_len(width), \(i, j) {
    (i * 7 + j * 13 + i * j) %% 256
  })
  array(as.raw(rep(m, channels)), dim = c(height, width, channels))
}

# A gray matrix with a step edge in the middle. A horizontal edge is dark above
# and bright below, a vertical edge is dark on the left and bright on the right.
local_edge_matrix <- function(
  direction = c("horizontal", "vertical"),
  size = 32
) {
  direction <- match.arg(direction)
  m <- matrix(0, size, size)
  half <- size / 2
  if (direction == "horizontal") {
    m[(half + 1):size, ] <- 1
  } else {
    m[, (half + 1):size] <- 1
  }
  m
}

# Gray ramps in 0 to 1, brighter to the right (x) or to the bottom (y).
ramp_x <- function(n = 32) {
  matrix(rep(seq_len(n) / n, each = n), nrow = n)
}

ramp_y <- function(n = 32) {
  t(ramp_x(n))
}

# A gray matrix in 0 to 1 with texture at every scale. `phase` gives different
# images.
local_texture_matrix <- function(height = 32, width = 32, phase = 0) {
  m <- outer(seq_len(height), seq_len(width), \(i, j) {
    sin(i * 0.9 + phase) + cos(j * 1.3 - phase) + sin(i * j / 9 + phase)
  })
  (m - min(m)) / (max(m) - min(m))
}

# An 8-bit array with `channels` channels of the textured matrix.
local_texture_pixels <- function(
  height = 32,
  width = 32,
  channels = 1,
  phase = 0
) {
  m <- local_texture_matrix(height, width, phase)
  array(as.raw(round(rep(m, channels) * 255)), dim = c(height, width, channels))
}

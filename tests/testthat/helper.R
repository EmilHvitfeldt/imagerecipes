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

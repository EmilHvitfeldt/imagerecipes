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

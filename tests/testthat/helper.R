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

# Builds the example image sets in inst/extdata/ (see ?image_example_data). This
# script is the provenance record of the sets: where each image comes from, how
# it was chosen and what was changed. It is not run by users and is not
# installed. Run from the package root with `source("data-raw/example-data.R")`.
#
# Each set has its own function and can be rebuilt on its own. Edit
# `sets_to_build` at the bottom. Downloads are cached in `data-raw/cache/`, or in
# the directory in the `IMAGERECIPES_CACHE` environment variable.
#
# Only MIT, CC0 and public domain sources are used. Each set writes
# `inst/extdata/<set>/<label>/<file>` and a `sources.csv` in the set directory
# with one row for each file, starting with the `file` column (the path relative
# to the set directory).

cache_dir <- Sys.getenv("IMAGERECIPES_CACHE", "data-raw/cache")
extdata <- "inst/extdata"

fetch <- function(url, dest = file.path(cache_dir, basename(url))) {
  dir.create(dirname(dest), showWarnings = FALSE, recursive = TRUE)
  if (!file.exists(dest)) {
    utils::download.file(url, dest, mode = "wb", quiet = TRUE)
  }
  dest
}

# Starts a set from scratch so removed files do not linger.
new_set_dir <- function(set) {
  dir <- file.path(extdata, set)
  unlink(dir, recursive = TRUE)
  dir.create(dir, recursive = TRUE)
  dir
}

write_sources <- function(set, sources) {
  sources <- sources[order(sources$file, method = "radix"), ]
  utils::write.csv(
    sources,
    file.path(extdata, set, "sources.csv"),
    row.names = FALSE
  )
  size <- sum(file.size(file.path(extdata, set, sources$file)))
  message(set, ": ", nrow(sources), " files, ", round(size / 1000), " KB")
}

# fashion ----------------------------------------------------------------------
#
# Fashion-MNIST (Xiao, Rasul and Vollgraf, 2017, arXiv:1708.07747), the test
# set. Copyright Zalando SE, MIT license.
# https://github.com/zalandoresearch/fashion-mnist
#
# 5 images of each of the 10 classes, drawn at random with a fixed seed. The
# 28 x 28 gray images are written as they are, as 8-bit gray PNG files.

build_fashion <- function(per_class = 5, seed = 51) {
  base <- "https://github.com/zalandoresearch/fashion-mnist/raw/master/data/fashion/"
  images <- read_idx(fetch(paste0(base, "t10k-images-idx3-ubyte.gz")))
  labels <- read_idx(fetch(paste0(base, "t10k-labels-idx1-ubyte.gz")))
  classes <- c(
    "t_shirt_top",
    "trouser",
    "pullover",
    "dress",
    "coat",
    "sandal",
    "shirt",
    "sneaker",
    "bag",
    "ankle_boot"
  )

  set.seed(seed)
  dir <- new_set_dir("fashion")
  sources <- NULL
  for (class in seq_along(classes)) {
    pool <- which(labels == class - 1L)
    for (index in sort(sample(pool, per_class))) {
      file <- sprintf(
        "%s/%s_%05d.png",
        classes[[class]],
        classes[[class]],
        index - 1L
      )
      px <- matrix(images[index, , ], 28, 28) / 255
      write_gray_png(px, file.path(dir, file))
      sources <- rbind(
        sources,
        data.frame(file = file, test_index = index - 1L, class = class - 1L)
      )
    }
  }
  write_sources("fashion", sources)
}

# Reads an IDX file (gzipped). Returns a vector for labels and an array with the
# images in the first dimension for images.
read_idx <- function(path) {
  con <- gzfile(path, "rb")
  on.exit(close(con))
  magic <- readBin(con, "integer", n = 1, size = 4, endian = "big")
  ndim <- magic %% 256L
  dims <- readBin(con, "integer", n = ndim, size = 4, endian = "big")
  bytes <- readBin(con, "integer", n = prod(dims), size = 1, signed = FALSE)
  if (ndim == 1L) {
    return(bytes)
  }
  # IDX stores images row by row, so the last dimension varies fastest
  aperm(array(bytes, dim = rev(dims)), rev(seq_along(dims)))
}

# `px` is a matrix of values in [0, 1].
write_gray_png <- function(px, path) {
  dir.create(dirname(path), showWarnings = FALSE, recursive = TRUE)
  img <- magick::image_read(array(px, dim = c(dim(px), 1)))
  img <- magick::image_convert(img, colorspace = "Gray", type = "Grayscale")
  magick::image_write(img, path, format = "png", depth = 8)
}

# Run -------------------------------------------------------------------------

sets_to_build <- c("fashion")

for (set in sets_to_build) {
  get(paste0("build_", set))()
}

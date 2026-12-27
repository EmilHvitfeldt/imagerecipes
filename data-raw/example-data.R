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

# nature -----------------------------------------------------------------------
#
# Photos from iNaturalist (https://www.inaturalist.org), through the open API
# with the filters `license=cc0` and `photo_license=cc0`, so both the
# observation and the photo are CC0 (no rights reserved). Every kept photo is
# checked again to be `cc0`. Only research grade observations are used.
#
# 6 photos of each of 4 groups (birds, plants, insects, fungi). The candidates
# are the 50 newest observations below each of four fixed observation ids
# (100, 200, 300 and 400 million), so they are spread over time, with at most
# one for each observer, so the photos are not near-duplicates from one outing
# (one observer can upload many). 6 are drawn from them with a fixed seed: 3
# landscape (wider than tall) and 3 others, since most photos are portrait.
# Photos are downloaded in the `large` size, resized to fit in 200 x 200 pixels
# (so the shape of each photo is kept and the sizes differ), stripped of all
# metadata (EXIF, so no location) and written as JPEG. `sources.csv` has the
# photo and observation ids, no user names and no coordinates.

build_nature <- function(
  per_class = 6,
  seed = 51,
  id_below = c(1e8, 2e8, 3e8, 4e8),
  per_page = 50
) {
  taxa <- c(birds = 3, plants = 47126, insects = 47158, fungi = 47170)
  dir <- new_set_dir("nature")
  sources <- NULL
  set.seed(seed)
  for (label in names(taxa)) {
    pool <- do.call(
      rbind,
      lapply(id_below, \(bound) {
        nature_candidates(taxa[[label]], bound, per_page)
      })
    )
    pool <- pool[!duplicated(pool$user_id), ]
    # most photos are portrait, so draw half from the landscape ones to get a
    # mix of shapes
    wide <- which(pool$width > pool$height)
    other <- which(!(pool$width > pool$height))
    n_wide <- per_class %/% 2
    stopifnot(length(wide) >= n_wide, length(other) >= per_class - n_wide)
    chosen <- c(
      wide[sample.int(length(wide), n_wide)],
      other[sample.int(length(other), per_class - n_wide)]
    )
    for (i in sort(chosen)) {
      photo <- pool[i, ]
      stopifnot(photo$photo_license == "cc0", photo$license == "cc0")
      url <- sub("/square[.]", "/large.", photo$url)
      cached <- file.path(
        cache_dir,
        "nature",
        paste0(photo$photo_id, "_", basename(url))
      )
      img <- magick::image_read(fetch(url, cached))
      img <- magick::image_resize(img, "200x200")
      img <- magick::image_strip(img)
      file <- sprintf("%s/%s_%.0f.jpg", label, label, photo$photo_id)
      dir.create(file.path(dir, label), showWarnings = FALSE)
      magick::image_write(
        img,
        file.path(dir, file),
        format = "jpeg",
        quality = 85
      )
      sources <- rbind(
        sources,
        data.frame(
          file = file,
          photo_id = photo$photo_id,
          observation_id = photo$observation_id,
          taxon = photo$taxon,
          license = photo$license,
          source_width = photo$width,
          source_height = photo$height
        )
      )
      Sys.sleep(0.5)
    }
  }
  write_sources("nature", sources)
}

# CC0 research grade observations of a taxon, below an observation id, one row
# for each observation with its first CC0 photo of at least 500 pixels wide.
nature_candidates <- function(taxon_id, id_below, per_page) {
  query <- paste0(
    "https://api.inaturalist.org/v1/observations",
    "?photo_license=cc0&license=cc0&quality_grade=research&photos=true",
    "&taxon_id=",
    taxon_id,
    "&id_below=",
    format(id_below, scientific = FALSE),
    "&order_by=id&order=desc&per_page=",
    per_page
  )
  res <- jsonlite::fromJSON(query)$results
  Sys.sleep(1)
  rows <- lapply(seq_len(nrow(res)), function(i) {
    photo <- res$photos[[i]]
    photo <- photo[photo$license_code %in% "cc0" & !photo$hidden, ]
    photo <- photo[photo$original_dimensions$width >= 500, ]
    if (nrow(photo) == 0L || !identical(res$license_code[[i]], "cc0")) {
      return(NULL)
    }
    data.frame(
      observation_id = res$id[[i]],
      user_id = res$user$id[[i]],
      taxon = res$taxon$name[[i]],
      license = res$license_code[[i]],
      photo_id = photo$id[[1]],
      photo_license = photo$license_code[[1]],
      url = photo$url[[1]],
      width = photo$original_dimensions$width[[1]],
      height = photo$original_dimensions$height[[1]]
    )
  })
  do.call(rbind, rows)
}

# tiles ------------------------------------------------------------------------
#
# EuroSAT, the RGB version (Helber, Bischke, Dengel and Borth, 2019, "EuroSAT: A
# Novel Dataset and Deep Learning Benchmark for Land Use and Land Cover
# Classification"), made from Sentinel-2 satellite images. MIT license. The
# data is from Zenodo, https://zenodo.org/records/7711810 (the link in the
# GitHub README, https://github.com/phelber/EuroSAT, is deprecated). The README
# also asks to follow the terms of the Copernicus Sentinel data.
#
# 5 images of each of the 10 classes, drawn at random with a fixed seed. The
# 64 x 64 JPEG files are copied as they are, with no re-encoding.

build_tiles <- function(per_class = 5, seed = 51) {
  zip <- fetch(
    "https://zenodo.org/records/7711810/files/EuroSAT_RGB.zip?download=1",
    file.path(cache_dir, "EuroSAT_RGB.zip")
  )
  members <- grep("[.]jpg$", utils::unzip(zip, list = TRUE)$Name, value = TRUE)
  members <- members[order(members, method = "radix")]
  class_of <- basename(dirname(members))
  classes <- c(
    AnnualCrop = "annual_crop",
    Forest = "forest",
    HerbaceousVegetation = "herbaceous_vegetation",
    Highway = "highway",
    Industrial = "industrial",
    Pasture = "pasture",
    PermanentCrop = "permanent_crop",
    Residential = "residential",
    River = "river",
    SeaLake = "sea_lake"
  )
  stopifnot(setequal(unique(class_of), names(classes)))

  set.seed(seed)
  dir <- new_set_dir("tiles")
  extracted <- tempfile("eurosat")
  sources <- NULL
  for (class in names(classes)) {
    pool <- members[class_of == class]
    for (member in sort(sample(pool, per_class))) {
      utils::unzip(zip, member, exdir = extracted)
      label <- classes[[class]]
      number <- sub("^.*_([0-9]+)[.]jpg$", "\\1", member)
      file <- sprintf("%s/%s_%05d.jpg", label, label, as.integer(number))
      dir.create(file.path(dir, label), showWarnings = FALSE)
      file.copy(file.path(extracted, member), file.path(dir, file))
      sources <- rbind(
        sources,
        data.frame(file = file, original_file = member, class = class)
      )
    }
  }
  write_sources("tiles", sources)
}

# sprites ----------------------------------------------------------------------
#
# "Space Shooter (Redux, plus fonts and sounds)" by Kenney Vleugels
# (https://www.kenney.nl), CC0, from OpenGameArt:
# https://opengameart.org/content/space-shooter-redux. The `license.txt` in the
# zip says CC0 and that credit is appreciated but not required.
#
# 4 images of each of 5 groups, drawn at random with a fixed seed. The groups are
# the folders of the pack: enemies, lasers, meteors and power-ups, plus the
# ships in the top folder (`PNG/`). The PNG files are copied as they are, with
# an alpha channel, so the sizes differ and both palette and true-color PNG
# files are included.

build_sprites <- function(per_class = 4, seed = 51) {
  zip <- fetch(
    "https://opengameart.org/sites/default/files/SpaceShooterRedux.zip",
    file.path(cache_dir, "SpaceShooterRedux.zip")
  )
  members <- grep(
    "^PNG/.*[.]png$",
    utils::unzip(zip, list = TRUE)$Name,
    value = TRUE
  )
  members <- members[order(members, method = "radix")]
  groups <- c(
    enemies = "^PNG/Enemies/[^/]+$",
    lasers = "^PNG/Lasers/[^/]+$",
    meteors = "^PNG/Meteors/[^/]+$",
    power_ups = "^PNG/Power-ups/[^/]+$",
    ships = "^PNG/[^/]+$"
  )

  set.seed(seed)
  dir <- new_set_dir("sprites")
  extracted <- tempfile("kenney")
  sources <- NULL
  for (label in names(groups)) {
    pool <- grep(groups[[label]], members, value = TRUE)
    for (member in sort(sample(pool, per_class))) {
      utils::unzip(zip, member, exdir = extracted)
      file <- file.path(label, basename(member))
      dir.create(file.path(dir, label), showWarnings = FALSE)
      file.copy(file.path(extracted, member), file.path(dir, file))
      sources <- rbind(
        sources,
        data.frame(file = file, original_file = member)
      )
    }
  }
  write_sources("sprites", sources)
}

# Run -------------------------------------------------------------------------

sets_to_build <- c("sprites")

for (set in sets_to_build) {
  get(paste0("build_", set))()
}

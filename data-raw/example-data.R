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

# leaves -----------------------------------------------------------------------
#
# Beech leaf disease images from the USDA National Agricultural Library:
# "Data from: Beech leaf disease symptom detection using deep learning and
# computer vision tools", https://doi.org/10.15482/USDA.ADC/30850214.v1. CC0
# (public domain) license. The images are labelled BLD (leaves with beech leaf
# disease) and No_BLD.
#
# The data is one 9.6 GB zip file, so it is not downloaded. The central
# directory of the zip and the 8 chosen files are read with HTTP range
# requests, see `remote_zip_list()` and `remote_zip_get()`.
#
# 4 images of each of the 2 labels, drawn at random with a fixed seed: 2 with a
# file name that starts with `DSC_` and 2 with `IMG_`, since the two groups are
# different cameras and image sizes. The photos are several megabytes each, so
# each one is turned upright with its EXIF orientation, resized to fit in 512 x
# 512 pixels, stripped of all metadata (EXIF, so no location) and written as
# JPEG with quality 80.

build_leaves <- function(per_group = 2, seed = 51, size = 512, quality = 80) {
  url <- "https://ndownloader.figshare.com/files/60816103"
  entries <- remote_zip_list(url)
  entries <- entries[grepl("[.]jpe?g$", entries$name, ignore.case = TRUE), ]
  entries <- entries[order(entries$name, method = "radix"), ]
  entries$label <- basename(dirname(entries$name))
  entries$prefix <- sub("_.*$", "", basename(entries$name))
  stopifnot(setequal(entries$label, c("BLD", "No_BLD")))
  stopifnot(setequal(entries$prefix, c("DSC", "IMG")))

  set.seed(seed)
  dir <- new_set_dir("leaves")
  sources <- NULL
  for (label in c("BLD", "No_BLD")) {
    for (prefix in c("DSC", "IMG")) {
      pool <- which(entries$label == label & entries$prefix == prefix)
      for (i in sort(pool[sample.int(length(pool), per_group)])) {
        entry <- entries[i, ]
        cached <- file.path(cache_dir, "leaves", basename(entry$name))
        if (!file.exists(cached)) {
          dir.create(dirname(cached), showWarnings = FALSE, recursive = TRUE)
          writeBin(remote_zip_get(url, entry), cached)
        }
        img <- magick::image_orient(magick::image_read(cached))
        source_size <- magick::image_info(img)
        img <- magick::image_resize(img, paste0(size, "x", size))
        img <- magick::image_strip(img)
        file <- file.path(label, basename(entry$name))
        dir.create(file.path(dir, label), showWarnings = FALSE)
        magick::image_write(
          img,
          file.path(dir, file),
          format = "jpeg",
          quality = quality
        )
        sources <- rbind(
          sources,
          data.frame(
            file = file,
            original_file = entry$name,
            source_width = source_size$width,
            source_height = source_size$height
          )
        )
      }
    }
  }
  write_sources("leaves", sources)
}

# A minimal reader for a remote zip file (zip64 too), with HTTP range requests.
# `range_get()` reads bytes `from` to `to` (inclusive). Some servers (figshare)
# redirect to a signed link, which the curl package follows on every request.
range_get <- function(url, from, to) {
  handle <- curl::new_handle(range = sprintf("%.0f-%.0f", from, to))
  res <- curl::curl_fetch_memory(url, handle)
  stopifnot(res$status_code %in% c(200L, 206L))
  res$content
}

remote_size <- function(url) {
  res <- curl::curl_fetch_memory(url, curl::new_handle(range = "0-0"))
  headers <- curl::parse_headers_list(res$headers)
  as.numeric(sub("^.*/", "", headers[["content-range"]]))
}

# The `n` bytes of `bytes` from `pos` as a little-endian number.
le <- function(bytes, pos, n) {
  sum(as.numeric(bytes[pos + seq_len(n) - 1L]) * 256^(seq_len(n) - 1L))
}

# One row for each entry: name, compression method, sizes and the offset of its
# local header.
remote_zip_list <- function(url) {
  size <- remote_size(url)
  tail <- range_get(url, max(0, size - 65557), size - 1)
  signature <- as.raw(c(0x50, 0x4b, 0x05, 0x06))
  eocd <- NA
  for (i in seq(length(tail) - 21, 1)) {
    if (identical(tail[i:(i + 3)], signature)) {
      eocd <- i
      break
    }
  }
  stopifnot(!is.na(eocd))
  n_entries <- le(tail, eocd + 10, 2)
  cd_size <- le(tail, eocd + 12, 4)
  cd_offset <- le(tail, eocd + 16, 4)
  if (cd_offset == 4294967295 || n_entries == 65535) {
    # zip64: the sizes are in the zip64 end of central directory record
    locator <- eocd - 20
    stopifnot(le(tail, locator, 4) == 0x07064b50)
    record_at <- le(tail, locator + 8, 8)
    record <- range_get(url, record_at, record_at + 55)
    stopifnot(le(record, 1, 4) == 0x06064b50)
    n_entries <- le(record, 33, 8)
    cd_size <- le(record, 41, 8)
    cd_offset <- le(record, 49, 8)
  }
  cd <- range_get(url, cd_offset, cd_offset + cd_size - 1)
  pos <- 1
  rows <- vector("list", n_entries)
  for (i in seq_len(n_entries)) {
    stopifnot(le(cd, pos, 4) == 0x02014b50)
    method <- le(cd, pos + 10, 2)
    crc <- le(cd, pos + 16, 4)
    csize <- le(cd, pos + 20, 4)
    usize <- le(cd, pos + 24, 4)
    name_length <- le(cd, pos + 28, 2)
    extra_length <- le(cd, pos + 30, 2)
    comment_length <- le(cd, pos + 32, 2)
    offset <- le(cd, pos + 42, 4)
    name <- rawToChar(cd[pos + 46 + seq_len(name_length) - 1L])
    if (any(c(usize, csize, offset) == 4294967295)) {
      extra <- cd[pos + 46 + name_length + seq_len(extra_length) - 1L]
      p <- 1
      while (p < extra_length) {
        id <- le(extra, p, 2)
        field_length <- le(extra, p + 2, 2)
        if (id == 1) {
          # the zip64 field only holds the values that did not fit in 4 bytes
          at <- p + 4
          if (usize == 4294967295) {
            usize <- le(extra, at, 8)
            at <- at + 8
          }
          if (csize == 4294967295) {
            csize <- le(extra, at, 8)
            at <- at + 8
          }
          if (offset == 4294967295) {
            offset <- le(extra, at, 8)
          }
        }
        p <- p + 4 + field_length
      }
    }
    rows[[i]] <- data.frame(
      name = name,
      method = method,
      crc = crc,
      csize = csize,
      usize = usize,
      offset = offset
    )
    pos <- pos + 46 + name_length + extra_length + comment_length
  }
  do.call(rbind, rows)
}

# The bytes of one entry (a row of `remote_zip_list()`).
remote_zip_get <- function(url, entry) {
  header <- range_get(url, entry$offset, entry$offset + 29)
  stopifnot(le(header, 1, 4) == 0x04034b50)
  start <- entry$offset + 30 + le(header, 27, 2) + le(header, 29, 2)
  data <- range_get(url, start, start + entry$csize - 1)
  if (entry$method == 0) {
    return(data)
  }
  stopifnot(entry$method == 8)
  # raw deflate, wrapped as a gzip stream: a header, and a trailer with the
  # CRC-32 and the size, both little-endian, that are in the zip directory
  header <- as.raw(c(0x1f, 0x8b, 8, 0, 0, 0, 0, 0, 0, 3))
  trailer <- as.raw(c(
    (entry$crc %/% 256^(0:3)) %% 256,
    (entry$usize %% 2^32 %/% 256^(0:3)) %% 256
  ))
  memDecompress(c(header, data, trailer), type = "gzip")
}

# Run -------------------------------------------------------------------------

sets_to_build <- c("leaves")

for (set in sets_to_build) {
  get(paste0("build_", set))()
}

# Generates the pre-rendered figures used in the step documentation, the README
# and the articles. Figures are saved to man/figures/ so the package code never
# has to build them. Run from the package root with
# `source("data-raw/figures.R")`. This script is not installed.
#
# The convention
#
# * Every step has a figure at `man/figures/<step>.png`, with the step name in
#   kebab case (`step-image-resize.png`), built by this script in the same PR
#   that adds the step. Steps whose effect can't be seen get an entry in
#   `no_figure` below, with the reason. `tests/testthat/test-figures.R` fails
#   for a step with neither, so it is noticed.
# * The style is a strip: one row of cells, the original photo first and then
#   the same photo after the step, one cell for each variant worth comparing.
#   Cells are labeled with the original and with the argument that changes.
# * The photo is always `figure_photo()`, so figures are comparable across
#   steps. It comes from the "nature" example set (see ?image_example_data),
#   picked by file name, so changing the set can't silently change the figure.
# * Figures are drawn with `image_plot()` onto a `png()` device and nothing
#   else, so what the figure shows is what the package draws.
# * The step documentation includes the figure with
#   `\if{html}{\figure{<step>.png}{options: alt='<describe the strip>'}}`.
#
# To add a step, add a function to `figures` that returns
# `list(images, labels)`, then run `build_figures("step-image-name")`. Each
# figure can be built on its own.

devtools::load_all()

figure_dir <- "man/figures"
cell_px <- 220

# The photo every figure starts from.
figure_photo <- function() {
  dat <- image_example_data("nature")
  path <- dat$path[basename(dat$path) == "birds_733830674.jpg"]
  stopifnot(length(path) == 1L)
  path
}

# Applies a recipe with a single step to the photo and returns the image.
figure_apply <- function(step) {
  dat <- tibble::tibble(photo = figure_photo())
  rec <- recipes::recipe(~photo, data = dat) |>
    step_image_read(photo) |>
    step()
  recipes::bake(recipes::prep(rec), new_data = NULL)$photo
}

# The HOG of an image drawn as one glyph per cell over the dimmed image: a line
# for each orientation bin along the edge direction (perpendicular to the
# gradient), as long as the bin is strong. Lengths are relative to the strongest
# bin of the image, so cells can be compared.
figure_hog_glyphs <- function(img, cell_size, orientations = 9) {
  px <- pixels_as_double(image_decode_one(vctrs::vec_data(img)[[1]]))
  gray <- matrix(convert_channels(px, 1L, "white"), nrow(px), ncol(px))
  cells <- hog_cells(gray, cell_size, orientations, signed = FALSE)
  cells <- cells / max(cells)
  out <- px * 0.4
  half <- cell_size / 2
  for (cy in seq_len(dim(cells)[3])) {
    for (cx in seq_len(dim(cells)[2])) {
      for (o in seq_len(orientations)) {
        theta <- (o - 0.5) * pi / orientations + pi / 2
        reach <- cells[o, cx, cy] * half
        t <- seq(-reach, reach, by = 0.5)
        rows <- round((cy - 0.5) * cell_size + t * sin(theta))
        cols <- round((cx - 0.5) * cell_size + t * cos(theta))
        keep <- rows >= 1 & rows <= nrow(px) & cols >= 1 & cols <= ncol(px)
        for (ch in seq_len(dim(out)[3])) {
          out[cbind(rows[keep], cols[keep], ch)] <- 1
        }
      }
    }
  }
  as_image(list(array(as.raw(round(out * 255)), dim = dim(out))))
}

# The rotation invariant uniform LBP bin of every pixel drawn as a gray level,
# from the bin of all 0s (black) to the bin of the non-uniform patterns (white).
# The rim without a full set of neighbors is black.
figure_lbp_image <- function(img, points, radius) {
  px <- pixels_as_double(image_decode_one(vctrs::vec_data(img)[[1]]))
  gray <- matrix(convert_channels(px, 1L, "white"), nrow(px), ncol(px))
  bins <- lbp_bin_image(gray, points, radius, "riu2")
  scaled <- (bins - 1) / (lbp_nbins(points, "riu2") - 1)
  margin <- lbp_margin(radius)
  out <- matrix(0, nrow(gray), ncol(gray))
  out[
    (margin + 1):(nrow(gray) - margin),
    (margin + 1):(ncol(gray) - margin)
  ] <- scaled
  as_image(list(array(as.raw(round(out * 255)), dim = c(dim(out), 1L))))
}

# The magnitude of the response of one scale of the Gabor bank to an image, one
# gray image for each orientation. They share one brightness scale, from 0 to
# the 99th percentile of all of them, so they can be compared.
figure_gabor_responses <- function(img, scales, orientations, scale) {
  px <- pixels_as_double(image_decode_one(vctrs::vec_data(img)[[1]]))
  gray <- matrix(convert_channels(px, 1L, "white"), nrow(px), ncol(px))
  design <- gabor_filter_params(scales, orientations, 0.05, 0.4)
  responses <- gabor_responses(gray, design)
  responses <- responses[(scale - 1) * orientations + seq_len(orientations)]
  top <- stats::quantile(unlist(responses), 0.99)
  lapply(responses, \(m) {
    m <- pmin(m / top, 1)
    as_image(list(array(as.raw(round(m * 255)), dim = c(dim(m), 1L))))
  })
}

figure_fft_spectrum <- function(img) {
  px <- pixels_as_double(image_decode_one(vctrs::vec_data(img)[[1]]))
  gray <- matrix(convert_channels(px, 1L, "white"), nrow(px), ncol(px)) * 255
  power <- Mod(stats::fft(gray - mean(gray)))^2 / length(gray)^2
  h <- nrow(power)
  w <- ncol(power)
  power <- power[
    c((h %/% 2 + 1):h, 1:(h %/% 2)),
    c((w %/% 2 + 1):w, 1:(w %/% 2))
  ]
  m <- log1p(power)
  m <- pmin(m / stats::quantile(m, 0.995), 1)
  as_image(list(array(as.raw(round(m * 255)), dim = c(dim(m), 1L))))
}

figure_fft_band_images <- function(img, bins) {
  px <- pixels_as_double(image_decode_one(vctrs::vec_data(img)[[1]]))
  gray <- matrix(convert_channels(px, 1L, "white"), nrow(px), ncol(px)) * 255
  spectrum <- stats::fft(gray - mean(gray))
  fy <- fft_frequencies(nrow(gray))
  fx <- fft_frequencies(ncol(gray))
  radius <- sqrt(outer(fy^2, fx^2, "+")) / 0.5
  band <- pmin(floor(radius * bins + 1e-9) + 1L, bins)
  lapply(seq_len(bins), \(b) {
    x <- Re(stats::fft(spectrum * (band == b), inverse = TRUE)) / length(gray)
    m <- pmin(pmax(0.5 + 0.5 * x / stats::quantile(abs(x), 0.99), 0), 1)
    as_image(list(array(as.raw(round(m * 255)), dim = c(dim(m), 1L))))
  })
}

# The bits of a hash drawn as a black and white grid, 1 as white, scaled up
# without smoothing.
figure_hash_bits <- function(bits, size, scale = 16) {
  m <- matrix(bits, nrow = size, byrow = TRUE)
  m <- kronecker(m, matrix(1, scale, scale))
  as_image(list(array(as.raw(m * 255L), dim = c(dim(m), 3L))))
}

# One entry for each step that has a figure. Each returns the images in the
# strip, original first, and their labels.
figures <- list(
  "step-image-edge-map" = function() {
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    edge_map <- \(method, threshold) {
      dat <- tibble::tibble(photo = photo)
      rec <- recipes::recipe(~photo, data = dat) |>
        step_image_edge_map(photo, method = method, threshold = threshold)
      recipes::bake(recipes::prep(rec), new_data = NULL)$photo
    }
    thresholds <- c(0.05, 0.15)
    list(
      images = vctrs::vec_c(
        photo,
        edge_map("sobel", 0.1),
        !!!lapply(thresholds, \(t) edge_map("canny", t))
      ),
      labels = c(
        "original",
        "method = \"sobel\"",
        paste0("canny, threshold = ", thresholds)
      )
    )
  },
  "step-image-fft" = function() {
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    bins <- 4
    after <- figure_fft_band_images(photo, bins)
    list(
      images = vctrs::vec_c(photo, figure_fft_spectrum(photo), !!!after),
      labels = c(
        "original",
        "log power spectrum",
        paste0("band ", seq_len(bins), " of ", bins)
      )
    )
  },
  "step-image-gabor" = function() {
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    after <- figure_gabor_responses(photo, 4, 4, 3)
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", paste0("orientation = ", c(0, 45, 90, 135)))
    )
  },
  "step-image-hash" = function() {
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    px <- pixels_as_double(image_decode_one(vctrs::vec_data(photo)[[1]]))
    gray <- matrix(convert_channels(px, 1L, "white"), nrow(px), ncol(px))
    methods <- c("difference", "average", "perceptual", "wavelet")
    after <- lapply(methods, \(method) {
      figure_hash_bits(hash_gray(gray, method, 8), 8)
    })
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", paste0("method = \"", methods, "\""))
    )
  },
  "step-image-hog" = function() {
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    sizes <- c(32, 16, 8)
    after <- lapply(sizes, \(size) figure_hog_glyphs(photo, size))
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", paste0("cell_size = ", sizes))
    )
  },
  "step-image-lbp" = function() {
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    radii <- c(1, 2, 4)
    after <- lapply(radii, \(radius) figure_lbp_image(photo, 8, radius))
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", paste0("radius = ", radii))
    )
  },
  "step-image-contrast" = function() {
    variants <- list(
      list(method = "equalize", label = "method = \"equalize\""),
      list(method = "clahe", label = "method = \"clahe\""),
      list(method = "gamma", gamma = 0.5, label = "gamma = 0.5")
    )
    after <- lapply(variants, \(v) {
      figure_apply(\(rec) {
        rec <- step_image_resize(
          rec,
          photo,
          width = 128,
          height = 128,
          fit = "crop"
        )
        step_image_contrast(
          rec,
          photo,
          method = v$method,
          gamma = if (is.null(v$gamma)) 1 else v$gamma
        )
      })
    })
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", vapply(variants, \(v) v$label, character(1)))
    )
  },
  "step-image-denoise" = function() {
    variants <- c("gaussian", "median", "bilateral")
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    px <- pixels_as_double(image_decode_one(vctrs::vec_data(photo)[[1]]))
    noise <- withr::with_seed(1, rnorm(length(px), 0, 0.08))
    px <- array(pmin(pmax(px + noise, 0), 1), dim = dim(px))
    noisy <- as_image(list(array(as.raw(round(px * 255)), dim = dim(px))))
    dat <- tibble::tibble(photo = noisy)
    after <- lapply(variants, \(method) {
      rec <- recipes::recipe(~photo, data = dat) |>
        step_image_denoise(
          photo,
          method = method,
          radius = 2,
          sigma_color = 0.3
        )
      recipes::bake(recipes::prep(rec), new_data = NULL)$photo
    })
    list(
      images = vctrs::vec_c(noisy, !!!after),
      labels = c("noisy", paste0("method = \"", variants, "\""))
    )
  },
  "step-image-sharpen" = function() {
    amounts <- c(1, 2, 4)
    after <- lapply(amounts, \(amount) {
      figure_apply(\(rec) {
        rec |>
          step_image_resize(photo, width = 128, height = 128, fit = "crop") |>
          step_image_sharpen(photo, amount = amount, radius = 1.5)
      })
    })
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", paste0("amount = ", amounts))
    )
  },
  "step-image-grayscale" = function() {
    variants <- c("rec709", "rec601", "mean")
    after <- lapply(variants, \(weights) {
      figure_apply(\(rec) {
        rec |>
          step_image_resize(photo, width = 128, height = 128, fit = "crop") |>
          step_image_grayscale(photo, weights = weights)
      })
    })
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", paste0("weights = \"", variants, "\""))
    )
  },
  "step-image-resize" = function() {
    variants <- c("distort", "crop", "pad")
    after <- lapply(variants, \(fit) {
      figure_apply(\(rec) {
        step_image_resize(
          rec,
          photo,
          width = 64,
          height = 64,
          fit = fit,
          background = "grey70"
        )
      })
    })
    list(
      images = vctrs::vec_c(image_ref(figure_photo()), !!!after),
      labels = c("original", paste0("fit = \"", variants, "\""))
    )
  },
  "step-image-threshold" = function() {
    variants <- list(
      list(method = "fixed", label = "method = \"fixed\""),
      list(method = "otsu", label = "method = \"otsu\""),
      list(
        method = "adaptive_gaussian",
        label = "method = \"adaptive_gaussian\""
      )
    )
    after <- lapply(variants, \(v) {
      figure_apply(\(rec) {
        rec |>
          step_image_resize(photo, width = 128, height = 128, fit = "crop") |>
          step_image_threshold(photo, method = v$method, block_size = 21)
      })
    })
    photo <- figure_apply(\(rec) {
      step_image_resize(rec, photo, width = 128, height = 128, fit = "crop")
    })
    list(
      images = vctrs::vec_c(photo, !!!after),
      labels = c("original", vapply(variants, \(v) v$label, character(1)))
    )
  },
  "step-image-morphology" = function() {
    operations <- c("erode", "dilate", "open", "close")
    binary <- function(rec) {
      rec |>
        step_image_resize(photo, width = 128, height = 128, fit = "crop") |>
        step_image_threshold(photo, method = "otsu")
    }
    after <- lapply(operations, \(operation) {
      figure_apply(\(rec) {
        binary(rec) |>
          step_image_morphology(
            photo,
            operation = operation,
            shape = "disk",
            radius = 2
          )
      })
    })
    list(
      images = vctrs::vec_c(figure_apply(binary), !!!after),
      labels = c("thresholded", paste0("operation = \"", operations, "\""))
    )
  }
)

# Steps without a figure, and why. Anything here is reviewed by a person, not
# skipped silently.
no_figure <- c(
  "step-image-read" = "Makes references to files, there are no pixels to show.",
  "step-image-normalize" = "Records the constants and applies them when a step uses the pixels, so the image is drawn as it was.",
  "step-image-edges" = "Extraction step, the result is numeric columns. See step-image-edge-map for the edges drawn.",
  "step-image-glcm" = "Extraction step, the result is numeric columns.",
  "step-image-histogram" = "Extraction step, the result is numeric columns.",
  "step-image-metadata" = "Extraction step, the result is columns of file and EXIF values.",
  "step-image-quality" = "Extraction step, the result is numeric columns.",
  "step-image-summary" = "Extraction step, the result is numeric columns."
)

# The names of the steps in the package, in kebab case.
step_names <- function() {
  fns <- getNamespaceExports("imagerecipes")
  fns <- sort(fns[grepl("^step_image_", fns)])
  gsub("_", "-", fns)
}

# Returns the steps that have neither a figure on disk nor an entry in
# `no_figure`.
check_figures <- function(dir = figure_dir) {
  steps <- step_names()
  have <- file.exists(file.path(dir, paste0(steps, ".png")))
  setdiff(steps[!have], names(no_figure))
}

render_figure <- function(name) {
  fig <- figures[[name]]()
  n <- length(fig$images)
  file <- file.path(figure_dir, paste0(name, ".png"))
  grDevices::png(
    file,
    width = n * cell_px,
    height = cell_px,
    res = 100,
    bg = "white"
  )
  on.exit(grDevices::dev.off())
  image_plot(fig$images, labels = fig$labels, ncol = n, max = n)
  file
}

build_figures <- function(names = base::names(figures)) {
  dir.create(figure_dir, showWarnings = FALSE, recursive = TRUE)
  files <- vapply(names, render_figure, character(1))
  message("Wrote ", length(files), " figure(s) to ", figure_dir)
  missing <- check_figures()
  if (length(missing) > 0) {
    warning(
      "Steps without a figure or a `no_figure` entry: ",
      paste(missing, collapse = ", "),
      call. = FALSE
    )
  }
  invisible(files)
}

build_figures()

#' Example image data
#'
#' The package ships small sets of example images, stored as files so they work
#' with [step_image_read()] the way your own images do. Each set is a small
#' subset of a permissively licensed (MIT, CC0 or public domain) data set. Each
#' set has its own help topic with its source, license and how the images were
#' chosen, see the table below.
#'
#' * `image_example_data()` returns a tibble with one row for each image in a
#'   set: the file `path` and its `label`.
#' * `image_example_path()` returns the path of one image in a set, for
#'   examples that only need a single file.
#'
#' Rows are sorted by path, so the order is the same on every platform. The
#' `label` is a factor whose levels are the label names in alphabetical order.
#' Use [image_plot()] to look at the images.
#'
#' @section The sets:
#' Each set is a few images per label, so the package stays small.
#'
#' | Set | Images | Size | Channels | Labels |
#' | --- | --- | --- | --- | --- |
#' | `"fashion"` ([details][image_example_fashion]) | 50 | 26 KB | 1 (gray) | 10 |
#' | `"leaves"` ([details][image_example_leaves]) | 8 | 230 KB | 3 (color) | 2 |
#' | `"nature"` ([details][image_example_nature]) | 24 | 270 KB | 3 (color) | 4 |
#' | `"sprites"` ([details][image_example_sprites]) | 20 | 32 KB | 4 (color with alpha) | 5 |
#' | `"tiles"` ([details][image_example_tiles]) | 50 | 170 KB | 3 (color) | 10 |
#'
#' @param name The name of a set, one of the names in the table above.
#' @param index The position of the image in the set, as in the rows of
#'   `image_example_data()`.
#'
#' @return `image_example_data()` returns a tibble with columns `path` (a
#'   character vector of file paths) and `label` (a factor).
#'   `image_example_path()` returns a single file path.
#'
#' @family example data
#' @examples
#' dat <- image_example_data("fashion")
#' names(dat)
#' table(dat$label)
#' image_plot(dat$path[1:10], labels = dat$label[1:10])
#'
#' basename(image_example_path("fashion"))
#' @name image_example_data
NULL

#' @rdname image_example_data
#' @export
image_example_data <- function(name) {
  example_data(name)
}

#' @rdname image_example_data
#' @export
image_example_path <- function(name, index = 1) {
  data <- example_data(name)
  check_number_whole(index, min = 1, max = as.double(nrow(data)))
  data$path[[index]]
}

image_extensions <- c("png", "jpg", "jpeg")

example_data <- function(name, call = rlang::caller_env()) {
  rlang::check_required(name, call = call)
  name <- rlang::arg_match(name, values = example_sets(), error_call = call)
  dir <- fs::path(example_root(), name)
  files <- fs::dir_ls(dir, recurse = TRUE, type = "file")
  files <- files[tolower(fs::path_ext(files)) %in% image_extensions]
  files <- as.character(files)
  files <- files[order(files, method = "radix")]
  labels <- basename(dirname(files))
  tibble::tibble(
    path = files,
    label = factor(labels, levels = sort(unique(labels), method = "radix"))
  )
}

# Where the example files live. A function, so tests can point it at fixtures.
example_root <- function() {
  system.file("extdata", package = "imagerecipes")
}

# The names of the sets: one directory for each set.
example_sets <- function() {
  root <- example_root()
  if (!nzchar(root)) {
    return(character())
  }
  dirs <- as.character(fs::path_file(fs::dir_ls(root, type = "directory")))
  sort(dirs, method = "radix")
}

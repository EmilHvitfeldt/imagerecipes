# One help topic for each example set, in the style of a data set topic. The
# files are built by `data-raw/example-data.R`.

#' Example set: fashion
#'
#' Small grayscale images of clothes and shoes, all the same size. Use it to
#' try steps on one channel, for example [step_image_summary()], or to model
#' with many labels.
#'
#' @format A set of 50 PNG files, 5 for each of 10 labels (`ankle_boot`, `bag`,
#'   `coat`, `dress`, `pullover`, `sandal`, `shirt`, `sneaker`, `t_shirt_top`
#'   and `trouser`). Every image is 28 x 28 pixels with one gray channel at 8
#'   bits. The files take about 26 KB. Get them with
#'   `image_example_data("fashion")`.
#'
#' @source The test set of Fashion-MNIST, Xiao, Rasul and Vollgraf (2017),
#'   <https://arxiv.org/abs/1708.07747>, from
#'   <https://github.com/zalandoresearch/fashion-mnist>.
#'
#' @section License:
#' Fashion-MNIST is copyright Zalando SE and released under the MIT license.
#'
#' @section Selection:
#' 5 images were drawn at random from each class of the 10,000 test images with
#' `set.seed(51)`. The images are written as they are, with no resizing or
#' other change. The index of each image in the test set is in `sources.csv`
#' next to the files. The set was built by `data-raw/example-data.R` in the
#' source of the package.
#'
#' @family example data
#' @examples
#' fashion <- image_example_data("fashion")
#' fashion
#' image_plot(fashion$path, labels = fashion$label, ncol = 10, max = 50)
#'
#' rec <- recipe(~path, data = fashion) |>
#'   step_image_read(path) |>
#'   step_image_summary(path, stats = c("mean", "sd"))
#' bake(prep(rec), new_data = NULL)
#' @name image_example_fashion
#' @docType data
#' @keywords datasets
NULL

#' Example set: nature
#'
#' Color photos of birds, plants, insects and fungi, in different sizes and
#' shapes. Use it to try steps that have to deal with images that are not the
#' same size, for example [step_image_resize()] with its `fit` argument.
#'
#' @format A set of 24 JPEG files, 6 for each of 4 labels (`birds`, `fungi`,
#'   `insects` and `plants`). Every image has 3 color channels at 8 bits. The
#'   images are not the same size: the longer side is 200 pixels, and the
#'   shorter side is 113 to 200 pixels, with both landscape and portrait
#'   photos. The files take about 270 KB. Get them with
#'   `image_example_data("nature")`.
#'
#' @source Observations from iNaturalist, <https://www.inaturalist.org>, read
#'   through its API, <https://api.inaturalist.org/v1/docs/>. The photos were
#'   taken by iNaturalist observers who put them in the public domain.
#'
#' @section License:
#' Every photo and its observation has the license CC0 (no rights reserved) on
#' iNaturalist. This was checked again for each photo when the set was built.
#' No credit is required, but the photos are by iNaturalist observers, and the
#' ids in `sources.csv` link each photo to its observation.
#'
#' @section Selection:
#' The candidates are research grade observations with the CC0 license for both
#' the observation and the photo, of birds (taxon 3), plants (47126), insects
#' (47158) and fungi (47170): the 50 newest below each of the observation ids
#' 100, 200, 300 and 400 million, with one observation for each observer. 6
#' were drawn for each label with `set.seed(51)`, 3 landscape and 3 others,
#' since most photos are portrait. Photos were downloaded in the `large` size
#' and resized to fit in 200 x 200 pixels. All metadata was removed, so there is
#' no location in the files, and they were written as JPEG with quality 85.
#' `sources.csv` has the photo and observation ids and the species, and no user
#' names or coordinates. The set was built by `data-raw/example-data.R` in the
#' source of the package.
#'
#' @family example data
#' @examples
#' nature <- image_example_data("nature")
#' nature
#' image_plot(nature$path, labels = nature$label, ncol = 6, max = 24)
#'
#' # Resize to the same size, padding instead of stretching
#' rec <- recipe(~path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 64, height = 64, fit = "pad")
#' resized <- bake(prep(rec), new_data = NULL)
#' image_plot(resized$path, labels = nature$label, ncol = 6, max = 24)
#' @name image_example_nature
#' @docType data
#' @keywords datasets
NULL

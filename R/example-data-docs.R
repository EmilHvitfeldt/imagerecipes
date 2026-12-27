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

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
#' table(fashion$label)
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
#' table(nature$label)
#' image_plot(nature$path, labels = nature$label, ncol = 6, max = 24)
#'
#' # Resize to the same size, padding instead of stretching
#' rec <- recipe(~path, data = nature) |>
#'   step_image_read(path) |>
#'   step_image_resize(
#'     path,
#'     width = 64,
#'     height = 64,
#'     fit = "pad",
#'     background = "grey70"
#'   )
#' resized <- bake(prep(rec), new_data = NULL)
#' image_plot(resized$path, labels = nature$label, ncol = 6, max = 24)
#' @name image_example_nature
#' @docType data
#' @keywords datasets
NULL

#' Example set: tiles
#'
#' Small color satellite images of land use, all the same size. Use it to try
#' steps that extract features from color images, for example
#' [step_image_summary()], or to model with many labels.
#'
#' @format A set of 50 JPEG files, 5 for each of 10 labels (`annual_crop`,
#'   `forest`, `herbaceous_vegetation`, `highway`, `industrial`, `pasture`,
#'   `permanent_crop`, `residential`, `river` and `sea_lake`). Every image is
#'   64 x 64 pixels with 3 color channels at 8 bits. The files take about
#'   170 KB. Get them with `image_example_data("tiles")`.
#'
#' @source The RGB version of EuroSAT, Helber, Bischke, Dengel and Borth (2019),
#'   "EuroSAT: A Novel Dataset and Deep Learning Benchmark for Land Use and Land
#'   Cover Classification", <https://doi.org/10.1109/JSTARS.2019.2918242>, made
#'   from Sentinel-2 satellite images. The data is from
#'   <https://zenodo.org/records/7711810>.
#'
#' @section License:
#' EuroSAT is released under the MIT license. It is made from Copernicus
#' Sentinel data, which has its own terms of use, see
#' <https://sentinels.copernicus.eu/web/sentinel/terms-conditions>. Please
#' credit EuroSAT and the Copernicus Sentinel data when you use the images.
#'
#' @section Selection:
#' 5 images were drawn at random from each class of the 27,000 images with
#' `set.seed(51)`. The files are copied as they are, with no resizing or
#' re-encoding, so they are the original JPEG files. The name of each file in
#' EuroSAT is in `sources.csv` next to the files. The set was built by
#' `data-raw/example-data.R` in the source of the package.
#'
#' @family example data
#' @examples
#' tiles <- image_example_data("tiles")
#' table(tiles$label)
#' image_plot(tiles$path, labels = tiles$label, ncol = 10, max = 50)
#'
#' rec <- recipe(~path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_summary(path, stats = "mean")
#' bake(prep(rec), new_data = NULL)
#' @name image_example_tiles
#' @docType data
#' @keywords datasets
NULL

#' Example set: sprites
#'
#' Small game graphics of ships, meteors and other objects, with transparent
#' backgrounds and different sizes. Use it to try how steps handle an alpha
#' channel, for example the `background` argument that picks the color
#' transparent pixels are composited onto.
#'
#' @format A set of 20 PNG files, 4 for each of 5 labels (`enemies`, `lasers`,
#'   `meteors`, `power_ups` and `ships`). Every file has an alpha channel, and
#'   the images are 9 x 37 to 120 x 98 pixels. Most are palette PNG files, some
#'   are grayscale with alpha, and one is true color with alpha. The files take
#'   about 32 KB. Get them with `image_example_data("sprites")`.
#'
#' @source "Space Shooter (Redux, plus fonts and sounds)" by Kenney Vleugels,
#'   <https://www.kenney.nl>, from
#'   <https://opengameart.org/content/space-shooter-redux>.
#'
#' @section License:
#' The pack is released under CC0 (no rights reserved), see the `license.txt`
#' in the pack. Credit to Kenney or <https://www.kenney.nl> is not required, but
#' it is appreciated.
#'
#' @section Selection:
#' 4 images were drawn at random for each label with `set.seed(51)`. The labels
#' are the folders of the pack (enemies, lasers, meteors and power-ups), and the
#' ships that are in its top folder. The files are copied as they are, with no
#' resizing or re-encoding. The name of each file in the pack is in
#' `sources.csv` next to the files. The set was built by
#' `data-raw/example-data.R` in the source of the package.
#'
#' @family example data
#' @examples
#' sprites <- image_example_data("sprites")
#' table(sprites$label)
#' image_plot(sprites$path, labels = sprites$label, ncol = 5, max = 20)
#'
#' # Transparent pixels are drawn on the background
#' image_plot(sprites$path, ncol = 5, max = 20, background = "black")
#'
#' # and steps composite them onto their `background`
#' rec <- recipe(~path, data = sprites) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, fit = "pad", background = "black")
#' resized <- bake(prep(rec), new_data = NULL)
#' image_plot(resized$path, ncol = 5, max = 20)
#' @name image_example_sprites
#' @docType data
#' @keywords datasets
NULL

#' Example set: leaves
#'
#' Color photos of beech leaves with and without beech leaf disease, larger
#' than the images in the other sets. Use it to try steps that need detail, for
#' example edges and texture, on photos of different shapes, or to model with
#' two labels.
#'
#' @format A set of 8 JPEG files, 4 for each of 2 labels (`BLD`, leaves with
#'   beech leaf disease, and `No_BLD`, leaves without it). Every image has 3
#'   color channels at 8 bits. Half of the images are landscape (512 x 342
#'   pixels) and half are portrait (384 x 512 pixels), because the photos are
#'   from two cameras. The files take about 230 KB. Get them with
#'   `image_example_data("leaves")`.
#'
#' @source "Data from: Beech leaf disease symptom detection using deep learning
#'   and computer vision tools", USDA National Agricultural Library, Ag Data
#'   Commons, <https://doi.org/10.15482/USDA.ADC/30850214.v1>.
#'
#' @section License:
#' The data is released under CC0 (public domain). Please cite the data set when
#' you use the images.
#'
#' @section Selection:
#' The original photos are 6016 x 4016 (landscape) and 3024 x 4032 (portrait)
#' pixels, and several megabytes each, so the images here are small versions of
#' them. 2 photos with a file name that starts with `DSC_` and 2 that start with
#' `IMG_` were drawn at random for each label with `set.seed(51)`, from the 1,934
#' photos of the data set. Each one was turned upright with its EXIF
#' orientation, resized to fit in 512 x 512 pixels, stripped of all metadata, so
#' there is no location in the files, and written as JPEG with quality 80. The
#' name of each photo in the data set and its original size are in
#' `sources.csv` next to the files. The set was built by
#' `data-raw/example-data.R` in the source of the package, which reads only the
#' chosen photos from the 9.6 GB download.
#'
#' @family example data
#' @examples
#' leaves <- image_example_data("leaves")
#' table(leaves$label)
#' image_plot(leaves$path, labels = leaves$label, ncol = 4, max = 8)
#'
#' rec <- recipe(label ~ path, data = leaves) |>
#'   step_image_read(path) |>
#'   step_image_resize(path, width = 64, height = 64, fit = "crop")
#' resized <- bake(prep(rec), new_data = NULL)
#' image_plot(resized$path, labels = resized$label, ncol = 4, max = 8)
#' @name image_example_leaves
#' @docType data
#' @keywords datasets
NULL

# imagerecipes (development version)

* Added `step_image_hash()`, an extraction step that computes the perceptual hash of images, the `"difference"`, `"average"`, `"perceptual"` (DCT) or `"wavelet"` (Haar) hash chosen with `method`. A hash has `size^2` bits, returned as integer 0/1 columns named `<column>_<hash>_<NN>` or, with `output = "string"`, as one string of 0s and 1s. The images are scaled with magick, so the images in a column can have different sizes. Added `image_hash_size()`, a `dials` parameter, and a `tunable()` method so `size` can be tuned with `tune::tune()` (#14).

* Added `step_image_histogram()`, an extraction step that computes a binned histogram of each color channel, as the proportion of pixels in each of `bins` equal-width bins over the range 0 to 1. The columns are named `<column>_<channel>_bin<NN>`. Added `image_bins()`, a `dials` parameter, and a `tunable()` method so `bins` can be tuned with `tune::tune()` (#15).

* Added `step_image_hog()`, an extraction step that computes the histogram of oriented gradients of images, with `cell_size`, `block_size`, `orientations`, a block normalization `norm` and `signed` gradients. It is written in base R and needs no extra package. The images in a column must have one size divisible by `cell_size`, so use `step_image_resize()` first. A 64 by 128 image with the defaults gives 3780 columns, named `<column>_hog_<NNN>`. Added `image_cell_size()`, `image_block_size()` and `image_orientations()`, `dials` parameters, and a `tunable()` method so the three can be tuned with `tune::tune()` (#16).

* Added `step_image_lbp()`, an extraction step that computes the histogram of the local binary patterns of images, a texture descriptor, with `points` neighbors on a circle of `radius` pixels and the bins chosen with `method` (`"uniform"`, `"riu2"` or `"default"`). It is written in base R and needs no extra package. The number of columns, named `<column>_lbp_<NN>`, depends on `points` and `method` and not on the size of the images. Added `image_lbp_points()` and `image_lbp_radius()`, `dials` parameters, and a `tunable()` method so both can be tuned with `tune::tune()` (#17).

* Added `step_image_quality()`, an extraction step that measures the blur (variance of the Laplacian), brightness, contrast, estimated noise, colorfulness, entropy and saturation of images, chosen with `measures`. The columns work as features, or as the input to `recipes::step_filter()` to find unusable images (#13).

* Added `step_image_metadata()`, an extraction step for file and EXIF metadata: the width, height, aspect ratio, file size, format, bit depth, camera, ISO, exposure, aperture, focal length and timestamp, chosen with `fields`. It reads the original file through the path of the image, so it works after any other step. The latitude and longitude are only extracted with `gps = TRUE`. The EXIF fields are read with magick (#12).

* Added `image_size()`, a `dials` parameter for the target size of `step_image_resize()`, and a `tunable()` method so `width` and `height` can be tuned with `tune::tune()` (#11).

* Added `image_contract()` and `check_image_contract()`. A step now records the contract of each image column when it is prepped (channels, bit depth and optionally size), and baking coerces new images to it instead of erroring: grayscale is replicated to color, color is converted to grayscale, alpha is composited onto a background, and depth is rescaled. Steps have a `background` argument for the color alpha is composited onto (white by default), and `coercion = "warn"` gives a warning when images are coerced. Images that can't be coerced error with class `imagerecipes_contract_mismatch` (#5).

* Added `image_example_data()` and `image_example_path()`, and small example image sets to use in examples and tests: `"fashion"` (grayscale), `"leaves"`, `"nature"` (photos of different sizes), `"sprites"` (with an alpha channel) and `"tiles"`. Each set is a few images of a permissively licensed (MIT or CC0) data set, and has a help topic with its source, license and selection (#51).

* Added `image_plot()` to draw images in a grid with base graphics, from file paths, an image column or pixel arrays (#51).

* Files are now decoded with their EXIF orientation applied by default, so references from `image_ref()` and `as_image()` give the rotated pixels and swapped height and width for rotated files (#7).

* Grayscale files are now decoded to one channel instead of three, and an alpha channel is composited onto the background instead of dropped (#5).

* `step_image_read()` is now the real step, replacing the spike. It has the arguments `mode` (`"asis"`, `"rgb"` or `"gray"`), `orient` to apply the EXIF orientation flag when a file is decoded, `size` to resize at decode, and `on_error` (`"na"` or `"error"`). A path that is `NA`, missing or can't be read gives a missing image. It also gained `print()` and `tidy()` methods (#7).

* `step_image_summary()` is now the real step, replacing the spike. It computes the mean, standard deviation, percentiles and entropy of each color channel, chosen with `stats` and `probs`, and names the new columns `<column>_<channel>_<feature>`, for example `path_r_mean`. A missing image gives `NA` in every new column. `keep_original_cols` now defaults to `FALSE`, and the step gained `print()` and `tidy()` methods (#8).

* `step_image_resize()` is now the real step, replacing the spike. It has the arguments `width` and `height`, `fit` (`"distort"`, `"crop"` or `"pad"`), `interpolation` (`"bilinear"`, `"nearest"`, `"bicubic"`, `"lanczos"` or `"area"`) and `antialias`. It fixes one implementation of each filter, keeps the depth of the input, and gives a missing image for a missing or unreadable one. The step gained `print()` and `tidy()` methods (#9).

* `step_image_normalize()` is now the real step, replacing the spike. It records per-channel constants on the column without rewriting pixels, chosen with `method`: `"channel"` (learned from the training images with a numerically stable variance), `"image"` (per-image standardization), `"scale"`, or the constants of an encoder (`"imagenet"` or `"clip"`). A constant channel is centered but not scaled, a preset errors for grayscale images, and normalizing an already normalized column is an error. The step gained `print()` and `tidy()` methods (#10).

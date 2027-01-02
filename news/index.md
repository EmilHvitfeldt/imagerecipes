# Changelog

## imagerecipes (development version)

- Added
  [`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md),
  a transform step that changes the contrast of images with
  `method = "equalize"` (histogram equalization, the default), `"clahe"`
  (contrast limited adaptive histogram equalization, with `clip_limit`
  and `tiles`) or `"gamma"` (a power law with `gamma`). Color images are
  adjusted on their CIE Lab lightness so the hues do not shift, the
  depth is kept, and alpha is composited onto `background`. It is
  written in base R. Added
  [`image_contrast_method()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contrast_method.md),
  a `dials` parameter, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `method` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#22](https://github.com/EmilHvitfeldt/imagerecipes/issues/22)).

- Added
  [`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md),
  a transform step that smooths images with `method = "gaussian"` (the
  default), `"median"` or `"bilateral"` over a window of `radius` pixels
  on each side, with `sigma` for the distance weights and `sigma_color`
  for the color weights of the bilateral filter. The filters are written
  in base R, borders take the value of the nearest pixel, the depth is
  kept, and alpha is composited onto `background`. Added
  [`image_denoise_method()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_denoise_method.md)
  and
  [`image_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_radius.md),
  `dials` parameters, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `method` and `radius` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#22](https://github.com/EmilHvitfeldt/imagerecipes/issues/22)).

- Added
  [`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md),
  a transform step that sharpens images with an unsharp mask: the
  difference between an image and a Gaussian blur of it (standard
  deviation `radius`) is scaled by `amount` and added back, for detail
  of at least `threshold`. Color images are sharpened on their CIE Lab
  lightness so there are no color fringes, the depth is kept, and alpha
  is composited onto `background`. It uses the
  [`image_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_radius.md)
  parameter and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `radius` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#22](https://github.com/EmilHvitfeldt/imagerecipes/issues/22)).

- Added
  [`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md),
  a transform step that replaces images with their edge map, one 8-bit
  gray channel of the same size. With `method = "sobel"` the map is the
  gradient magnitude of the Sobel operator, and with `method = "canny"`
  it is the thin white lines of the Canny detector (ImageMagick) for the
  high `threshold`, with a low threshold of 0.4 times it. Added
  [`image_edge_threshold()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_edge_threshold.md),
  a `dials` parameter, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `threshold` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#19](https://github.com/EmilHvitfeldt/imagerecipes/issues/19)).

- Added
  [`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md),
  an extraction step that summarizes the Sobel gradient magnitude of
  images, scaled to the range 0 to 1, with the `mean`, `sd`, `max`,
  `median` and 90th percentile `q90`, and the `density` of edges, the
  proportion of pixels from `threshold` with `method = "sobel"` or on a
  Canny edge with `method = "canny"`. The columns are named
  `<column>_edges_<statistic>`, chosen with `statistics`, and do not
  depend on the size of the images. It uses
  [`image_edge_threshold()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_edge_threshold.md)
  and a [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `threshold` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#19](https://github.com/EmilHvitfeldt/imagerecipes/issues/19)).

- Added
  [`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md),
  an extraction step that computes features from the two-dimensional
  Fourier transform of images. With `type = "radial"` the features are
  the mean power in `bins` bands of spatial frequency, and with
  `type = "coefficients"` they are the magnitudes of the lowest `size`
  frequencies along each axis. The mean is removed first, and
  `log = TRUE` applies [`log1p()`](https://rdrr.io/r/base/Log.html) to
  the features. It is written in base R with
  [`stats::fft()`](https://rdrr.io/r/stats/fft.html) and needs no extra
  package, and the columns, named `<column>_fft_radial_<NN>` or
  `<column>_fft_coef_<u>_<v>`, do not depend on the size of the images.
  Added
  [`image_fft_bins()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_fft_params.md)
  and
  [`image_fft_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_fft_params.md),
  `dials` parameters, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `bins` or `size` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#18](https://github.com/EmilHvitfeldt/imagerecipes/issues/18)).

- Added
  [`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md),
  an extraction step that filters images with a bank of Gabor filters
  and summarizes the magnitude of each response by its mean and standard
  deviation, chosen with `statistics`. The bank has `scales` center
  frequencies from `min_frequency` to `max_frequency` and `orientations`
  angles, designed as in Manjunath and Ma (1996) so that neighboring
  filters meet at half their peak. The filtering is done in the
  frequency domain in base R with
  [`stats::fft()`](https://rdrr.io/r/stats/fft.html), and needs no extra
  package. The columns, named
  `<column>_gabor_s<scale>_o<orientation>_<statistic>`, do not depend on
  the size of the images. Added
  [`image_gabor_scales()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md),
  [`image_gabor_orientations()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md)
  and
  [`image_gabor_max_frequency()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md),
  `dials` parameters, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so the three can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#17](https://github.com/EmilHvitfeldt/imagerecipes/issues/17)).

- Added
  [`step_image_glcm()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md),
  an extraction step that computes Haralick texture features from the
  gray-level co-occurrence matrix of images: the `contrast`,
  `dissimilarity`, `homogeneity`, `asm`, `energy`, `correlation` and
  `entropy`, chosen with `features`. The gray values are quantized to
  `levels`, pairs of pixels `distance` apart are counted for the angles
  0, 45, 90 and 135 degrees, and the features are averaged over the
  angles. It is written in base R and needs no extra package, and the
  columns, named `<column>_glcm_<feature>`, do not depend on the size of
  the images. Added
  [`image_glcm_levels()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_glcm_params.md)
  and
  [`image_glcm_distance()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_glcm_params.md),
  `dials` parameters, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so both can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#17](https://github.com/EmilHvitfeldt/imagerecipes/issues/17)).

- Added
  [`step_image_grayscale()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_grayscale.md),
  a transform step that converts color images to one gray channel, with
  the luma `weights` `"rec709"` (the default), `"rec601"`, `"rec2020"`
  or `"mean"`, or three numbers for the red, green and blue channels.
  The weights are applied to the stored values, images that are already
  gray are not changed, alpha is composited onto `background`, and the
  depth is kept. Later steps learn a grayscale image contract
  ([\#20](https://github.com/EmilHvitfeldt/imagerecipes/issues/20)).

- Added
  [`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md),
  an extraction step that computes the perceptual hash of images, the
  `"difference"`, `"average"`, `"perceptual"` (DCT) or `"wavelet"`
  (Haar) hash chosen with `method`. A hash has `size^2` bits, returned
  as integer 0/1 columns named `<column>_<hash>_<NN>` or, with
  `output = "string"`, as one string of 0s and 1s. The images are scaled
  with magick, so the images in a column can have different sizes. Added
  [`image_hash_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hash_size.md),
  a `dials` parameter, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `size` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#14](https://github.com/EmilHvitfeldt/imagerecipes/issues/14)).

- Added
  [`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md),
  an extraction step that computes a binned histogram of each color
  channel, as the proportion of pixels in each of `bins` equal-width
  bins over the range 0 to 1. The columns are named
  `<column>_<channel>_bin<NN>`. Added
  [`image_bins()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_bins.md),
  a `dials` parameter, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `bins` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#15](https://github.com/EmilHvitfeldt/imagerecipes/issues/15)).

- Added
  [`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md),
  an extraction step that computes the histogram of oriented gradients
  of images, with `cell_size`, `block_size`, `orientations`, a block
  normalization `norm` and `signed` gradients. It is written in base R
  and needs no extra package. The images in a column must have one size
  divisible by `cell_size`, so use
  [`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
  first. A 64 by 128 image with the defaults gives 3780 columns, named
  `<column>_hog_<NNN>`. Added
  [`image_cell_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md),
  [`image_block_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md)
  and
  [`image_orientations()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md),
  `dials` parameters, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so the three can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#16](https://github.com/EmilHvitfeldt/imagerecipes/issues/16)).

- Added
  [`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md),
  an extraction step that computes the histogram of the local binary
  patterns of images, a texture descriptor, with `points` neighbors on a
  circle of `radius` pixels and the bins chosen with `method`
  (`"uniform"`, `"riu2"` or `"default"`). It is written in base R and
  needs no extra package. The number of columns, named
  `<column>_lbp_<NN>`, depends on `points` and `method` and not on the
  size of the images. Added
  [`image_lbp_points()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_lbp_params.md)
  and
  [`image_lbp_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_lbp_params.md),
  `dials` parameters, and a
  [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so both can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#17](https://github.com/EmilHvitfeldt/imagerecipes/issues/17)).

- Added
  [`step_image_quality()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_quality.md),
  an extraction step that measures the blur (variance of the Laplacian),
  brightness, contrast, estimated noise, colorfulness, entropy and
  saturation of images, chosen with `measures`. The columns work as
  features, or as the input to
  [`recipes::step_filter()`](https://recipes.tidymodels.org/reference/step_filter.html)
  to find unusable images
  ([\#13](https://github.com/EmilHvitfeldt/imagerecipes/issues/13)).

- Added
  [`step_image_metadata()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_metadata.md),
  an extraction step for file and EXIF metadata: the width, height,
  aspect ratio, file size, format, bit depth, camera, ISO, exposure,
  aperture, focal length and timestamp, chosen with `fields`. It reads
  the original file through the path of the image, so it works after any
  other step. The latitude and longitude are only extracted with
  `gps = TRUE`. The EXIF fields are read with magick
  ([\#12](https://github.com/EmilHvitfeldt/imagerecipes/issues/12)).

- Added
  [`image_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_size.md),
  a `dials` parameter for the target size of
  [`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md),
  and a [`tunable()`](https://generics.r-lib.org/reference/tunable.html)
  method so `width` and `height` can be tuned with
  [`tune::tune()`](https://hardhat.tidymodels.org/reference/tune.html)
  ([\#11](https://github.com/EmilHvitfeldt/imagerecipes/issues/11)).

- Added
  [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)
  and
  [`check_image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md).
  A step now records the contract of each image column when it is
  prepped (channels, bit depth and optionally size), and baking coerces
  new images to it instead of erroring: grayscale is replicated to
  color, color is converted to grayscale, alpha is composited onto a
  background, and depth is rescaled. Steps have a `background` argument
  for the color alpha is composited onto (white by default), and
  `coercion = "warn"` gives a warning when images are coerced. Images
  that can’t be coerced error with class
  `imagerecipes_contract_mismatch`
  ([\#5](https://github.com/EmilHvitfeldt/imagerecipes/issues/5)).

- Added
  [`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md)
  and
  [`image_example_path()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md),
  and small example image sets to use in examples and tests: `"fashion"`
  (grayscale), `"leaves"`, `"nature"` (photos of different sizes),
  `"sprites"` (with an alpha channel) and `"tiles"`. Each set is a few
  images of a permissively licensed (MIT or CC0) data set, and has a
  help topic with its source, license and selection
  ([\#51](https://github.com/EmilHvitfeldt/imagerecipes/issues/51)).

- Added
  [`image_plot()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_plot.md)
  to draw images in a grid with base graphics, from file paths, an image
  column or pixel arrays
  ([\#51](https://github.com/EmilHvitfeldt/imagerecipes/issues/51)).

- Files are now decoded with their EXIF orientation applied by default,
  so references from
  [`image_ref()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  and
  [`as_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  give the rotated pixels and swapped height and width for rotated files
  ([\#7](https://github.com/EmilHvitfeldt/imagerecipes/issues/7)).

- Grayscale files are now decoded to one channel instead of three, and
  an alpha channel is composited onto the background instead of dropped
  ([\#5](https://github.com/EmilHvitfeldt/imagerecipes/issues/5)).

- [`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md)
  is now the real step, replacing the spike. It has the arguments `mode`
  (`"asis"`, `"rgb"` or `"gray"`), `orient` to apply the EXIF
  orientation flag when a file is decoded, `size` to resize at decode,
  and `on_error` (`"na"` or `"error"`). A path that is `NA`, missing or
  can’t be read gives a missing image. It also gained
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html) methods
  ([\#7](https://github.com/EmilHvitfeldt/imagerecipes/issues/7)).

- [`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)
  is now the real step, replacing the spike. It computes the mean,
  standard deviation, percentiles and entropy of each color channel,
  chosen with `stats` and `probs`, and names the new columns
  `<column>_<channel>_<feature>`, for example `path_r_mean`. A missing
  image gives `NA` in every new column. `keep_original_cols` now
  defaults to `FALSE`, and the step gained
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html) methods
  ([\#8](https://github.com/EmilHvitfeldt/imagerecipes/issues/8)).

- [`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
  is now the real step, replacing the spike. It has the arguments
  `width` and `height`, `fit` (`"distort"`, `"crop"` or `"pad"`),
  `interpolation` (`"bilinear"`, `"nearest"`, `"bicubic"`, `"lanczos"`
  or `"area"`) and `antialias`. It fixes one implementation of each
  filter, keeps the depth of the input, and gives a missing image for a
  missing or unreadable one. The step gained
  [`print()`](https://rdrr.io/r/base/print.html) and
  [`tidy()`](https://generics.r-lib.org/reference/tidy.html) methods
  ([\#9](https://github.com/EmilHvitfeldt/imagerecipes/issues/9)).

- [`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
  is now the real step, replacing the spike. It records per-channel
  constants on the column without rewriting pixels, chosen with
  `method`: `"channel"` (learned from the training images with a
  numerically stable variance), `"image"` (per-image standardization),
  `"scale"`, or the constants of an encoder (`"imagenet"` or `"clip"`).
  A constant channel is centered but not scaled, a preset errors for
  grayscale images, and normalizing an already normalized column is an
  error. The step gained [`print()`](https://rdrr.io/r/base/print.html)
  and [`tidy()`](https://generics.r-lib.org/reference/tidy.html) methods
  ([\#10](https://github.com/EmilHvitfeldt/imagerecipes/issues/10)).

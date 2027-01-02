# Package index

## Selectors

- [`all_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/all_image.md)
  [`all_image_predictors()`](https://emilhvitfeldt.github.io/imagerecipes/reference/all_image.md)
  : Select image columns

## Image vectors

- [`image_ref()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  [`as_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  [`is_image()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  [`image_array()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image.md)
  : Image vectors

## Image contract

- [`image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)
  [`check_image_contract()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contract.md)
  : The image contract

## Example data

- [`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md)
  [`image_example_path()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md)
  : Example image data
- [`image_example_fashion`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md)
  : Example set: fashion
- [`image_example_leaves`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md)
  : Example set: leaves
- [`image_example_nature`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md)
  : Example set: nature
- [`image_example_sprites`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md)
  : Example set: sprites
- [`image_example_tiles`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)
  : Example set: tiles
- [`image_plot()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_plot.md)
  : Plot images in a grid

## Tuning parameters

- [`image_bins()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_bins.md)
  : Number of histogram bins
- [`image_contrast_method()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_contrast_method.md)
  : Contrast method
- [`image_denoise_method()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_denoise_method.md)
  : Denoise method
- [`image_edge_threshold()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_edge_threshold.md)
  : Edge threshold parameter
- [`image_fft_bins()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_fft_params.md)
  [`image_fft_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_fft_params.md)
  : Fourier spectrum parameters
- [`image_gabor_scales()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md)
  [`image_gabor_orientations()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md)
  [`image_gabor_max_frequency()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_gabor_params.md)
  : Gabor filter bank parameters
- [`image_glcm_levels()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_glcm_params.md)
  [`image_glcm_distance()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_glcm_params.md)
  : Gray-level co-occurrence matrix parameters
- [`image_hash_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hash_size.md)
  : Perceptual hash size
- [`image_cell_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md)
  [`image_block_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md)
  [`image_orientations()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_hog_params.md)
  : Histogram of oriented gradients parameters
- [`image_lbp_points()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_lbp_params.md)
  [`image_lbp_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_lbp_params.md)
  : Local binary pattern parameters
- [`image_radius()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_radius.md)
  : Filter radius
- [`image_size()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_size.md)
  : Image size

## Reading images

- [`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md)
  [`tidy(`*`<step_image_read>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md)
  : Read images from file paths
- [`step_image_metadata()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_metadata.md)
  [`tidy(`*`<step_image_metadata>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_metadata.md)
  : File and EXIF metadata of images

## Transforming images

- [`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
  [`tidy(`*`<step_image_resize>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
  : Resize images
- [`step_image_grayscale()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_grayscale.md)
  [`tidy(`*`<step_image_grayscale>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_grayscale.md)
  : Convert images to grayscale
- [`step_image_contrast()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md)
  [`tidy(`*`<step_image_contrast>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_contrast.md)
  : Adjust the contrast of images
- [`step_image_denoise()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md)
  [`tidy(`*`<step_image_denoise>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_denoise.md)
  : Smooth and denoise images
- [`step_image_sharpen()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md)
  [`tidy(`*`<step_image_sharpen>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_sharpen.md)
  : Sharpen images
- [`step_image_edge_map()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md)
  [`tidy(`*`<step_image_edge_map>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edge_map.md)
  : Edge maps of images
- [`step_image_normalize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
  [`tidy(`*`<step_image_normalize>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_normalize.md)
  : Normalize images by channel

## Intensity and quality features

- [`step_image_histogram()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md)
  [`tidy(`*`<step_image_histogram>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_histogram.md)
  : Color histograms of image channels
- [`step_image_quality()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_quality.md)
  [`tidy(`*`<step_image_quality>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_quality.md)
  : Quality measures of images
- [`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)
  [`tidy(`*`<step_image_summary>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md)
  : Summary statistics of image channels

## Texture and shape features

- [`step_image_edges()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md)
  [`tidy(`*`<step_image_edges>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_edges.md)
  : Edge and gradient features of images
- [`step_image_fft()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md)
  [`tidy(`*`<step_image_fft>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_fft.md)
  : Fourier spectrum features of images
- [`step_image_gabor()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md)
  [`tidy(`*`<step_image_gabor>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_gabor.md)
  : Gabor filter bank features of images
- [`step_image_glcm()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md)
  [`tidy(`*`<step_image_glcm>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_glcm.md)
  : Gray-level co-occurrence matrix features of images
- [`step_image_hash()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md)
  [`tidy(`*`<step_image_hash>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hash.md)
  : Perceptual hashes of images
- [`step_image_hog()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md)
  [`tidy(`*`<step_image_hog>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_hog.md)
  : Histogram of oriented gradients of images
- [`step_image_lbp()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md)
  [`tidy(`*`<step_image_lbp>`*`)`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_lbp.md)
  : Local binary pattern histogram of images

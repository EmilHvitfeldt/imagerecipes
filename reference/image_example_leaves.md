# Example set: leaves

Color photos of beech leaves with and without beech leaf disease, larger
than the images in the other sets. Use it to try steps that need detail,
for example edges and texture, on photos of different shapes, or to
model with two labels.

## Format

A set of 8 JPEG files, 4 for each of 2 labels (`BLD`, leaves with beech
leaf disease, and `No_BLD`, leaves without it). Every image has 3 color
channels at 8 bits. Half of the images are landscape (512 x 342 pixels)
and half are portrait (384 x 512 pixels), because the photos are from
two cameras. The files take about 230 KB. Get them with
`image_example_data("leaves")`.

## Source

"Data from: Beech leaf disease symptom detection using deep learning and
computer vision tools", USDA National Agricultural Library, Ag Data
Commons, <https://doi.org/10.15482/USDA.ADC/30850214.v1>.

## License

The data is released under CC0 (public domain). Please cite the data set
when you use the images.

## Selection

The original photos are 6016 x 4016 (landscape) and 3024 x 4032
(portrait) pixels, and several megabytes each, so the images here are
small versions of them. 2 photos with a file name that starts with
`DSC_` and 2 that start with `IMG_` were drawn at random for each label
with `set.seed(51)`, from the 1,934 photos of the data set. Each one was
turned upright with its EXIF orientation, resized to fit in 512 x 512
pixels, stripped of all metadata, so there is no location in the files,
and written as JPEG with quality 80. The name of each photo in the data
set and its original size are in `sources.csv` next to the files. The
set was built by `data-raw/example-data.R` in the source of the package,
which reads only the chosen photos from the 9.6 GB download.

## See also

Other example data:
[`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md),
[`image_example_fashion`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md),
[`image_example_nature`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md),
[`image_example_sprites`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md),
[`image_example_tiles`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)

## Examples

``` r
leaves <- image_example_data("leaves")
table(leaves$label)
#> 
#>    BLD No_BLD 
#>      4      4 
image_plot(leaves$path, labels = leaves$label, ncol = 4, max = 8)


rec <- recipe(label ~ path, data = leaves) |>
  step_image_read(path) |>
  step_image_resize(path, width = 64, height = 64, fit = "crop")
resized <- bake(prep(rec), new_data = NULL)
image_plot(resized$path, labels = resized$label, ncol = 4, max = 8)
```

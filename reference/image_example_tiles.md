# Example set: tiles

Small color satellite images of land use, all the same size. Use it to
try steps that extract features from color images, for example
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md),
or to model with many labels.

## Format

A set of 50 JPEG files, 5 for each of 10 labels (`annual_crop`,
`forest`, `herbaceous_vegetation`, `highway`, `industrial`, `pasture`,
`permanent_crop`, `residential`, `river` and `sea_lake`). Every image is
64 x 64 pixels with 3 color channels at 8 bits. The files take about 170
KB. Get them with `image_example_data("tiles")`.

## Source

The RGB version of EuroSAT, Helber, Bischke, Dengel and Borth (2019),
"EuroSAT: A Novel Dataset and Deep Learning Benchmark for Land Use and
Land Cover Classification",
<https://doi.org/10.1109/JSTARS.2019.2918242>, made from Sentinel-2
satellite images. The data is from <https://zenodo.org/records/7711810>.

## License

EuroSAT is released under the MIT license. It is made from Copernicus
Sentinel data, which has its own terms of use, see
<https://sentinels.copernicus.eu/web/sentinel/terms-conditions>. Please
credit EuroSAT and the Copernicus Sentinel data when you use the images.

## Selection

5 images were drawn at random from each class of the 27,000 images with
`set.seed(51)`. The files are copied as they are, with no resizing or
re-encoding, so they are the original JPEG files. The name of each file
in EuroSAT is in `sources.csv` next to the files. The set was built by
`data-raw/example-data.R` in the source of the package.

## See also

Other example data:
[`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md),
[`image_example_fashion`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md),
[`image_example_leaves`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md),
[`image_example_nature`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md),
[`image_example_sprites`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md)

## Examples

``` r
tiles <- image_example_data("tiles")
table(tiles$label)
#> 
#>           annual_crop                forest herbaceous_vegetation 
#>                     5                     5                     5 
#>               highway            industrial               pasture 
#>                     5                     5                     5 
#>        permanent_crop           residential                 river 
#>                     5                     5                     5 
#>              sea_lake 
#>                     5 
image_plot(tiles$path, labels = tiles$label, ncol = 10, max = 50)


rec <- recipe(~path, data = tiles) |>
  step_image_read(path) |>
  step_image_summary(path, stats = "mean")
bake(prep(rec), new_data = NULL)
#> # A tibble: 50 × 3
#>    path_r_mean path_g_mean path_b_mean
#>          <dbl>       <dbl>       <dbl>
#>  1       0.714       0.622       0.578
#>  2       0.451       0.462       0.449
#>  3       0.490       0.445       0.449
#>  4       0.448       0.409       0.393
#>  5       0.307       0.344       0.374
#>  6       0.164       0.253       0.320
#>  7       0.173       0.291       0.316
#>  8       0.159       0.244       0.307
#>  9       0.113       0.196       0.253
#> 10       0.178       0.310       0.305
#> # ℹ 40 more rows
```

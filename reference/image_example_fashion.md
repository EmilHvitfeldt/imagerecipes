# Example set: fashion

Small grayscale images of clothes and shoes, all the same size. Use it
to try steps on one channel, for example
[`step_image_summary()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_summary.md),
or to model with many labels.

## Format

A set of 50 PNG files, 5 for each of 10 labels (`ankle_boot`, `bag`,
`coat`, `dress`, `pullover`, `sandal`, `shirt`, `sneaker`, `t_shirt_top`
and `trouser`). Every image is 28 x 28 pixels with one gray channel at 8
bits. The files take about 26 KB. Get them with
`image_example_data("fashion")`.

## Source

The test set of Fashion-MNIST, Xiao, Rasul and Vollgraf (2017),
<https://arxiv.org/abs/1708.07747>, from
<https://github.com/zalandoresearch/fashion-mnist>.

## License

Fashion-MNIST is copyright Zalando SE and released under the MIT
license.

## Selection

5 images were drawn at random from each class of the 10,000 test images
with `set.seed(51)`. The images are written as they are, with no
resizing or other change. The index of each image in the test set is in
`sources.csv` next to the files. The set was built by
`data-raw/example-data.R` in the source of the package.

## See also

Other example data:
[`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md),
[`image_example_leaves`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md),
[`image_example_nature`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md),
[`image_example_sprites`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md),
[`image_example_tiles`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)

## Examples

``` r
fashion <- image_example_data("fashion")
table(fashion$label)
#> 
#>  ankle_boot         bag        coat       dress    pullover 
#>           5           5           5           5           5 
#>      sandal       shirt     sneaker t_shirt_top     trouser 
#>           5           5           5           5           5 
image_plot(fashion$path, labels = fashion$label, ncol = 10, max = 50)


rec <- recipe(~path, data = fashion) |>
  step_image_read(path) |>
  step_image_summary(path, stats = c("mean", "sd"))
bake(prep(rec), new_data = NULL)
#> # A tibble: 50 × 2
#>    path_gray_mean path_gray_sd
#>             <dbl>        <dbl>
#>  1          0.395        0.385
#>  2          0.293        0.395
#>  3          0.286        0.298
#>  4          0.410        0.423
#>  5          0.349        0.397
#>  6          0.492        0.408
#>  7          0.501        0.412
#>  8          0.258        0.331
#>  9          0.329        0.374
#> 10          0.387        0.382
#> # ℹ 40 more rows
```

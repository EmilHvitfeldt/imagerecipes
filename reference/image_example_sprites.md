# Example set: sprites

Small game graphics of ships, meteors and other objects, with
transparent backgrounds and different sizes. Use it to try how steps
handle an alpha channel, for example the `background` argument that
picks the color transparent pixels are composited onto.

## Format

A set of 20 PNG files, 4 for each of 5 labels (`enemies`, `lasers`,
`meteors`, `power_ups` and `ships`). Every file has an alpha channel,
and the images are 9 x 37 to 120 x 98 pixels. Most are palette PNG
files, some are grayscale with alpha, and one is true color with alpha.
The files take about 32 KB. Get them with
`image_example_data("sprites")`.

## Source

"Space Shooter (Redux, plus fonts and sounds)" by Kenney Vleugels,
<https://www.kenney.nl>, from
<https://opengameart.org/content/space-shooter-redux>.

## License

The pack is released under CC0 (no rights reserved), see the
`license.txt` in the pack. Credit to Kenney or <https://www.kenney.nl>
is not required, but it is appreciated.

## Selection

4 images were drawn at random for each label with `set.seed(51)`. The
labels are the folders of the pack (enemies, lasers, meteors and
power-ups), and the ships that are in its top folder. The files are
copied as they are, with no resizing or re-encoding. The name of each
file in the pack is in `sources.csv` next to the files. The set was
built by `data-raw/example-data.R` in the source of the package.

## See also

Other example data:
[`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md),
[`image_example_fashion`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md),
[`image_example_leaves`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md),
[`image_example_nature`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md),
[`image_example_tiles`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)

## Examples

``` r
sprites <- image_example_data("sprites")
table(sprites$label)
#> 
#>   enemies    lasers   meteors power_ups     ships 
#>         4         4         4         4         4 
image_plot(sprites$path, labels = sprites$label, ncol = 5, max = 20)


# Transparent pixels are drawn on the background
image_plot(sprites$path, ncol = 5, max = 20, background = "black")


# and steps composite them onto their `background`
rec <- recipe(~path, data = sprites) |>
  step_image_read(path) |>
  step_image_resize(path, fit = "pad", background = "black")
resized <- bake(prep(rec), new_data = NULL)
image_plot(resized$path, ncol = 5, max = 20)
```

# Example set: nature

Color photos of birds, plants, insects and fungi, in different sizes and
shapes. Use it to try steps that have to deal with images that are not
the same size, for example
[`step_image_resize()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_resize.md)
with its `fit` argument.

## Format

A set of 24 JPEG files, 6 for each of 4 labels (`birds`, `fungi`,
`insects` and `plants`). Every image has 3 color channels at 8 bits. The
images are not the same size: the longer side is 200 pixels, and the
shorter side is 113 to 200 pixels, with both landscape and portrait
photos. The files take about 270 KB. Get them with
`image_example_data("nature")`.

## Source

Observations from iNaturalist, <https://www.inaturalist.org>, read
through its API, <https://api.inaturalist.org/v1/docs/>. The photos were
taken by iNaturalist observers who put them in the public domain.

## License

Every photo and its observation has the license CC0 (no rights reserved)
on iNaturalist. This was checked again for each photo when the set was
built. No credit is required, but the photos are by iNaturalist
observers, and the ids in `sources.csv` link each photo to its
observation.

## Selection

The candidates are research grade observations with the CC0 license for
both the observation and the photo, of birds (taxon 3), plants (47126),
insects (47158) and fungi (47170): the 50 newest below each of the
observation ids 100, 200, 300 and 400 million, with one observation for
each observer. 6 were drawn for each label with `set.seed(51)`, 3
landscape and 3 others, since most photos are portrait. Photos were
downloaded in the `large` size and resized to fit in 200 x 200 pixels.
All metadata was removed, so there is no location in the files, and they
were written as JPEG with quality 85. `sources.csv` has the photo and
observation ids and the species, and no user names or coordinates. The
set was built by `data-raw/example-data.R` in the source of the package.

## See also

Other example data:
[`image_example_data()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_data.md),
[`image_example_fashion`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md),
[`image_example_leaves`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md),
[`image_example_sprites`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md),
[`image_example_tiles`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)

## Examples

``` r
nature <- image_example_data("nature")
table(nature$label)
#> 
#>   birds   fungi insects  plants 
#>       6       6       6       6 
image_plot(nature$path, labels = nature$label, ncol = 6, max = 24)


# Resize to the same size, padding instead of stretching
rec <- recipe(~path, data = nature) |>
  step_image_read(path) |>
  step_image_resize(
    path,
    width = 64,
    height = 64,
    fit = "pad",
    background = "grey70"
  )
resized <- bake(prep(rec), new_data = NULL)
image_plot(resized$path, labels = nature$label, ncol = 6, max = 24)
```

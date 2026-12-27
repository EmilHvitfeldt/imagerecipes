# Example image data

The package ships small sets of example images, stored as files so they
work with
[`step_image_read()`](https://emilhvitfeldt.github.io/imagerecipes/reference/step_image_read.md)
the way your own images do. Each set is a small subset of a permissively
licensed (MIT, CC0 or public domain) data set. Each set has its own help
topic with its source, license and how the images were chosen, see the
table below.

## Usage

``` r
image_example_data(name)

image_example_path(name, index = 1)
```

## Arguments

- name:

  The name of a set, one of the names in the table above.

- index:

  The position of the image in the set, as in the rows of
  `image_example_data()`.

## Value

`image_example_data()` returns a tibble with columns `path` (a character
vector of file paths) and `label` (a factor). `image_example_path()`
returns a single file path.

## Details

- `image_example_data()` returns a tibble with one row for each image in
  a set: the file `path` and its `label`.

- `image_example_path()` returns the path of one image in a set, for
  examples that only need a single file.

Rows are sorted by path, so the order is the same on every platform. The
`label` is a factor whose levels are the label names in alphabetical
order. Use
[`image_plot()`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_plot.md)
to look at the images.

## The sets

Each set is a few images per label, so the package stays small.

|  |  |  |  |  |
|----|----|----|----|----|
| Set | Images | Size | Channels | Labels |
| `"fashion"` ([details](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md)) | 50 | 26 KB | 1 (gray) | 10 |
| `"leaves"` ([details](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md)) | 8 | 230 KB | 3 (color) | 2 |
| `"nature"` ([details](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md)) | 24 | 270 KB | 3 (color) | 4 |
| `"sprites"` ([details](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md)) | 20 | 32 KB | 4 (color with alpha) | 5 |
| `"tiles"` ([details](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)) | 50 | 170 KB | 3 (color) | 10 |

## See also

Other example data:
[`image_example_fashion`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_fashion.md),
[`image_example_leaves`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_leaves.md),
[`image_example_nature`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_nature.md),
[`image_example_sprites`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_sprites.md),
[`image_example_tiles`](https://emilhvitfeldt.github.io/imagerecipes/reference/image_example_tiles.md)

## Examples

``` r
dat <- image_example_data("fashion")
names(dat)
#> [1] "path"  "label"
table(dat$label)
#> 
#>  ankle_boot         bag        coat       dress    pullover 
#>           5           5           5           5           5 
#>      sandal       shirt     sneaker t_shirt_top     trouser 
#>           5           5           5           5           5 
image_plot(dat$path[1:10], labels = dat$label[1:10])


basename(image_example_path("fashion"))
#> [1] "ankle_boot_01864.png"
```

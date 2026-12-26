# The image contract

The contract of an image column records what its images look like when a
recipe is trained: the number of channels, the bit depth, and optionally
the size. When new images are baked, steps coerce them to the contract
instead of erroring.

## Usage

``` r
image_contract(x, size = FALSE, background = "white", arg = "x")

check_image_contract(x, contract, background = "white", arg = "x")
```

## Arguments

- x:

  An image vector.

- size:

  Record the size of the images? If the images differ in size, the most
  common size is used.

- background:

  The color to composite alpha channels onto, any color R knows. Steps
  have a `background` argument too.

- arg:

  The name of `x` to use in errors.

- contract:

  An image contract made by `image_contract()`.

## Value

`image_contract()` returns an `imagerecipes_image_contract` object.
`check_image_contract()` returns `x` invisibly.

## Details

`image_contract()` learns a contract from `x`. References are read one
at a time to find their number of channels and size, and nothing is
kept.

`check_image_contract()` checks that every image in `x` can be coerced
to the contract and returns `x` invisibly. It errors with class
`imagerecipes_contract_mismatch` for an image that can't: one with a
number of channels other than 1 to 4, or a size other than the recorded
size. The error reports the column, the expected and actual contract,
and the row.

## Channels

A contract has one channel (grayscale) or three (color). When the
training images disagree, the most common count wins and a warning says
so. Images are coerced to it like this:

- Grayscale to color replicates the channel.

- Color to grayscale uses the Rec. 709 luma weights,
  `0.2126 R + 0.7152 G + 0.0722 B`.

- An alpha channel (two or four channels) is composited onto
  `background`, white by default. A contract never has an alpha channel.

## Depth

Pixels are rescaled to the depth of the contract (`"raw"` for 8-bit,
`"integer"` for 16-bit and `"double"` for float). It is `NA` when the
training column only holds references, since the depth of a file is only
known once it is decoded, and then depth is not enforced.

## Size

Images of a different size are not an error, since resizing is a later
step. The size is only recorded when `size = TRUE`, for steps that need
every image to have it, and `check_image_contract()` then errors on a
different size.

## Warnings

Coercion is silent by default. Steps have a `coercion` argument, and
`coercion = "warn"` gives one warning per column when images had to be
coerced.

## Missing images

Missing and unreadable images are skipped. They stay missing.

## Examples

``` r
x <- as_image(list(
  array(as.raw(1:12), dim = c(2, 2, 3)),
  array(as.raw(1:4), dim = c(2, 2, 1))
))
contract <- image_contract(x[1])
contract
#> <image contract>: 3 channels, raw depth
check_image_contract(x, contract)
```

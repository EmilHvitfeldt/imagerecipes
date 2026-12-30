# image_ref(orient = FALSE) decodes without the EXIF orientation

    Code
      image_ref(path, orient = NA)
    Condition
      Error in `image_ref()`:
      ! `orient` must be `TRUE` or `FALSE`, not `NA`.

# new_image() validates norm

    Code
      new_image(norm = list(mean = 1))
    Condition
      Error:
      ! `norm` must be a list with elements mean and sd.
      x It is missing sd.

---

    Code
      new_image(norm = list(mean = 1:2, sd = 1))
    Condition
      Error:
      ! mean and sd in `norm` must have the same length.
      x mean has length 2 and sd has length 1.

---

    Code
      new_image(norm = "imagenet")
    Condition
      Error:
      ! `norm` must be `NULL` or a list, not a string.

---

    Code
      new_image(norm = list(1, 2))
    Condition
      Error:
      ! `norm` must be a list with elements mean and sd.
      x It is missing mean and sd.

---

    Code
      new_image(norm = list(mean = "a", sd = 1))
    Condition
      Error:
      ! mean in `norm` must be numeric, not a string.

# empty inputs give empty image vectors

    Code
      print(new_image())
    Output
      <image[0]>

# as_image() errors on unsupported input

    Code
      as_image(1)
    Condition
      Error:
      ! Can't convert a number to an <image> vector.

---

    Code
      as_image(matrix(1:4, 2))
    Condition
      Error in `as_image()`:
      ! `x` must have 3 dimensions: `height x width x channels`.
      x It has 2 dimensions: 2 x 2.

---

    Code
      as_image(list(array("a", c(1, 1, 1))))
    Condition
      Error in `as_image()`:
      ! `x[[1]]` must have <raw>, <integer> or <double> values.
      x It is a character array.

---

    Code
      as_image(list(1:3))
    Condition
      Error in `as_image()`:
      ! `x[[1]]` must be an array with dimensions `height x width x channels`.
      x It is an integer vector with no dimensions.

---

    Code
      as_image(array(1:16, c(2, 2, 2, 2)))
    Condition
      Error in `as_image()`:
      ! `x` must have 3 dimensions: `height x width x channels`.
      x It has 4 dimensions: 2 x 2 x 2 x 2.

# combining with different norm is an error

    Code
      vctrs::vec_c(a, b)
    Condition
      Error in `vec_ptype2.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.
      x The first has norm: mean = (0), sd = (1).
      x The second has norm: none.

---

    Code
      vctrs::vec_cast(a, b)
    Condition
      Error in `vec_cast.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.
      x The first has norm: mean = (0), sd = (1).
      x The second has norm: none.

# rbind of tibbles needs matching norm

    Code
      vctrs::vec_rbind(a, b)
    Condition
      Error in `vec_ptype2.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.
      x The first has norm: mean = (0), sd = (1).
      x The second has norm: none.

# images print a header and a summary per element

    Code
      print(x)
    Output
      <image[4]>
      [1] ref: a.png    px: 2x2x3 u8  NA            px: 2x2x3 i16

---

    Code
      print(tibble::tibble(img = x))
    Output
      # A tibble: 4 x 1
                  img
                <img>
      1    ref: a.png
      2  px: 2x2x3 u8
      3            NA
      4 px: 2x2x3 i16

# a set norm is noted in the header

    Code
      print(x)
    Output
      <image[1]>
      norm: mean = (0.485, 0.456, 0.406), sd = (0.2, 0.25, 0.3)
      [1] ref: a.png

# a per-image norm is valid and noted in the header

    Code
      print(x)
    Output
      <image[1]>
      norm: per image
      [1] ref: a.png

# multi-frame files use the first frame with a warning

    Code
      px <- image_decode_one(local_multiframe_file())
    Condition
      Warning:
      'frames.gif' has 2 frames. Using the first.

# decode_rgb_bytes() errors on an unexpected size

    Code
      decode_rgb_bytes(raw(5), width = 2, height = 1)
    Condition
      Error in `decode_rgb_bytes()`:
      ! Unexpected number of bytes from magick.

# pixels_normalized() errors on a channel mismatch

    Code
      pixels_normalized(px, list(mean = c(0, 0, 0), sd = c(1, 1, 1)))
    Condition
      Error:
      ! The normalization has 3 channels, but the image has 1.

# image_array() errors when norm has the wrong channel count

    Code
      image_array(x)
    Condition
      Error in `image_array()`:
      ! The normalization has 3 channels, but the image has 1.

# image_array() errors on missing or mismatched images

    Code
      image_array(image_ref(c(paths[[1]], NA)))
    Condition
      Error in `image_array()`:
      ! 1 image is missing or can't be read.
      x Positions: 2.

---

    Code
      image_array(image_ref("does-not-exist.png"))
    Condition
      Error in `image_array()`:
      ! 1 image is missing or can't be read.
      x Positions: 1.
      x Paths: 'does-not-exist.png'.

---

    Code
      image_array(image_ref(c(NA, sprintf("missing-%02d.png", 1:12))))
    Condition
      Error in `image_array()`:
      ! 13 images are missing or can't be read.
      x Positions: 1, 2, 3, 4, 5, 6, 7, 8, 9, and 10.
      x Paths: 'missing-01.png', 'missing-02.png', 'missing-03.png', 'missing-04.png', 'missing-05.png', 'missing-06.png', 'missing-07.png', 'missing-08.png', and 'missing-09.png'.
      i Showing the first 10 of 13.

---

    Code
      image_array(image_ref(paths))
    Condition
      Error in `image_array()`:
      ! All images must have the same size and number of channels.
      x Image 1 is 41x31x3, but image 2 is 42x32x3.
      i Use `step_image_resize()` first.

---

    Code
      image_array(1)
    Condition
      Error in `image_array()`:
      ! `x` must be an <image> vector, not a number.

---

    Code
      image_array(broken)
    Condition
      Error in `image_array()`:
      ! 1 image is missing or can't be read.
      x Positions: 2.
      x Paths: 'does-not-exist.png'.


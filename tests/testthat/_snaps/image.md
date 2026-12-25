# new_image() validates norm

    Code
      new_image(norm = list(mean = 1))
    Condition
      Error:
      ! `norm` must be `NULL` or a list with numeric mean and sd of the same length.

---

    Code
      new_image(norm = list(mean = 1:2, sd = 1))
    Condition
      Error:
      ! `norm` must be `NULL` or a list with numeric mean and sd of the same length.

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
      ! `x` must be a <raw>, <integer> or <double> array with dimensions `height x width x channels`.
      i It is an integer matrix.

---

    Code
      as_image(list(array("a", c(1, 1, 1))))
    Condition
      Error in `as_image()`:
      ! `x[[1]]` must be a <raw>, <integer> or <double> array with dimensions `height x width x channels`.
      i It is a character array.

# combining with different norm is an error

    Code
      vctrs::vec_c(a, b)
    Condition
      Error in `vec_ptype2.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.

---

    Code
      vctrs::vec_cast(a, b)
    Condition
      Error in `vec_cast.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.

# images print a header and a summary per element

    Code
      print(x)
    Output
      <image[4]>
      [1] ref: a.png    px: 2x2x3 u8  <NA>          px: 2x2x3 i16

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

# pixels_for_use() errors on a channel mismatch

    Code
      pixels_for_use(px, list(mean = c(0, 0, 0), sd = c(1, 1, 1)))
    Condition
      Error:
      ! The normalization has 3 channels, but the image has 1.

# image_array() errors on missing or mismatched images

    Code
      image_array(image_ref(c(paths[[1]], NA)))
    Condition
      Error in `image_array()`:
      ! Image 2 is missing or can't be read.

---

    Code
      image_array(image_ref(local_broken_file()))
    Condition
      Error in `image_array()`:
      ! Image 1 is missing or can't be read.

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


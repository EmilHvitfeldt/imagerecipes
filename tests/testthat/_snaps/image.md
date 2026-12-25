# new_image() validates norm

    Code
      new_image(norm = list(mean = 1))
    Condition
      Error:
      ! `norm` must be `NULL` or a list with numeric mean and sd of the same length.
      x It is a list where `mean` is the number 1 of length 1.

---

    Code
      new_image(norm = list(mean = 1:2, sd = 1))
    Condition
      Error:
      ! `norm` must be `NULL` or a list with numeric mean and sd of the same length.
      x It is a list where `mean` is an integer vector of length 2, `sd` is the number 1 of length 1.

---

    Code
      new_image(norm = "imagenet")
    Condition
      Error:
      ! `norm` must be `NULL` or a list with numeric mean and sd of the same length.
      x It is the string "imagenet".

---

    Code
      new_image(norm = list(1, 2))
    Condition
      Error:
      ! `norm` must be `NULL` or a list with numeric mean and sd of the same length.
      x It is a list with no named elements.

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
      x It has 2 dimensions: `2 x 2`.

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
      x It has 4 dimensions: `2 x 2 x 2 x 2`.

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
      ! 1 image is missing or can't be read.
      x Image 2: a missing image

---

    Code
      image_array(image_ref("does-not-exist.png"))
    Condition
      Error in `image_array()`:
      ! 1 image is missing or can't be read.
      x Image 1: `does-not-exist.png`

---

    Code
      image_array(image_ref(c(NA, sprintf("missing-%02d.png", 1:12))))
    Condition
      Error in `image_array()`:
      ! 13 images are missing or can't be read.
      x Image 1: a missing image
      x Image 2: `missing-01.png`
      x Image 3: `missing-02.png`
      x Image 4: `missing-03.png`
      x Image 5: `missing-04.png`
      x Image 6: `missing-05.png`
      x Image 7: `missing-06.png`
      x Image 8: `missing-07.png`
      x Image 9: `missing-08.png`
      x Image 10: `missing-09.png`
      i ... and 3 more.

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


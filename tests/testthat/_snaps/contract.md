# image_contract() uses the most common channels and warns

    Code
      contract <- image_contract(x)
    Condition
      Warning:
      The images in `x` have different numbers of channels.
      * 1 image with 1 channel
      * 2 images with 3 channels
      i Using the most common, 3.

# image_contract() checks its arguments

    Code
      image_contract("a.png")
    Condition
      Error in `image_contract()`:
      ! `x` must be an <image> vector, not a string.

---

    Code
      image_contract(image_ref("a.png"), size = 1)
    Condition
      Error in `image_contract()`:
      ! `size` must be `TRUE` or `FALSE`, not the number 1.

# the background must be a color

    Code
      image_contract(x, background = "not a color")
    Condition
      Error in `image_contract()`:
      ! `background` must be a single color R knows, not a string.

---

    Code
      image_contract(x, background = 1)
    Condition
      Error in `image_contract()`:
      ! `background` must be a single color R knows, not a number.

---

    Code
      check_image_contract(x, new_image_contract(3, "raw"), background = NA)
    Condition
      Error in `check_image_contract()`:
      ! `background` must be a single color R knows, not `NA`.

# contracts print

    Code
      image_contract(x, size = TRUE)
    Output
      <image contract>: 3 channels, raw depth, 3x2

---

    Code
      image_contract(image_ref(NA))
    Output
      <image contract>: no images

# check_image_contract() errors on channels that can't be coerced

    Code
      check_image_contract(x, contract, arg = "path")
    Condition
      Error in `check_image_contract()`:
      ! Image 2 in path doesn't match the image contract.
      x It has 5 channels, and only 1 to 4 can be coerced.
      i Expected: 3 channels, raw depth.
      i Actual: 5 channels, raw depth, 3x2.

# check_image_contract() errors on a different size when recorded

    Code
      check_image_contract(x, contract)
    Condition
      Error in `check_image_contract()`:
      ! Image 2 in x doesn't match the image contract.
      x Its size is 4x4, and the contract needs 3x2.
      i Expected: 3 channels, raw depth, 3x2.
      i Actual: 3 channels, raw depth, 4x4.

# check_image_contract() checks its arguments

    Code
      check_image_contract(x, "contract")
    Condition
      Error in `check_image_contract()`:
      ! `contract` must be an image contract, not a string.

---

    Code
      check_image_contract("a.png", image_contract(x))
    Condition
      Error in `check_image_contract()`:
      ! `x` must be an <image> vector, not a string.

# coercion warns once per column when asked to

    Code
      out <- map_contract(x, identity, new_image_contract(3, "raw"), column = "x",
      coercion = "warn")
    Condition
      Warning:
      Coerced 2 images in x to the image contract.
      i The contract is 3 channels, raw depth.

# the step background must be a color

    Code
      recipes::prep(step_image_resize(rec, path, background = "nope"))
    Condition
      Error in `step_image_resize()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

---

    Code
      recipes::prep(step_image_normalize(rec, path, background = 1))
    Condition
      Error in `step_image_normalize()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a number.

---

    Code
      recipes::prep(step_image_summary(rec, path, background = NA))
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not `NA`.

# the step coercion must be silent or warn

    Code
      step_image_resize(rec, path, coercion = "loud")
    Condition
      Error in `step_image_resize()`:
      ! `coercion` must be one of "silent" or "warn", not "loud".

---

    Code
      step_image_normalize(rec, path, coercion = 1)
    Condition
      Error in `step_image_normalize()`:
      ! `coercion` must be a character vector, not the number 1.

---

    Code
      step_image_summary(rec, path, coercion = NA)
    Condition
      Error in `step_image_summary()`:
      ! `coercion` must be a character vector, not `NA`.


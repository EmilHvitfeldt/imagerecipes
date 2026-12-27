# image_plot() draws the first `max` images with a message

    Code
      cat(cnd_message(msg))
    Output
      Drawing the first 2 of 5 images. Use `max` to draw more.

# image_plot() checks its arguments

    Code
      image_plot(1)
    Condition
      Error in `image_plot()`:
      ! Can't convert a number to an <image> vector.
    Code
      image_plot(character())
    Condition
      Error in `image_plot()`:
      ! `x` must contain at least one image.
    Code
      image_plot(files, labels = c("a", "b", "c"))
    Condition
      Error in `image_plot()`:
      ! `labels` must have length 1 or the length of `x`.
      x `labels` has length 3 and `x` has length 2.
    Code
      image_plot(files, labels = 1)
    Condition
      Error in `image_plot()`:
      ! `labels` must be a character vector or `NULL`, not the number 1.
    Code
      image_plot(files, ncol = 0)
    Condition
      Error in `image_plot()`:
      ! `ncol` must be a whole number larger than or equal to 1 or `NULL`, not the number 0.
    Code
      image_plot(files, max = 0)
    Condition
      Error in `image_plot()`:
      ! `max` must be a whole number larger than or equal to 1, not the number 0.
    Code
      image_plot(files, background = "notacolor")
    Condition
      Error in `image_plot()`:
      ! `background` must be a single color R knows, not a string.
    Code
      image_plot(files, cex = "big")
    Condition
      Error in `image_plot()`:
      ! `cex` must be a number, not the string "big".


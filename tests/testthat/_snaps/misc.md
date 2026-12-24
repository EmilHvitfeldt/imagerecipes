# check_image_cols() errors on other columns

    Code
      check_image_cols(df, "x")
    Condition
      Error:
      ! Column x must be an <image> column, not a string.
      i Use `step_image_read()` to turn file paths into an image column.

---

    Code
      check_image_cols(df, "y")
    Condition
      Error:
      ! Column y is not present in the data.


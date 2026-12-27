# a non-path column errors in prep()

    Code
      prep(rec)
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      x All columns selected for the step should be string or factor.
      * 1 integer variable found: `path`

# on_error = 'error' errors with the rows and paths

    Code
      prep(rec)
    Condition
      Error in `step_image_read()`:
      Caused by error in `bake()`:
      ! Can't read 2 images in path.
      x Rows: 2 and 3.
      x Paths: "a.png" and NA.

# bad arguments error in prep()

    Code
      prep(rec(size = 0))
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      ! `size` must be `NULL` or one or two whole numbers of at least 1, not a number.

---

    Code
      prep(rec(size = c(1, 2, 3)))
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      ! `size` must be `NULL` or one or two whole numbers of at least 1, not a double vector.

---

    Code
      prep(rec(size = 1e+10))
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      ! `size` must be `NULL` or one or two whole numbers of at least 1, not a number.

---

    Code
      prep(rec(orient = NA))
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      ! `orient` must be `TRUE` or `FALSE`, not `NA`.

---

    Code
      rec(mode = "cmyk")
    Condition
      Error in `step_image_read()`:
      ! `mode` must be one of "asis", "rgb", or "gray", not "cmyk".

---

    Code
      rec(on_error = "warn")
    Condition
      Error in `step_image_read()`:
      ! `on_error` must be one of "na" or "error", not "warn".

# prep() checks mode and on_error on an edited step

    Code
      prep(bad_mode)
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      ! `mode` must be one of "asis", "rgb", or "gray", not "cmyk".

---

    Code
      prep(bad_on_error)
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      ! `on_error` must be one of "na" or "error", not "warn".

# printing shows the options that differ from the defaults

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Reading images (mode = gray, orient = FALSE, size = 4x4, on_error = error)
        from: path

# on_error = 'error' reports one bad image

    Code
      prep(rec)
    Condition
      Error in `step_image_read()`:
      Caused by error in `bake()`:
      ! Can't read 1 image in path.
      x Rows: 2.
      x Paths: "a.png".

# on_error = 'error' shows only the first 10 bad images

    Code
      prep(rec)
    Condition
      Error in `step_image_read()`:
      Caused by error in `bake()`:
      ! Can't read 12 images in path.
      x Rows: 1, 2, 3, 4, 5, 6, 7, 8, 9, and 10.
      x Paths: "missing1.png", "missing2.png", "missing3.png", "missing4.png", "missing5.png", "missing6.png", "missing7.png", "missing8.png", "missing9.png", and "missing10.png".
      i Showing the first 10 of 12.

# on_error = 'error' also errors when baking new data

    Code
      bake(rec, new_data = new)
    Condition
      Error in `bake()`:
      ! Can't read 1 image in path.
      x Rows: 2.
      x Paths: "a.png".

# on_error = 'error' names the column with the bad path

    Code
      prep(rec)
    Condition
      Error in `step_image_read()`:
      Caused by error in `bake()`:
      ! Can't read 2 images in b.
      x Rows: 1 and 2.
      x Paths: "a.png" and NA.

# an image column is not a path column

    Code
      prep(rec)
    Condition
      Error in `step_image_read()`:
      Caused by error in `prep()`:
      x All columns selected for the step should be string or factor.
      * 1 image variable found: `path`

# printing

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Reading images from: path

---

    Code
      prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Reading images from: path | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `path`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.

# empty printing

    Code
      rec
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Operations 
      * Reading images from: <none>

---

    Code
      prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Reading images from: <none> | Trained


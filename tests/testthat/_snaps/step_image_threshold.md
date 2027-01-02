# bad arguments error

    Code
      rec(method = "nope")
    Condition
      Error in `step_image_threshold()`:
      ! `method` must be one of "otsu", "fixed", "adaptive_mean", or "adaptive_gaussian", not "nope".

---

    Code
      prep(rec(method = "fixed", level = 2))
    Condition
      Error in `step_image_threshold()`:
      Caused by error in `prep()`:
      ! `level` must be a number between 0 and 1, not the number 2.

---

    Code
      prep(rec(method = "adaptive_mean", block_size = 1))
    Condition
      Error in `step_image_threshold()`:
      Caused by error in `prep()`:
      ! `block_size` must be a whole number larger than or equal to 3, not the number 1.

---

    Code
      prep(rec(method = "adaptive_mean", block_size = 10))
    Condition
      Error in `step_image_threshold()`:
      Caused by error in `prep()`:
      ! `block_size` must be an odd number.

---

    Code
      prep(rec(method = "adaptive_gaussian", offset = -1))
    Condition
      Error in `step_image_threshold()`:
      Caused by error in `prep()`:
      ! `offset` must be a number between 0 and 1, not the number -1.

---

    Code
      prep(rec(invert = "a"))
    Condition
      Error in `step_image_threshold()`:
      Caused by error in `prep()`:
      ! `invert` must be `TRUE` or `FALSE`, not the string "a".

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_threshold()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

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
      * Thresholding images: img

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
      * Thresholding images: img | Trained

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
      * Thresholding images: <none>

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
      * Thresholding images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


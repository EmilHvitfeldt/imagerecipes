# bad arguments error

    Code
      prep(rec(points = 3))
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `prep()`:
      ! `points` must be a whole number between 4 and 16, not the number 3.

---

    Code
      prep(rec(points = 17))
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `prep()`:
      ! `points` must be a whole number between 4 and 16, not the number 17.

---

    Code
      prep(rec(points = 8.5))
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `prep()`:
      ! `points` must be a whole number, not the number 8.5.

---

    Code
      prep(rec(radius = 0.5))
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `prep()`:
      ! `radius` must be a number larger than or equal to 1, not the number 0.5.

---

    Code
      prep(rec(radius = "a"))
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `prep()`:
      ! `radius` must be a number, not the string "a".

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

---

    Code
      rec(method = "ror")
    Condition
      Error in `step_image_lbp()`:
      ! `method` must be one of "uniform", "riu2", or "default", not "ror".

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_lbp()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_lbp_01`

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
      * LBP features of images: img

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
      * LBP features of images: img | Trained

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
      * LBP features of images: <none>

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
      * LBP features of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


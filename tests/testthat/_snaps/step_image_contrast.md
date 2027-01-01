# bad arguments error

    Code
      rec(method = "nope")
    Condition
      Error in `step_image_contrast()`:
      ! `method` must be one of "equalize", "clahe", or "gamma", not "nope".

---

    Code
      prep(rec(gamma = 0))
    Condition
      Error in `step_image_contrast()`:
      Caused by error in `prep()`:
      ! `gamma` must be greater than 0.

---

    Code
      prep(rec(gamma = -1))
    Condition
      Error in `step_image_contrast()`:
      Caused by error in `prep()`:
      ! `gamma` must be a number larger than or equal to 0, not the number -1.

---

    Code
      prep(rec(clip_limit = 0.5))
    Condition
      Error in `step_image_contrast()`:
      Caused by error in `prep()`:
      ! `clip_limit` must be a number larger than or equal to 1, not the number 0.5.

---

    Code
      prep(rec(tiles = 0))
    Condition
      Error in `step_image_contrast()`:
      Caused by error in `prep()`:
      ! `tiles` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(tiles = 2.5))
    Condition
      Error in `step_image_contrast()`:
      Caused by error in `prep()`:
      ! `tiles` must be a whole number, not the number 2.5.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_contrast()`:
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
      * Adjusting image contrast: img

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
      * Adjusting image contrast: img | Trained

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
      * Adjusting image contrast: <none>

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
      * Adjusting image contrast: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


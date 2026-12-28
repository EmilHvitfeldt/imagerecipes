# bad arguments error

    Code
      prep(rec(measures = "sharpness"))
    Condition
      Error in `step_image_quality()`:
      Caused by error in `prep()`:
      ! `measures` must be one of "blur", "brightness", "contrast", "noise", "colorfulness", "entropy", or "saturation", not "sharpness".

---

    Code
      prep(rec(measures = character()))
    Condition
      Error in `step_image_quality()`:
      Caused by error in `prep()`:
      ! `measures` must have at least one measure, not an empty vector.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_quality()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# prep() checks measures on an edited step

    Code
      prep(rec)
    Condition
      Error in `step_image_quality()`:
      Caused by error in `prep()`:
      ! `measures` must be one of "blur", "brightness", "contrast", "noise", "colorfulness", "entropy", or "saturation", not "sharpness".

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_quality()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_blur`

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
      * Measuring image quality of: img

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
      * Measuring image quality of: img | Trained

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
      * Measuring image quality of: <none>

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
      * Measuring image quality of: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


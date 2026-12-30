# bad arguments error

    Code
      prep(rec(levels = 1))
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `prep()`:
      ! `levels` must be a whole number between 2 and 256, not the number 1.

---

    Code
      prep(rec(levels = 257))
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `prep()`:
      ! `levels` must be a whole number between 2 and 256, not the number 257.

---

    Code
      prep(rec(levels = 8.5))
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `prep()`:
      ! `levels` must be a whole number, not the number 8.5.

---

    Code
      prep(rec(distance = 0))
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `prep()`:
      ! `distance` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(distance = "a"))
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `prep()`:
      ! `distance` must be a whole number, not the string "a".

---

    Code
      rec(features = "variance")
    Condition
      Error in `step_image_glcm()`:
      ! `features` must be one of "contrast", "dissimilarity", "homogeneity", "asm", "energy", "correlation", or "entropy", not "variance".

---

    Code
      rec(features = character())
    Condition
      Error in `step_image_glcm()`:
      ! `features` must have at least one feature, not an empty vector.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_glcm()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_glcm_contrast`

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
      * GLCM features of images: img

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
      * GLCM features of images: img | Trained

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
      * GLCM features of images: <none>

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
      * GLCM features of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


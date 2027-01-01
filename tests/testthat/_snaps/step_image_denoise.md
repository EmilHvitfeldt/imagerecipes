# bad arguments error

    Code
      rec(method = "nope")
    Condition
      Error in `step_image_denoise()`:
      ! `method` must be one of "gaussian", "median", or "bilateral", not "nope".

---

    Code
      prep(rec(radius = 0))
    Condition
      Error in `step_image_denoise()`:
      Caused by error in `prep()`:
      ! `radius` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(radius = 1.5))
    Condition
      Error in `step_image_denoise()`:
      Caused by error in `prep()`:
      ! `radius` must be a whole number, not the number 1.5.

---

    Code
      prep(rec(sigma = 0))
    Condition
      Error in `step_image_denoise()`:
      Caused by error in `prep()`:
      ! `sigma` must be greater than 0.

---

    Code
      prep(rec(sigma = "a"))
    Condition
      Error in `step_image_denoise()`:
      Caused by error in `prep()`:
      ! `sigma` must be a number or `NULL`, not the string "a".

---

    Code
      prep(rec(sigma_color = -1))
    Condition
      Error in `step_image_denoise()`:
      Caused by error in `prep()`:
      ! `sigma_color` must be a number larger than or equal to 0, not the number -1.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_denoise()`:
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
      * Denoising images: img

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
      * Denoising images: img | Trained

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
      * Denoising images: <none>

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
      * Denoising images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


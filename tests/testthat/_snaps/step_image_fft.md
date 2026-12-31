# bad arguments error

    Code
      prep(rec(bins = 0))
    Condition
      Error in `step_image_fft()`:
      Caused by error in `prep()`:
      ! `bins` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(bins = 2.5))
    Condition
      Error in `step_image_fft()`:
      Caused by error in `prep()`:
      ! `bins` must be a whole number, not the number 2.5.

---

    Code
      prep(rec(size = 1))
    Condition
      Error in `step_image_fft()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number larger than or equal to 2, not the number 1.

---

    Code
      prep(rec(size = "a"))
    Condition
      Error in `step_image_fft()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number, not the string "a".

---

    Code
      prep(rec(log = NA))
    Condition
      Error in `step_image_fft()`:
      Caused by error in `prep()`:
      ! `log` must be `TRUE` or `FALSE`, not `NA`.

---

    Code
      rec(type = "phase")
    Condition
      Error in `step_image_fft()`:
      ! `type` must be one of "radial" or "coefficients", not "phase".

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_fft()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_fft()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_fft_radial_1`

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
      * Fourier spectrum features of images: img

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
      * Fourier spectrum features of images: img | Trained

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
      * Fourier spectrum features of images: <none>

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
      * Fourier spectrum features of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


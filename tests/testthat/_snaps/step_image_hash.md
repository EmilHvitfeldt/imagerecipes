# bad arguments error

    Code
      rec(method = "nope")
    Condition
      Error in `step_image_hash()`:
      ! `method` must be one of "difference", "average", "perceptual", or "wavelet", not "nope".

---

    Code
      rec(output = "nope")
    Condition
      Error in `step_image_hash()`:
      ! `output` must be one of "bits" or "string", not "nope".

---

    Code
      prep(rec(size = 1))
    Condition
      Error in `step_image_hash()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number between 2 and 32, not the number 1.

---

    Code
      prep(rec(size = 33))
    Condition
      Error in `step_image_hash()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number between 2 and 32, not the number 33.

---

    Code
      prep(rec(size = 2.5))
    Condition
      Error in `step_image_hash()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number, not the number 2.5.

---

    Code
      prep(rec(size = "a"))
    Condition
      Error in `step_image_hash()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number, not the string "a".

---

    Code
      prep(rec(size = NULL))
    Condition
      Error in `step_image_hash()`:
      Caused by error in `prep()`:
      ! `size` must be a whole number, not `NULL`.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_hash()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_hash()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_dhash_1`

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
      * Perceptual hashes of images: img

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
      * Perceptual hashes of images: img | Trained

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
      * Perceptual hashes of images: <none>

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
      * Perceptual hashes of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


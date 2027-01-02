# bad arguments error

    Code
      prep(rec(amount = -1))
    Condition
      Error in `step_image_sharpen()`:
      Caused by error in `prep()`:
      ! `amount` must be a number larger than or equal to 0, not the number -1.

---

    Code
      prep(rec(radius = 0))
    Condition
      Error in `step_image_sharpen()`:
      Caused by error in `prep()`:
      ! `radius` must be greater than 0.

---

    Code
      prep(rec(radius = "a"))
    Condition
      Error in `step_image_sharpen()`:
      Caused by error in `prep()`:
      ! `radius` must be a number, not the string "a".

---

    Code
      prep(rec(threshold = -0.1))
    Condition
      Error in `step_image_sharpen()`:
      Caused by error in `prep()`:
      ! `threshold` must be a number larger than or equal to 0, not the number -0.1.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_sharpen()`:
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
      * Sharpening images: img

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
      * Sharpening images: img | Trained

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
      * Sharpening images: <none>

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
      * Sharpening images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


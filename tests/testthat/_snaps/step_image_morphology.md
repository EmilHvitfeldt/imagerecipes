# an unknown shape errors in the constructor

    Code
      step_image_morphology(rec, img, shape = "star")
    Condition
      Error in `step_image_morphology()`:
      ! `shape` must be one of "square", "cross", or "disk", not "star".
      i Did you mean "square"?

# bad arguments error

    Code
      rec(operation = "nope")
    Condition
      Error in `step_image_morphology()`:
      ! `operation` must be one of "erode", "dilate", "open", or "close", not "nope".
      i Did you mean "open"?

---

    Code
      rec(shape = "nope")
    Condition
      Error in `step_image_morphology()`:
      ! `shape` must be one of "square", "cross", or "disk", not "nope".

---

    Code
      prep(rec(radius = 0))
    Condition
      Error in `step_image_morphology()`:
      Caused by error in `prep()`:
      ! `radius` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(radius = 1.5))
    Condition
      Error in `step_image_morphology()`:
      Caused by error in `prep()`:
      ! `radius` must be a whole number, not the number 1.5.

---

    Code
      prep(rec(iterations = 0))
    Condition
      Error in `step_image_morphology()`:
      Caused by error in `prep()`:
      ! `iterations` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_morphology()`:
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
      * Morphology on images: img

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
      * Morphology on images: img | Trained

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
      * Morphology on images: <none>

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
      * Morphology on images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


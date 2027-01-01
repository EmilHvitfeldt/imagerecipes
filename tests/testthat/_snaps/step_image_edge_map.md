# bad arguments error

    Code
      prep(rec(threshold = 1.5))
    Condition
      Error in `step_image_edge_map()`:
      Caused by error in `prep()`:
      ! `threshold` must be a number between 0 and 1, not the number 1.5.

---

    Code
      prep(rec(threshold = "a"))
    Condition
      Error in `step_image_edge_map()`:
      Caused by error in `prep()`:
      ! `threshold` must be a number, not the string "a".

---

    Code
      rec(method = "prewitt")
    Condition
      Error in `step_image_edge_map()`:
      ! `method` must be one of "sobel" or "canny", not "prewitt".

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_edge_map()`:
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
      * Edge maps of images: img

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
      * Edge maps of images: img | Trained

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
      * Edge maps of images: <none>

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
      * Edge maps of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


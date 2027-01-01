# bad arguments error

    Code
      prep(rec(threshold = 1.5))
    Condition
      Error in `step_image_edges()`:
      Caused by error in `prep()`:
      ! `threshold` must be a number between 0 and 1, not the number 1.5.

---

    Code
      prep(rec(threshold = -0.1))
    Condition
      Error in `step_image_edges()`:
      Caused by error in `prep()`:
      ! `threshold` must be a number between 0 and 1, not the number -0.1.

---

    Code
      prep(rec(threshold = "a"))
    Condition
      Error in `step_image_edges()`:
      Caused by error in `prep()`:
      ! `threshold` must be a number, not the string "a".

---

    Code
      rec(method = "prewitt")
    Condition
      Error in `step_image_edges()`:
      ! `method` must be one of "sobel" or "canny", not "prewitt".

---

    Code
      rec(statistics = "range")
    Condition
      Error in `step_image_edges()`:
      ! `statistics` must be one of "mean", "sd", "max", "median", "q90", or "density", not "range".

---

    Code
      rec(statistics = character())
    Condition
      Error in `step_image_edges()`:
      ! `statistics` must have at least one statistic, not an empty vector.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_edges()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_edges()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_edges_mean`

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
      * Edge features of images: img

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
      * Edge features of images: img | Trained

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
      * Edge features of images: <none>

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
      * Edge features of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


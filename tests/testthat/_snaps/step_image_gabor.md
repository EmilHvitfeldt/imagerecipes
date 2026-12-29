# bad arguments error

    Code
      prep(rec(scales = 0))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `scales` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(scales = 2.5))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `scales` must be a whole number, not the number 2.5.

---

    Code
      prep(rec(orientations = 1))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `orientations` must be a whole number larger than or equal to 2, not the number 1.

---

    Code
      prep(rec(max_frequency = 0.6))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `max_frequency` must be a number between 0.001 and 0.5, not the number 0.6.

---

    Code
      prep(rec(min_frequency = 0))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `min_frequency` must be a number between 0.001 and 0.5, not the number 0.

---

    Code
      prep(rec(min_frequency = "a"))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `min_frequency` must be a number, not the string "a".

---

    Code
      prep(rec(min_frequency = 0.4, max_frequency = 0.1))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `min_frequency` must be smaller than `max_frequency` when `scales` is more than 1.
      x `min_frequency` is 0.4 and `max_frequency` is 0.1.

---

    Code
      prep(rec(min_frequency = 0.3, max_frequency = 0.3))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `min_frequency` must be smaller than `max_frequency` when `scales` is more than 1.
      x `min_frequency` is 0.3 and `max_frequency` is 0.3.

---

    Code
      rec(statistics = "median")
    Condition
      Error in `step_image_gabor()`:
      ! `statistics` must be one of "mean" or "sd", not "median".
      i Did you mean "mean"?

---

    Code
      rec(statistics = character())
    Condition
      Error in `step_image_gabor()`:
      ! `statistics` must have at least one statistic, not an empty vector.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_gabor()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_gabor_s1_o1_mean`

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
      * Gabor features of images: img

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
      * Gabor features of images: img | Trained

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
      * Gabor features of images: <none>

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
      * Gabor features of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


# bad arguments error

    Code
      rec(stats = "median")
    Condition
      Error in `step_image_summary()`:
      ! `stats` must be one of "mean", "sd", "percentile", or "entropy", not "median".
      i Did you mean "mean"?

---

    Code
      rec(stats = character())
    Condition
      Error in `step_image_summary()`:
      ! `stats` must have at least one statistic, not an empty vector.

---

    Code
      prep(rec(probs = 1.5))
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `probs` must be a numeric vector of unique probabilities between 0 and 1.

---

    Code
      prep(rec(probs = c(0.5, 0.5)))
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `probs` must be a numeric vector of unique probabilities between 0 and 1.

---

    Code
      prep(rec(probs = "a"))
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `probs` must be a numeric vector of unique probabilities between 0 and 1.

---

    Code
      prep(rec(probs = NULL))
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `probs` must be a numeric vector of unique probabilities between 0 and 1.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

# prep() checks stats on an edited step

    Code
      prep(rec)
    Condition
      Error in `step_image_summary()`:
      Caused by error in `prep()`:
      ! `stats` must be one of "mean", "sd", "percentile", or "entropy", not "median".
      i Did you mean "mean"?

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_summary()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_gray_mean`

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
      * Summarizing images: img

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
      * Summarizing images: img | Trained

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
      * Summarizing images: <none>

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
      * Summarizing images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


# weights apply to color images in a mostly gray column

    Code
      res <- bake(prep(rec), new_data = NULL)
    Condition
      Warning:
      The images in `img` have different numbers of channels.
      * 2 images with 1 channel
      * 1 image with 3 channels
      i Using the most common, 1.

# a normalization for three channels errors

    Code
      prep(rec)
    Condition
      Error in `step_image_grayscale()`:
      Caused by error in `bake()`:
      ! Can't convert img to grayscale.
      x It is normalized with constants for 3 channels.
      i Put `step_image_normalize()` after `step_image_grayscale()`.

# bad arguments error

    Code
      prep(rec(weights = "rec999"))
    Condition
      Error in `step_image_grayscale()`:
      Caused by error in `prep()`:
      ! `weights` must be a preset ("rec709", "rec601", "rec2020", or "mean") or three numbers, not "rec999".

---

    Code
      prep(rec(weights = c(1, 2)))
    Condition
      Error in `step_image_grayscale()`:
      Caused by error in `prep()`:
      ! `weights` must be a preset ("rec709", "rec601", "rec2020", or "mean") or three non-negative numbers.
      i The numbers must be finite and not all zero.

---

    Code
      prep(rec(weights = c(1, -1, 1)))
    Condition
      Error in `step_image_grayscale()`:
      Caused by error in `prep()`:
      ! `weights` must be a preset ("rec709", "rec601", "rec2020", or "mean") or three non-negative numbers.
      i The numbers must be finite and not all zero.

---

    Code
      prep(rec(weights = c(0, 0, 0)))
    Condition
      Error in `step_image_grayscale()`:
      Caused by error in `prep()`:
      ! `weights` must be a preset ("rec709", "rec601", "rec2020", or "mean") or three non-negative numbers.
      i The numbers must be finite and not all zero.

---

    Code
      prep(rec(weights = NA_real_))
    Condition
      Error in `step_image_grayscale()`:
      Caused by error in `prep()`:
      ! `weights` must be a preset ("rec709", "rec601", "rec2020", or "mean") or three non-negative numbers.
      i The numbers must be finite and not all zero.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_grayscale()`:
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
      * Converting images to grayscale: img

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
      * Converting images to grayscale: img | Trained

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
      * Converting images to grayscale: <none>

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
      * Converting images to grayscale: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


# bad arguments are caught in prep()

    Code
      recipes::prep(step_image_resize(rec, img, width = 0))
    Condition
      Error in `step_image_resize()`:
      Caused by error in `prep()`:
      ! `width` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      recipes::prep(step_image_resize(rec, img, height = 2.5))
    Condition
      Error in `step_image_resize()`:
      Caused by error in `prep()`:
      ! `height` must be a whole number, not the number 2.5.

---

    Code
      recipes::prep(step_image_resize(rec, img, antialias = NA))
    Condition
      Error in `step_image_resize()`:
      Caused by error in `prep()`:
      ! `antialias` must be `TRUE` or `FALSE`, not `NA`.

---

    Code
      step_image_resize(rec, img, fit = "stretch")
    Condition
      Error in `step_image_resize()`:
      ! `fit` must be one of "distort", "crop", or "pad", not "stretch".

---

    Code
      step_image_resize(rec, img, interpolation = "cubic")
    Condition
      Error in `step_image_resize()`:
      ! `interpolation` must be one of "bilinear", "nearest", "bicubic", "lanczos", or "area", not "cubic".
      i Did you mean "bicubic"?

---

    Code
      recipes::prep(rec)
    Condition
      Error in `step_image_resize()`:
      Caused by error in `prep()`:
      ! `fit` must be one of "distort", "crop", or "pad", not "stretch".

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
      * Resizing images: img

---

    Code
      recipes::prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Resizing images: img | Trained

# bake() errors when a needed column is missing

    Code
      recipes::bake(rec, new_data = dat[, "y"])
    Condition
      Error in `recipes::bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.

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
      * Resizing images: <none>

---

    Code
      recipes::prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      outcome:   1
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Resizing images: <none> | Trained


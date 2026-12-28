# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_metadata()`:
      Caused by error in `vctrs::vec_cbind()`:
      ! Names must be unique.
      x These names are duplicated:
        * "img_width" at locations 2 and 4.

# a file with several frames uses the first, with a warning

    Code
      res <- bake(prep(rec), new_data = NULL)
    Condition
      Warning:
      'frames.gif' has 2 frames. Using the first.

# a column that is not an image is an error

    Code
      prep(rec)
    Condition
      Error in `step_image_metadata()`:
      Caused by error in `prep()`:
      ! Column img must be an <image> column, not a <factor> object.
      i Use `step_image_read()` to turn file paths into an image column.

# bad arguments are errors

    Code
      prep(step_image_metadata(rec, img, fields = character()))
    Condition
      Error in `step_image_metadata()`:
      Caused by error in `prep()`:
      ! `fields` must have at least one field, not an empty vector.

---

    Code
      prep(step_image_metadata(rec, img, fields = "colour"))
    Condition
      Error in `step_image_metadata()`:
      Caused by error in `prep()`:
      ! `fields` must be one of "width", "height", "aspect_ratio", "file_size", "format", "bit_depth", "camera", "iso", "exposure", "aperture", "focal_length", or "timestamp", not "colour".

---

    Code
      prep(step_image_metadata(rec, img, gps = "yes"))
    Condition
      Error in `step_image_metadata()`:
      Caused by error in `prep()`:
      ! `gps` must be `TRUE` or `FALSE`, not the string "yes".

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
      * Reading image metadata: img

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
      * Reading image metadata: img | Trained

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
      * Reading image metadata: <none>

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
      * Reading image metadata: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


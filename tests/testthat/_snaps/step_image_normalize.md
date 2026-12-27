# presets error for a grayscale contract

    Code
      prep(rec)
    Condition
      Error in `step_image_normalize()`:
      Caused by error in `purrr::map()`:
      i In index: 1.
      i With name: img.
      Caused by error in `.f()`:
      ! "clip" needs color images, but img is grayscale.
      i Use `method = "channel"` or a color image contract.

# a column that is already normalized errors

    Code
      prep(rec)
    Condition
      Error in `step_image_normalize()`:
      Caused by error in `bake()`:
      ! path is already normalized.
      x It has norm: mean = (0.118, 0.882, 0.392), sd = (0.039, 0.039, 1).
      i Use one `step_image_normalize()` per column.

# image vectors with different normalizations do not combine

    Code
      vctrs::vec_c(a, b)
    Condition
      Error in `vec_ptype2.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.
      x The first has norm: none.
      x The second has norm: mean = (0, 0, 0), sd = (1, 1, 1).

# method is checked

    Code
      step_image_normalize(rec, path, method = "zscore")
    Condition
      Error in `step_image_normalize()`:
      ! `method` must be one of "channel", "image", "scale", "imagenet", or "clip", not "zscore".

# empty printing

    Code
      rec
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      predictor: 1
      
      -- Operations 
      * Normalizing images: <none>

---

    Code
      prep(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      predictor: 1
      
      -- Training information 
      Training data contained 1 data points and no incomplete rows.
      
      -- Operations 
      * Normalizing images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.

# printing

    Code
      print(rec)
    Message
      
      -- Recipe ----------------------------------------------------------------------
      
      -- Inputs 
      Number of variables by role
      predictor: 1
      
      -- Operations 
      * Normalizing images: path


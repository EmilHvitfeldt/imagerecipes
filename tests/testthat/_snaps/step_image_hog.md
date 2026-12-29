# baking an image of another size is an error

    Code
      bake(prepped, new_data = other)
    Condition
      Error in `coerce_pixels()`:
      ! Image 1 in img doesn't match the image contract.
      x Its size is 16x24, and the contract needs 16x16.
      i Expected: 1 channel, raw depth, 16x16.
      i Actual: 1 channel, raw depth, 16x24.

# bad arguments error

    Code
      prep(rec(cell_size = 1))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `cell_size` must be a whole number larger than or equal to 2, not the number 1.

---

    Code
      prep(rec(cell_size = 2.5))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `cell_size` must be a whole number, not the number 2.5.

---

    Code
      prep(rec(block_size = 0))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `block_size` must be a whole number larger than or equal to 1, not the number 0.

---

    Code
      prep(rec(orientations = 1))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `orientations` must be a whole number between 2 and 180, not the number 1.

---

    Code
      prep(rec(orientations = 181))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `orientations` must be a whole number between 2 and 180, not the number 181.

---

    Code
      prep(rec(signed = NA))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `signed` must be `TRUE` or `FALSE`, not `NA`.

---

    Code
      prep(rec(background = "nope"))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `background` must be a single color R knows, not a string.

---

    Code
      rec(norm = "L3")
    Condition
      Error in `step_image_hog()`:
      ! `norm` must be one of "L2-Hys", "L2", or "L1", not "L3".
      i Did you mean "L2"?

# the image size must fit the cells and blocks

    Code
      prep(step_image_hog(recipe(y ~ img, data = mixed), img))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! The images in img must all have the same size.
      x Found 2 sizes: "16x16" and "16x24".
      i Use `step_image_resize()` before `step_image_hog()` to give them one size.

---

    Code
      prep(step_image_hog(recipe(y ~ img, data = odd), img))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! The size of the images in img must be divisible by `cell_size`.
      x The images are 16x17, and `cell_size` is 8.
      i Use `step_image_resize()` before `step_image_hog()` to resize to a multiple of 8.

---

    Code
      prep(step_image_hog(recipe(y ~ img, data = fixed), img, block_size = 3))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! `block_size` must not be larger than the number of cells.
      x The images in img have 2 by 2 cells, and `block_size` is 3.
      i Use a smaller `block_size` or `cell_size`, or larger images.

---

    Code
      prep(step_image_hog(recipe(y ~ img, data = big), img, cell_size = 2,
      orientations = 180))
    Condition
      Error in `step_image_hog()`:
      Caused by error in `prep()`:
      ! The images in img would give too many features.
      x 11,612,880 features per image is more than the limit of 10,000,000.
      i Use a larger `cell_size` or `block_size`, fewer `orientations`, or smaller images.

# existing columns with the same name are an error

    Code
      prep(rec)
    Condition
      Error in `step_image_hog()`:
      Caused by error in `bake()`:
      ! Name collision occurred. The following variable names already exist:
      * `img_hog_01`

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
      * HOG features of images: img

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
      * HOG features of images: img | Trained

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
      * HOG features of images: <none>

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
      * HOG features of images: <none> | Trained

# bake() errors when a needed column is missing

    Code
      bake(rec, new_data = dat[, "y"])
    Condition
      Error in `bake()`:
      x The following required columns are missing from `new_data`: `img`.
      i These columns have one of the following roles, which are required at `bake()` time: `predictor`.


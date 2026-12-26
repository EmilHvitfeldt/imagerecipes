# image vectors with different normalizations do not combine

    Code
      vctrs::vec_c(a, b)
    Condition
      Error in `vec_ptype2.imagerecipes_image.imagerecipes_image()`:
      ! Can't combine image vectors with different normalizations.
      x The first has norm: none.
      x The second has norm: mean = (0, 0, 0), sd = (1, 1, 1).


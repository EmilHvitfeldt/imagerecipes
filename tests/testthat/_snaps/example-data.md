# image_example_data() and image_example_path() check their arguments

    Code
      image_example_data()
    Condition
      Error in `image_example_data()`:
      ! `name` is absent but must be supplied.
    Code
      image_example_data("gamma")
    Condition
      Error in `image_example_data()`:
      ! `name` must be one of "alpha" or "beta", not "gamma".
    Code
      image_example_data(1)
    Condition
      Error in `image_example_data()`:
      ! `name` must be a character vector, not the number 1.
    Code
      image_example_path()
    Condition
      Error in `image_example_path()`:
      ! `name` is absent but must be supplied.
    Code
      image_example_path("gamma")
    Condition
      Error in `image_example_path()`:
      ! `name` must be one of "alpha" or "beta", not "gamma".
    Code
      image_example_path("alpha", index = 0)
    Condition
      Error in `image_example_path()`:
      ! `index` must be a whole number between 1 and 4, not the number 0.
    Code
      image_example_path("alpha", index = 5)
    Condition
      Error in `image_example_path()`:
      ! `index` must be a whole number between 1 and 4, not the number 5.
    Code
      image_example_path("alpha", index = "a")
    Condition
      Error in `image_example_path()`:
      ! `index` must be a whole number, not the string "a".


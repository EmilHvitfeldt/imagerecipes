test_that("check_image_cols() accepts image columns", {
  df <- tibble::tibble(x = image_ref("a.png"))
  expect_identical(check_image_cols(df, "x"), df)
})

test_that("check_image_cols() errors on other columns", {
  df <- tibble::tibble(x = "a.png")
  expect_snapshot(check_image_cols(df, "x"), error = TRUE)
  expect_snapshot(check_image_cols(df, "y"), error = TRUE)
  expect_error(
    check_image_cols(df, "x"),
    class = "imagerecipes_image_column"
  )
})

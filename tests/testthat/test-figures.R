test_that("every step has a figure or a reason for not having one", {
  skip_if_not(
    file.exists(test_path("../../data-raw/figures.R")),
    "Not run from the package source."
  )
  steps <- gsub(
    "_",
    "-",
    sort(grep(
      "^step_image_",
      getNamespaceExports("imagerecipes"),
      value = TRUE
    ))
  )
  has_figure <- file.exists(test_path(
    "../../man/figures",
    paste0(steps, ".png")
  ))
  expect_identical(
    setdiff(steps[!has_figure], names(figure_exemptions())),
    character()
  )
})

test_that("steps with a figure are not also exempt", {
  skip_if_not(
    file.exists(test_path("../../data-raw/figures.R")),
    "Not run from the package source."
  )
  figures <- list.files(
    test_path("../../man/figures"),
    pattern = "^step-image-.*\\.png$"
  )
  expect_identical(
    intersect(sub("\\.png$", "", figures), names(figure_exemptions())),
    character()
  )
})

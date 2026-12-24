#' Select image columns
#'
#' `all_image()` selects all `image` columns, regardless of role.
#' `all_image_predictors()` selects all `image` columns that have the
#' `"predictor"` role.
#'
#' recipes types an `image` column as `"other"`, which would also match any
#' other list-column. These selectors match on the `image` class instead.
#'
#' @return A selector function for use in recipe steps.
#' @seealso [recipes::has_role()], [recipes::has_type()]
#' @export
all_image <- function() {
  recipes::has_type("image")
}

#' @rdname all_image
#' @export
all_image_predictors <- function() {
  intersect(recipes::has_role("predictor"), recipes::has_type("image"))
}

#' @exportS3Method recipes::.get_data_types
.get_data_types.imagerecipes_image <- function(x) {
  "image"
}

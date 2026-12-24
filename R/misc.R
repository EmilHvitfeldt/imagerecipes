# Internal helpers shared between steps go here.

# Checks that every column in `cols` of `data` is an image column. This is the
# contract every step relies on, so it is checked in `prep()` and `bake()`.
check_image_cols <- function(data, cols, call = rlang::caller_env()) {
  for (col in cols) {
    if (!col %in% names(data)) {
      cli::cli_abort(
        "Column {.field {col}} is not present in the data.",
        class = "imagerecipes_image_column",
        call = call
      )
    }
    if (!is_image(data[[col]])) {
      cli::cli_abort(
        c(
          "Column {.field {col}} must be an {.cls image} column, not {.obj_type_friendly {data[[col]]}}.",
          i = "Use {.fn step_image_read} to turn file paths into an image column."
        ),
        class = "imagerecipes_image_column",
        call = call
      )
    }
  }
  invisible(data)
}

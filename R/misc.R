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

# The labels `<prefix>1` to `<prefix>n`, with the number zero-padded to the width
# of `n`, such as "lbp_001" to "lbp_059". No labels for `n` of 0.
numbered_labels <- function(prefix, n) {
  if (n == 0) {
    return(character())
  }
  paste0(
    prefix,
    formatC(
      seq_len(n),
      width = nchar(format(n, scientific = FALSE)),
      flag = "0"
    )
  )
}

# The tail shared by the `bake()` methods of extraction steps: adds the columns
# that `f(col)` returns for each selected column, and drops the originals if
# requested. `f` returns a named list with one value per row of `new_data`.
bake_new_columns <- function(
  new_data,
  object,
  f,
  call = rlang::caller_env()
) {
  res <- unlist(lapply(unname(object$columns), f), recursive = FALSE)
  res <- tibble::new_tibble(res, nrow = nrow(new_data))
  recipes::check_name(res, new_data, object, newname = names(res), call = call)
  new_data <- vctrs::vec_cbind(new_data, res, .name_repair = "minimal")
  recipes::remove_original_cols(new_data, object, object$columns)
}

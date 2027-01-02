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

numbered_labels <- function(prefix, n) {
  if (n == 0) {
    return(character())
  }
  recipes::names0(n, prefix)
}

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

tidy_whole <- function(x) {
  if (is.numeric(x)) as.integer(x) else x
}

is_tune_call <- function(x) {
  is.call(x) && identical(x[[1]], quote(tune))
}

arg_match_tunable <- function(
  arg,
  values,
  arg_nm = rlang::caller_arg(arg),
  call = rlang::caller_env()
) {
  if (is_tune_call(arg)) {
    return(arg)
  }
  rlang::arg_match(arg, values, error_arg = arg_nm, error_call = call)
}

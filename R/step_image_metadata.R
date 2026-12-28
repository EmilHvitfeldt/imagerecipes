#' File and EXIF metadata of images
#'
#' `step_image_metadata()` creates a recipe step that extracts file and EXIF
#' metadata from the original image files: the size, the format, the bit depth,
#' the camera and the settings it used. It is an extraction step: the new
#' columns are predictors, and the image column is not modified.
#'
#' The step reads the original file through the path of the image, so it works
#' whatever steps came before it, and it describes the file, not the current
#' pixels. A reference is its own path, and decoded pixels keep the path they
#' were decoded from. Pixels that did not come from a file, such as an array
#' given to [as_image()], have no path.
#'
#' The new columns are named `<column>_<field>`, for example `path_width` and
#' `path_iso`, in the order of `fields`, followed by the GPS columns. The fields
#' are:
#'
#' * `"width"` and `"height"`: the size in pixels with the EXIF orientation
#'   applied, so they match the decoded pixels and a portrait photo stored
#'   sideways is taller than wide. Integers.
#' * `"aspect_ratio"`: the width divided by the height.
#' * `"file_size"`: the size of the file in bytes.
#' * `"format"`: the file format, such as `"PNG"` or `"JPEG"`. Character.
#' * `"bit_depth"`: the bits per sample, `8` or `16`, as the file is decoded,
#'   see [image]. A 16-bit file whose samples are all exactly 8-bit values is
#'   reported as `8`. The file is decoded to find it, so leave it out when you
#'   don't need it. Integer.
#' * `"camera"`: the make and model of the camera, such as `"Canon EOS 5D"`
#'   (the make is not repeated when the model already starts with it).
#'   Character.
#' * `"iso"`: the ISO speed.
#' * `"exposure"`: the exposure time in seconds, so 1/250 is `0.004`.
#' * `"aperture"`: the f-number.
#' * `"focal_length"`: the focal length in millimeters.
#' * `"timestamp"`: when the photo was taken, from `DateTimeOriginal` or else
#'   `CreateDate`. EXIF stores a local wall-clock time with no time zone, which
#'   is read as UTC. A `POSIXct` column.
#'
#' The fields `"width"`, `"height"`, `"aspect_ratio"`, `"format"` and
#' `"bit_depth"` decode each file with magick, which is slow and uses memory on
#' large data sets, so leave out the ones you don't need. `"file_size"` and the
#' EXIF fields don't need the whole image: a JPEG is read at its smallest scale
#' when only these are asked for.
#'
#' Most models can't use the character and date-time columns as they are, so
#' they usually need a later step.
#'
#' The EXIF fields are read with magick, from the `exif:` attributes of the
#' file, so only the common tags above are available.
#'
#' @section GPS:
#' The location of a photo is a privacy hazard, so it is off by default. Use
#' `gps = TRUE` to add the columns `<column>_latitude` and `<column>_longitude`,
#' in signed decimal degrees (south and west are negative). The location is
#' never taken from the files unless `gps = TRUE`. Think about who sees the
#' data before you ask for it.
#'
#' @section Missing values:
#' A missing image, a path that doesn't exist or can't be read, and pixels with
#' no path give `NA` for every new column in that row. A field that a file does
#' not have, such as the camera of a PNG, is `NA` too. A file with several
#' frames uses the first, with a warning.
#'
#' @param recipe A recipe object. The step will be added to the sequence of
#'   operations for this recipe.
#' @param ... One or more selector functions to choose which variables are
#'   affected by the step. See [recipes::selections()] for more details.
#' @param role For model terms created by this step, what analysis role should
#'   they be assigned? Defaults to `"predictor"`.
#' @param trained A logical to indicate if the quantities for preprocessing
#'   have been estimated.
#' @param fields The metadata to extract, any of `"width"`, `"height"`,
#'   `"aspect_ratio"`, `"file_size"`, `"format"`, `"bit_depth"`, `"camera"`,
#'   `"iso"`, `"exposure"`, `"aperture"`, `"focal_length"` and `"timestamp"`.
#'   Defaults to all of them. GPS is not a field, see `gps`.
#' @param gps A logical. Should the latitude and longitude be extracted? Defaults
#'   to `FALSE`, see the section on GPS.
#' @param columns A character string of the selected variable names. This
#'   field is a placeholder and will be populated once [recipes::prep()] is
#'   used.
#' @param keep_original_cols A logical to keep the original variables in the
#'   output. Defaults to `FALSE`.
#' @param skip A logical. Should the step be skipped when the recipe is baked
#'   by [recipes::bake()]?
#' @param id A character string that is unique to this step to identify it.
#' @return An updated version of `recipe` with the new step added to the
#'   sequence of any existing operations. When you [recipes::tidy()] this step,
#'   a tibble with columns `terms` (the image column), `value` (the field, such
#'   as `"width"`, or `"latitude"` and `"longitude"` for the GPS) and `id`.
#' @family image steps
#' @examples
#' library(recipes)
#'
#' tiles <- image_example_data("tiles")
#'
#' # A missing path gives missing metadata
#' tiles$path[2] <- NA
#'
#' rec <- recipe(label ~ path, data = tiles) |>
#'   step_image_read(path) |>
#'   step_image_metadata(
#'     path,
#'     fields = c("width", "height", "aspect_ratio", "file_size", "format")
#'   )
#'
#' prep(rec) |>
#'   bake(new_data = NULL)
#' @export
step_image_metadata <- function(
  recipe,
  ...,
  role = "predictor",
  trained = FALSE,
  fields = metadata_fields,
  gps = FALSE,
  columns = NULL,
  keep_original_cols = FALSE,
  skip = FALSE,
  id = rand_id("image_metadata")
) {
  add_step(
    recipe,
    step_image_metadata_new(
      terms = enquos(...),
      role = role,
      trained = trained,
      fields = fields,
      gps = gps,
      columns = columns,
      keep_original_cols = keep_original_cols,
      skip = skip,
      id = id
    )
  )
}

step_image_metadata_new <- function(
  terms,
  role,
  trained,
  fields,
  gps,
  columns,
  keep_original_cols,
  skip,
  id
) {
  step(
    subclass = "image_metadata",
    terms = terms,
    role = role,
    trained = trained,
    fields = fields,
    gps = gps,
    columns = columns,
    keep_original_cols = keep_original_cols,
    skip = skip,
    id = id
  )
}

# Fields ----------------------------------------------------------------------

file_fields <- c(
  "width",
  "height",
  "aspect_ratio",
  "file_size",
  "format",
  "bit_depth"
)
exif_fields <- c(
  "camera",
  "iso",
  "exposure",
  "aperture",
  "focal_length",
  "timestamp"
)
metadata_fields <- c(file_fields, exif_fields)
# The file fields that need the image to be decoded. The size is read from the
# file system.
decoded_fields <- setdiff(file_fields, "file_size")

# Matches `fields` against the fields, keeping at least one.
match_metadata_fields <- function(
  fields,
  arg = rlang::caller_arg(fields),
  call = rlang::caller_env()
) {
  if (length(fields) == 0L) {
    cli::cli_abort(
      "{.arg {arg}} must have at least one field, not an empty vector.",
      call = call
    )
  }
  # `arg_match()` needs a symbol, so `fields` is matched under its own name.
  fields <- rlang::arg_match(
    fields,
    values = metadata_fields,
    multiple = TRUE,
    error_arg = arg,
    error_call = call
  )
  unique(fields)
}

# The columns of a step, without the name of the image column.
metadata_features <- function(fields, gps) {
  c(fields, if (isTRUE(gps)) c("latitude", "longitude"))
}

# TRUE when the step needs any EXIF tag.
needs_exif <- function(fields, gps) {
  any(fields %in% exif_fields) || isTRUE(gps)
}

metadata_ptypes <- list(
  width = integer(),
  height = integer(),
  aspect_ratio = double(),
  file_size = double(),
  format = character(),
  bit_depth = integer(),
  camera = character(),
  iso = double(),
  exposure = double(),
  aperture = double(),
  focal_length = double(),
  timestamp = as.POSIXct(character(), tz = "UTC"),
  latitude = double(),
  longitude = double()
)

# prep() and bake() ------------------------------------------------------------

#' @export
prep.step_image_metadata <- function(x, training, info = NULL, ...) {
  col_names <- recipes_eval_select(x$terms, training, info)
  check_image_cols(training, col_names)
  fields <- match_metadata_fields(x$fields, arg = "fields")
  check_bool(x$gps, arg = "gps")
  step_image_metadata_new(
    terms = x$terms,
    role = x$role,
    trained = TRUE,
    fields = fields,
    gps = x$gps,
    columns = col_names,
    keep_original_cols = recipes::get_keep_original_cols(x),
    skip = x$skip,
    id = x$id
  )
}

#' @export
bake.step_image_metadata <- function(object, new_data, ...) {
  col_names <- object$columns
  check_new_data(col_names, object, new_data)
  for (col in col_names) {
    res <- metadata_columns(
      image_source_paths(new_data[[col]]),
      object$fields,
      object$gps
    )
    res <- recipes::check_name(
      res,
      new_data,
      object,
      newname = paste0(col, "_", names(res)),
      names = TRUE
    )
    new_data <- vctrs::vec_cbind(
      new_data,
      tibble::as_tibble(res),
      .name_repair = "minimal"
    )
  }
  recipes::remove_original_cols(new_data, object, col_names)
}

# The file each image came from, `NA` for a missing image and for pixels with
# no path.
image_source_paths <- function(x) {
  purrr::map_chr(vctrs::vec_data(x), \(el) {
    path <- if (is.character(el)) ref_path(el) else attr(el, "path")
    if (is.null(path) || length(path) != 1L || is.na(path)) {
      return(NA_character_)
    }
    as.character(path)
  })
}

# A list with one column per feature, one value per path.
metadata_columns <- function(paths, fields, gps) {
  n <- length(paths)
  found <- which(!is.na(paths) & file.exists(paths) & !dir.exists(paths))
  out <- purrr::map(
    metadata_ptypes[metadata_features(fields, gps)],
    \(ptype) vctrs::vec_init(ptype, n)
  )
  if ("file_size" %in% fields) {
    out$file_size[found] <- as.numeric(fs::file_size(paths[found]))
  }
  if (any(fields %in% decoded_fields) || needs_exif(fields, gps)) {
    for (i in found) {
      info <- tryCatch(
        read_metadata_file(paths[[i]], fields, gps),
        error = \(e) NULL
      )
      for (nm in intersect(names(info), names(out))) {
        out[[nm]][i] <- info[[nm]]
      }
    }
  }
  out
}

# File fields ------------------------------------------------------------------

# The fields of one file that need it to be read with magick. The image is
# decoded for the size, the format and the bit depth. For the EXIF fields only,
# a JPEG is read at the smallest scale, which is much faster. The EXIF tags are
# read before the orientation is applied.
read_metadata_file <- function(path, fields, gps) {
  decode <- any(fields %in% decoded_fields)
  img <- read_first_frame(
    path,
    defines = if (!decode) c("jpeg:size" = "1x1")
  )
  out <- list()
  if (needs_exif(fields, gps)) {
    out <- exif_values(exif_attributes(img), fields, gps)
  }
  if (decode) {
    img <- magick::image_orient(img)
    info <- magick::image_info(img)
    out <- c(
      out,
      list(
        width = as.integer(info$width),
        height = as.integer(info$height),
        aspect_ratio = info$width / info$height,
        format = as.character(info$format),
        bit_depth = if ("bit_depth" %in% fields) {
          file_bit_depth(img, info$width, info$height)
        }
      )
    )
  }
  out
}

# 8 or 16, in the same way as `decode_rgb_bytes()`.
file_bit_depth <- function(img, width, height) {
  img <- magick::image_convert(img, colorspace = "sRGB", type = "TrueColor")
  bytes <- magick::image_write(img, format = "rgb", depth = 16)
  if (length(bytes) == width * height * 3L) {
    return(8L)
  }
  first <- bytes[c(TRUE, FALSE)]
  second <- bytes[c(FALSE, TRUE)]
  if (identical(first, second)) 8L else 16L
}

# EXIF fields ------------------------------------------------------------------

# The EXIF tags of a magick image, a character vector named by the tag.
exif_attributes <- function(img) {
  attrs <- magick::image_attributes(img)
  attrs <- attrs[startsWith(attrs$property, "exif:"), , drop = FALSE]
  stats::setNames(attrs$value, sub("^exif:", "", attrs$property))
}

# The EXIF fields of one image, from its tags. Tags the image doesn't have give
# `NA`. The location is only taken with `gps = TRUE`.
exif_values <- function(tags, fields, gps) {
  tag <- function(...) {
    value <- trimws(tags[c(...)])
    value <- value[!is.na(value) & nzchar(value)]
    if (length(value) > 0L) unname(value[[1]]) else NA_character_
  }
  out <- list()
  if ("camera" %in% fields) {
    out$camera <- camera_name(tag("Make"), tag("Model"))
  }
  if ("iso" %in% fields) {
    out$iso <- exif_number(tag("PhotographicSensitivity", "ISOSpeedRatings"))
  }
  if ("exposure" %in% fields) {
    out$exposure <- exif_number(tag("ExposureTime"))
  }
  if ("aperture" %in% fields) {
    out$aperture <- exif_number(tag("FNumber"))
  }
  if ("focal_length" %in% fields) {
    out$focal_length <- exif_number(tag("FocalLength"))
  }
  if ("timestamp" %in% fields) {
    out$timestamp <- exif_timestamp(
      tag("DateTimeOriginal"),
      tag("DateTimeDigitized")
    )
  }
  if (isTRUE(gps)) {
    out$latitude <- exif_degrees(tag("GPSLatitude"), tag("GPSLatitudeRef"))
    out$longitude <- exif_degrees(tag("GPSLongitude"), tag("GPSLongitudeRef"))
  }
  out
}

# A number, or a rational such as "1/250". `NA` for anything else.
exif_number <- function(x) {
  if (is.na(x)) {
    return(NA_real_)
  }
  parts <- suppressWarnings(as.numeric(strsplit(trimws(x), "/", fixed = TRUE)[[
    1
  ]]))
  if (length(parts) == 1L) {
    return(parts)
  }
  if (length(parts) == 2L && !anyNA(parts) && parts[[2]] != 0) {
    return(parts[[1]] / parts[[2]])
  }
  NA_real_
}

# Degrees, minutes and seconds such as "40/1,30/1,0/1" as signed decimal
# degrees. South and west are negative. `NA` without a reference.
exif_degrees <- function(x, ref) {
  if (is.na(x) || is.na(ref) || !toupper(ref) %in% c("N", "S", "E", "W")) {
    return(NA_real_)
  }
  parts <- purrr::map_dbl(strsplit(x, ",", fixed = TRUE)[[1]], exif_number)
  if (length(parts) == 0L || length(parts) > 3L || anyNA(parts)) {
    return(NA_real_)
  }
  degrees <- sum(parts / c(1, 60, 3600)[seq_along(parts)])
  if (toupper(ref) %in% c("S", "W")) -degrees else degrees
}

# "Make Model", without repeating a make that the model starts with.
camera_name <- function(make, model) {
  make <- trimws(make)
  model <- trimws(model)
  make[!nzchar(make)] <- NA
  model[!nzchar(model)] <- NA
  both <- !is.na(make) & !is.na(model)
  repeated <- both & startsWith(tolower(model), tolower(make))
  ifelse(
    both & !repeated,
    paste(make, model),
    ifelse(!is.na(model), model, make)
  )
}

# EXIF times are local wall-clock times with no time zone, read as UTC. `x` is
# tried first, then `fallback`.
exif_timestamp <- function(x, fallback) {
  read <- function(v) {
    as.POSIXct(strptime(v, "%Y:%m:%d %H:%M:%S", tz = "UTC"), tz = "UTC")
  }
  out <- read(x)
  missing <- is.na(out)
  out[missing] <- read(fallback)[missing]
  out
}

# print() and tidy() -----------------------------------------------------------

#' @export
print.step_image_metadata <- function(
  x,
  width = max(20, options()$width - 35),
  ...
) {
  title <- "Reading image metadata "
  print_step(x$columns, x$terms, x$trained, title, width)
  invisible(x)
}

#' @rdname step_image_metadata
#' @param x A `step_image_metadata` object.
#' @export
tidy.step_image_metadata <- function(x, ...) {
  features <- metadata_features(match_metadata_fields(x$fields), x$gps)
  selected <- if (is_trained(x)) unname(x$columns) else sel2char(x$terms)
  res <- tibble::tibble(
    terms = rep(selected, each = length(features)),
    value = rep(features, times = length(selected))
  )
  res$id <- rep(x$id, nrow(res))
  res
}

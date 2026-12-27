# Normalization constants of named encoders, on the unit range. Anything that
# needs them, such as the embedding step later on, reads this table so the two
# cannot disagree.
norm_presets <- function() {
  list(
    imagenet = list(
      mean = c(0.485, 0.456, 0.406),
      sd = c(0.229, 0.224, 0.225)
    ),
    clip = list(
      mean = c(0.48145466, 0.4578275, 0.40821073),
      sd = c(0.26862954, 0.26130258, 0.27577711)
    )
  )
}

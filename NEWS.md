# imagerecipes (development version)

* Added `image_contract()` and `check_image_contract()`. A step now records the contract of each image column when it is prepped (channels, bit depth and optionally size), and baking coerces new images to it instead of erroring: grayscale is replicated to color, color is converted to grayscale, alpha is composited onto a background, and depth is rescaled. Steps have a `background` argument for the color alpha is composited onto (white by default), and `options(imagerecipes.contract = "warn")` gives a warning about coercion. Images that can't be coerced error with class `imagerecipes_contract_mismatch` (#5).

* Grayscale files are now decoded to one channel instead of three, and an alpha channel is composited onto the background instead of dropped (#5).

# Generates the figures used in the README and the articles. Figures are saved
# to man/figures/ so the package code never has to build them. Run from the
# package root with `source("data-raw/figures.R")`.

devtools::load_all()

dir.create("man/figures", showWarnings = FALSE, recursive = TRUE)

# Add one section per figure, for example:
#
# png("man/figures/step-image-resize.png", width = 800, height = 400)
# ...
# dev.off()

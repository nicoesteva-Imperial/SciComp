# Part 1: final two-panel figure (panel a and panel b side by side, one PDF)
#
# Uses the saved data only, so no simulations are rerun and no HPC is needed:
#   results/part1_panel_a.rda          made by code/part1_panel_a.R
#   results/part1_panel_b_summary.rda  made by code/part1_panel_b.R
#
# Run (from any directory):  Rscript code/part1_figure.R
# Output:  results/part1_figure.pdf

# Go to the project root (the folder above code/), so the relative paths below
# work from any directory, whether this file is sourced or run with Rscript.
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

source("code/part1_plot_functions.R")

load("results/part1_panel_a.rda")           # panel_a, size_colours, simulation_length, ...
load("results/part1_panel_b_summary.rda")   # panel_b

pdf("results/part1_figure.pdf", width = 11, height = 4.8)
par(mfrow = c(1, 2), mar = c(4.5, 4.8, 3.5, 1))   # 1 row, 2 plots; room for titles + a/b labels

plot_panel_a(panel_a, size_colours, simulation_length)
panel_label("a")

plot_panel_b(panel_b)
panel_label("b")

dev.off()
cat("Saved results/part1_figure.pdf\n")

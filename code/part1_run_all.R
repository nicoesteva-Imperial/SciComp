# Part 1: rebuild everything on the LAPTOP with one command
#
# Run with:   Rscript code/part1_run_all.R
#   or in R:  source("<path to>/code/part1_run_all.R")
# It can be started from any directory: it moves to the project root itself.
#
# Needs the HPC results already in results/part1_hpc/ (see code/part1_submit.sh).
# Steps, in order (each script runs in a fresh R session and must succeed):
#   1. part1_panel_a.R   panel a simulations      -> results/part1_panel_a.rda
#   2. part1_panel_b.R   pool the 20 HPC files    -> results/part1_panel_b_summary.rda
#   3. part1_figure.R    draw the final figure    -> results/part1_figure.pdf

# Go to the project root (the folder above code/), so the relative paths below
# work from any directory, whether this file is sourced or run with Rscript.
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

cat("Working directory:", getwd(), "\n")

hpc_dir       <- "results/part1_hpc"
expected_jobs <- 20

# check the HPC output first, so a missing file gives a clear message
hpc_files <- list.files(hpc_dir, pattern = "^part1_hpc_[0-9]+\\.rda$")
if (length(hpc_files) != expected_jobs) {
  stop("Found ", length(hpc_files), " HPC result files in ", hpc_dir,
       ", expected ", expected_jobs, ".\n",
       "Run the HPC jobs first (bash code/part1_submit.sh on the HPC), then git pull.")
}

steps <- c("code/part1_panel_a.R", "code/part1_panel_b.R", "code/part1_figure.R")
for (script in steps) {
  cat("\n=== Running", script, "===\n")
  status <- system2("Rscript", script)
  if (status != 0) stop(script, " failed (exit status ", status, "); stopping.")
}

cat("\nPart 1 rebuilt. Final figure: results/part1_figure.pdf\n")

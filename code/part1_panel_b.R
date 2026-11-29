# Part 1, panel b: probability of extinction vs initial population size
#
# Reads the RDA files written by the HPC jobs (code/part1_hpc.R), pools all
# simulations, and computes P(extinction after 120 steps) for each initial size.
#
# Run locally from any directory, after copying the HPC results back:
#     Rscript code/part1_panel_b.R
# To test on the local test files instead:
#     Rscript code/part1_panel_b.R sandbox/part1_hpc_test
#
# Outputs:
#   results/part1_panel_b_summary.rda  (test run: in the test folder) the 4 data points (+ confidence intervals);
#                                      small, so the figure can be remade without the HPC
#   results/part1_panel_b.pdf          preview plot of panel b on its own

# Go to the project root (the folder above code/), so the relative paths below
# work from any directory, whether this file is sourced or run with Rscript.
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})


# ---------------------------------------------------------------------------
# Settings
# ---------------------------------------------------------------------------
args          <- commandArgs(trailingOnly = TRUE)
input_dir     <- if (length(args) > 0) args[1] else "results/part1_hpc"
# real run -> results/ ; test run -> next to the test files, so test output is
# never mistaken for the real HPC results
output_dir    <- if (length(args) > 0) input_dir else "results"
expected_jobs <- 20   # from the brief; a warning is given if files are missing


# ---------------------------------------------------------------------------
# Read and pool all job files
# ---------------------------------------------------------------------------
files <- list.files(input_dir, pattern = "^part1_hpc_[0-9]+\\.rda$", full.names = TRUE)
if (length(files) == 0) stop("No part1_hpc_<i>.rda files found in ", input_dir)
if (length(files) != expected_jobs) {
  warning("Found ", length(files), " job files, expected ", expected_jobs)
}

all_extinct <- NULL   # will become: rows = initial sizes, columns = ALL simulations
seeds_used  <- c()
for (f in files) {
  job <- new.env()           # load into its own environment, so files can't
  load(f, envir = job)       # overwrite each other's (or this script's) variables
  all_extinct <- cbind(all_extinct, job$extinct)
  seeds_used  <- c(seeds_used, job$seed)
}
if (anyDuplicated(seeds_used)) stop("Two job files used the same seed: ", seeds_used)

initial_sizes <- as.numeric(rownames(all_extinct))


# ---------------------------------------------------------------------------
# P(extinction) and 95% confidence interval for each initial size
# ---------------------------------------------------------------------------
# Each simulation is a yes/no outcome, so the number extinct is binomial.
# binom.test() gives the exact (Clopper-Pearson) 95% CI for the proportion,
# which still works when 0 runs went extinct (CI = 0 to a small upper value).
n_runs    <- ncol(all_extinct)
n_extinct <- rowSums(all_extinct)
ci        <- sapply(n_extinct, function(x) binom.test(x, n_runs)$conf.int)

panel_b <- data.frame(initial_size = initial_sizes,
                      n_runs       = n_runs,
                      n_extinct    = n_extinct,
                      p_extinct    = n_extinct / n_runs,
                      ci_lower     = ci[1, ],
                      ci_upper     = ci[2, ],
                      row.names    = NULL)
print(panel_b)

dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)
save(panel_b, seeds_used, file = file.path(output_dir, "part1_panel_b_summary.rda"))


# ---------------------------------------------------------------------------
# Plot preview of panel b on its own (plot function shared with part1_figure.R)
# ---------------------------------------------------------------------------
source("code/part1_plot_functions.R")

pdf(file.path(output_dir, "part1_panel_b.pdf"), width = 7, height = 5)
plot_panel_b(panel_b)
dev.off()

cat("Panel b: saved part1_panel_b_summary.rda and part1_panel_b.pdf in", output_dir, "\n")

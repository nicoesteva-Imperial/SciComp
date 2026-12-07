# Part 3 main runs: ONE cluster job (design notes section 11, 07/12)
#
# Each HPC array job runs this script once. Job j (PBS_ARRAY_INDEX, 1..20) runs
# rows j, j + 20, j + 40, ... of the run table (code/part3_design.R): about 58
# runs, about 1.5 h. Each run is saved to its own file straight away, and a run
# whose file already exists is SKIPPED, so a job that hits its walltime can simply
# be resubmitted and only finishes the missing runs.
#
# On the cluster:  code/part3_hpc.sh (array) or code/part3_hpc_test.sh (1 test job)
#   -> results/part3_runs/run_XXXX.rda
# Local test:      Rscript code/part3_hpc.R      (no PBS_ARRAY_INDEX / JOB_INDEX set)
#   -> job 1, only its first 2 runs, saved to sandbox/part3_hpc_test/, so test
#      output never mixes with the real results.
# Environment variables:
#   PBS_ARRAY_INDEX  job number, set by PBS for array jobs
#   JOB_INDEX        job number for a single (non-array) job, e.g. the test job
#   RUN_LIMIT        run at most this many runs (test job: 2)

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

job_start <- proc.time()[["elapsed"]]
source("code/part3_model.R")
source("code/part3_design.R")


# ---------------------------------------------------------------------------
# Job number, output folder, which runs
# ---------------------------------------------------------------------------
job_index <- as.numeric(Sys.getenv("PBS_ARRAY_INDEX"))
if (is.na(job_index)) job_index <- as.numeric(Sys.getenv("JOB_INDEX"))
run_limit <- as.numeric(Sys.getenv("RUN_LIMIT"))

if (is.na(job_index)) {
  job_index  <- 1
  run_limit  <- 2
  output_dir <- "sandbox/part3_hpc_test"
  cat("No PBS_ARRAY_INDEX / JOB_INDEX: LOCAL TEST, job 1, first 2 runs\n")
} else {
  output_dir <- "results/part3_runs"
}
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)

run_table <- make_run_table()
my_runs   <- job_runs(job_index, nrow(run_table), n_jobs)
if (!is.na(run_limit)) my_runs <- head(my_runs, run_limit)
cat(sprintf("Job %d: %d runs (%s ...) -> %s\n", job_index, length(my_runs),
            paste(head(my_runs, 4), collapse = ", "), output_dir))


# ---------------------------------------------------------------------------
# Runs
# ---------------------------------------------------------------------------
for (id in my_runs) {
  file <- run_file(output_dir, id)
  if (file.exists(file)) { cat(sprintf("run %4d: already done, skipped\n", id)); next }
  row <- run_table[id, ]
  res <- tryCatch(run_one(run_settings(row), seed = row$seed, verbose = FALSE),
                  error = function(e) list(error = conditionMessage(e)))
  # save what the analysis needs (records = every generation; thinned by the combine step)
  result <- list(run = row, error = res$error, burn_in = res$burn_in, records = res$records,
                 steps = res$steps, species = res$species, pool = res$pool,
                 seconds = res$seconds)
  save(result, file = file)
  if (is.null(res$error)) {
    cat(sprintf("run %4d: %-9s mu = %d m = %.2f k = %3d rep %2d | B = %5d | %3d -> %3d species | %.0f s\n",
                id, row$scenario, row$mu, row$m, row$k, row$replicate, res$burn_in,
                res$steps$richness_before[1], tail(res$records$richness, 1), res$seconds[["total"]]))
  } else {
    cat(sprintf("run %4d: FAILED (%s)\n", id, res$error))
  }
}
cat(sprintf("Job %d finished: %d runs in %.0f min\n", job_index, length(my_runs),
            (proc.time()[["elapsed"]] - job_start) / 60))

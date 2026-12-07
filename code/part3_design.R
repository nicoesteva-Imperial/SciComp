# Part 3 main runs: the run table (design notes section 11, 07/12)
#
# Defines the table of all 1,170 runs and how they are split between the 20 HPC
# array jobs. Runs nothing: sourced by code/part3_hpc.R, code/part3_combine.R
# and code/test_part3.R.
#
#   Block 1  main            m = 0.03, k = 100   3 scenarios x 3 patterns x 50 replicates = 450
#   Block 2  sensitivity m   m = 0.01, k = 100   3 x 3 x 20 = 180
#   Block 3  sensitivity m   m = 0.1,  k = 100   3 x 3 x 20 = 180
#   Block 4  sensitivity k   m = 0.03, k = 20    3 x 3 x 20 = 180
#   Block 5  sensitivity k   m = 0.03, k = 500   3 x 3 x 20 = 180
#
# Seeds: seed = 1000 x block + replicate, the SAME for SD, DD narrow and DD wide
# (and for every pattern) within a block and replicate. The pool abundances are
# drawn first in each run, so paired runs share their pool (paired comparison).

n_jobs <- 20    # HPC array jobs (code/part3_hpc.sh: #PBS -J 1-20)

# Settings that define each dispersal scenario (everything else = default_settings)
scenario_settings <- list(SD        = list(dispersal = "SD"),
                          DD_narrow = list(dispersal = "DD", lambda_range = c(0.6, 1.0)),
                          DD_wide   = list(dispersal = "DD", lambda_range = c(0.2, 1.4)))

# The run table.
# Output: data frame, one row per run: run_id, block, block_name, scenario, mu, m,
#         k, replicate, seed
make_run_table <- function() {
  blocks <- data.frame(block      = 1:5,
                       block_name = c("main", "m_0.01", "m_0.1", "k_20", "k_500"),
                       m          = c(0.03, 0.01, 0.1, 0.03, 0.03),
                       k          = c(100, 100, 100, 20, 500),
                       replicates = c(50, 20, 20, 20, 20))
  tab <- do.call(rbind, lapply(seq_len(nrow(blocks)), function(b) {
    g <- expand.grid(scenario = names(scenario_settings), mu = c(1, 3, 5),
                     replicate = seq_len(blocks$replicates[b]), stringsAsFactors = FALSE)
    data.frame(block = blocks$block[b], block_name = blocks$block_name[b],
               scenario = g$scenario, mu = g$mu, m = blocks$m[b], k = blocks$k[b],
               replicate = g$replicate, seed = 1000 * blocks$block[b] + g$replicate)
  }))
  tab <- cbind(run_id = seq_len(nrow(tab)), tab)
  rownames(tab) <- NULL
  tab
}

# Which runs job j does: rows j, j + n_jobs, j + 2 n_jobs, ... (every job gets a
# similar mix of short and long runs, about 3 h of work each).
job_runs <- function(j, n_runs, n_jobs = 20) seq(j, n_runs, by = n_jobs)

# The full settings list for one row of the run table.
run_settings <- function(row) {
  c(scenario_settings[[row$scenario]], list(mu = row$mu, m = row$m, k = row$k))
}

# File name for one run's result.
run_file <- function(dir, run_id) file.path(dir, sprintf("run_%04d.rda", run_id))

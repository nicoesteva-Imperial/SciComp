# Part 3 pilot (design 6g): fix the burn-in and justify k before the main HPC runs
#
# One call runs ONE pilot row (a row of the table below), chosen by
#   - the HPC array index (PBS_ARRAY_INDEX), when run by code/part3_pilot.sh, or
#   - a command-line number, locally:  Rscript code/part3_pilot.R 3
# The row number is also the seed. Output: results/part3_pilot/pilot_<row>.rda
#
# Rows 1-12  BURN-IN CHECK (design Q5): run until the start is forgotten (label
#            rule, generation B), then 500 more generations, recording richness
#            and mean lambda every generation. Passes if all starts reach the same
#            richness and mean lambda, and both stay flat after B.
#              SD: de Jager start, maximum start
#              DD: de Jager start (lambda uniform), maximum start, de Jager start
#                  with lambda bunched near 0.1 ("low") or near 0.9 ("high")
#            x 2 replicates
# Rows 13-20 CHOOSE k (design Q4.2): burn-in, then 1,000 generations of intact
#            habitat (baseline), ONE 5% loss step, then 1,000 generations, to see
#            how fast the extinction debt is paid. SD/DD x mu = 1, 5 x 2 replicates.
#
# Timings measured 03/12 (laptop): 0.06 s per generation (SD), 0.11 s (DD) with
# intact habitat. The burn-in length is the unknown the pilot measures.

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

source("code/part3_model.R")


# ---------------------------------------------------------------------------
# The pilot table: one row = one run
# ---------------------------------------------------------------------------
burn_rows <- data.frame(
  check       = "burn_in",
  dispersal   = rep(c("SD", "SD", "DD", "DD", "DD", "DD"), times = 2),
  start       = rep(c("dejager", "max", "dejager", "max", "dejager", "dejager"), times = 2),
  lambda_init = rep(c("uniform", "uniform", "uniform", "uniform", "low", "high"), times = 2),
  mu = NA, replicate = rep(1:2, each = 6))
k_rows <- data.frame(
  check = "choose_k", dispersal = rep(c("SD", "DD"), times = 4), start = "dejager",
  lambda_init = "uniform", mu = rep(c(1, 1, 5, 5), times = 2), replicate = rep(1:2, each = 4))
pilot_table <- rbind(burn_rows, k_rows)
pilot_table$row <- seq_len(nrow(pilot_table))

extra_after_burn_in <- 500    # burn-in check: generations recorded after B
k_window            <- 1000   # choose-k check: generations before and after the one loss step


# ---------------------------------------------------------------------------
# Which row: HPC array index, else the command-line number
# ---------------------------------------------------------------------------
row <- as.numeric(Sys.getenv("PBS_ARRAY_INDEX"))
if (is.na(row)) row <- suppressWarnings(as.numeric(commandArgs(trailingOnly = TRUE)[1]))
if (is.na(row) || row < 1 || row > nrow(pilot_table)) {
  print(pilot_table)
  stop("Give a pilot row number 1-", nrow(pilot_table), ", e.g.  Rscript code/part3_pilot.R 3")
}
p <- pilot_table[row, ]
out_dir <- "results/part3_pilot"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
cat(sprintf("Pilot row %d: %s check, %s, start = %s, lambda_init = %s, mu = %s, replicate %d\n",
            row, p$check, p$dispersal, p$start, p$lambda_init, p$mu, p$replicate))


# ---------------------------------------------------------------------------
# Run it
# ---------------------------------------------------------------------------
s <- modifyList(default_settings, list(dispersal = p$dispersal, start = p$start,
                                       lambda_init = p$lambda_init))
if (!is.na(p$mu)) s$mu <- p$mu
check_settings(s)
set.seed(row)
t0 <- proc.time()[["elapsed"]]
offsets      <- make_offsets(s$half_width)
target_table <- make_target_table(s$n_side, offsets)

bi <- run_burn_in(init_landscape(s), s, offsets, target_table)
cat(sprintf("Burn-in: start forgotten at generation B = %d (%.0f s)\n",
            bi$burn_in, proc.time()[["elapsed"]] - t0))

if (p$check == "burn_in") {
  more   <- run_generations(bi$state, s, offsets, target_table, extra_after_burn_in,
                            bi$burn_in, "after_B")
  result <- list(pilot = p, settings = s, burn_in = bi$burn_in,
                 records = rbind(bi$records, more$records))
} else {
  # one loss step: k_window generations of baseline, the step, k_window generations after
  s1 <- modifyList(s, list(n_steps = 1, k = k_window))
  n_lost <- loss_schedule(s1$n_side^2, s1$step_pct, 1)
  lp <- run_loss_phase(bi$state, bi$burn_in, s1, offsets, target_table,
                       loss_order(s1$n_side, s1$mu, n_lost))
  result <- list(pilot = p, settings = s1, burn_in = bi$burn_in,
                 records = rbind(bi$records, lp$records), steps = lp$steps, species = lp$species)
}

result$seconds <- proc.time()[["elapsed"]] - t0
file <- sprintf("%s/pilot_%02d.rda", out_dir, row)
save(result, file = file)
cat(sprintf("Finished in %.0f s. Saved %s\n", result$seconds, file))

# Part 3 pilot step 2 (design notes section 10, 07/12): check the burn-in and choose k
#
# One call runs ONE pilot row (a row of the table below), chosen by
#   - the HPC array index (PBS_ARRAY_INDEX), if run as an HPC job, or
#   - a command-line number, locally:  Rscript code/part3_pilot.R 3
# The row number is also the seed. Output: results/part3_pilot2/pilot_<row>.rda
# Run every row locally (11 at a time, laptop kept awake), from the project root:
#   seq 1 90 | systemd-inhibit --what=sleep xargs -P 11 -I{} Rscript code/part3_pilot.R {}
#
# Rows 1-60  PART A, BURN-IN: does the community after B depend on the start?
#            Burn-in until the start is forgotten (label rule, generation B), then
#            1,000 more generations in intact habitat, recording richness, species
#            per cell and mean lambda every generation, and the top species' share
#            at B and at B + 1,000.
#              SD:               de Jager start; max start (every tree its own species)
#              DD narrow / wide: de Jager start with start lambda "mean" (0.8, the
#                                default), "uniform", "low", "high"; max start
#            x 5 replicates. A burn-in that doesn't finish within max_gen is saved
#            (with what is left of the start), not crashed.
# Rows 61-90 PART B, CHOOSE k: how fast is the extinction debt paid after a step?
#            Burn-in, then the full 19-step schedule with k = 1,000 instead of 100,
#            so each step has a long window. SD / DD narrow / DD wide x mu = 1, 5
#            x 5 replicates.
#
# Timings (07/12, laptop): about 1.5 min per run with k = 100, so about 10 min
# per Part B run.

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
dd_starts <- data.frame(start       = c("dejager", "dejager", "dejager", "dejager", "max"),
                        lambda_init = c("mean", "uniform", "low", "high", "mean"))
burn_rows <- rbind(
  data.frame(scenario = "SD", start = c("dejager", "max"), lambda_init = "mean"),
  cbind(scenario = "DD_narrow", dd_starts),
  cbind(scenario = "DD_wide", dd_starts))
burn_rows <- cbind(check = "burn_in", burn_rows[rep(seq_len(nrow(burn_rows)), times = 5), ],
                   mu = NA, replicate = rep(1:5, each = nrow(burn_rows)))
k_rows <- expand.grid(scenario = c("SD", "DD_narrow", "DD_wide"), mu = c(1, 5), replicate = 1:5,
                      stringsAsFactors = FALSE)
k_rows <- data.frame(check = "choose_k", scenario = k_rows$scenario, start = "dejager",
                     lambda_init = "mean", mu = k_rows$mu, replicate = k_rows$replicate)
pilot_table <- rbind(burn_rows, k_rows)
rownames(pilot_table) <- NULL
pilot_table$row <- seq_len(nrow(pilot_table))

extra_after_burn_in <- 1000   # Part A: generations recorded after B
k_long              <- 1000   # Part B: generations between steps

# Settings for each scenario
scenario_settings <- list(SD        = list(dispersal = "SD"),
                          DD_narrow = list(dispersal = "DD", lambda_range = c(0.6, 1.0)),
                          DD_wide   = list(dispersal = "DD", lambda_range = c(0.2, 1.4)))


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
out_dir <- "results/part3_pilot2"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)
cat(sprintf("Pilot row %d: %s check, %s, start = %s, lambda_init = %s, mu = %s, replicate %d\n",
            row, p$check, p$scenario, p$start, p$lambda_init, p$mu, p$replicate))


# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------

# Share of trees held by the most common species, and its lambda.
top_species <- function(state) {
  sp <- species_snapshot(state)
  i  <- which.max(sp$n_trees)
  c(share = sp$n_trees[i] / sum(sp$n_trees), lambda = sp$lambda[i])
}

# Burn-in that returns the state even if the start is NOT forgotten within max_gen
# (run_burn_in() stops with an error then). Same rule and records as run_burn_in().
burn_in_or_fail <- function(state, s, offsets, target_table) {
  rec <- vector("list", 1000)
  rec[[1]] <- record_row(state, 0, "burn_in", s$n_side^2)
  g <- 0
  while (!start_forgotten(state) && g < s$max_gen) {
    state <- birth_generation(state, s$m, offsets, target_table, s$dispersal, s$lambda_sd)
    g <- g + 1
    if (g + 1 > length(rec)) rec <- c(rec, vector("list", 1000))
    rec[[g + 1]] <- record_row(state, g, "burn_in", s$n_side^2)
  }
  list(state = state, burn_in = if (start_forgotten(state)) g else NA,
       records = do.call(rbind, rec[seq_len(g + 1)]))
}


# ---------------------------------------------------------------------------
# Run it
# ---------------------------------------------------------------------------
s <- modifyList(default_settings, c(scenario_settings[[p$scenario]],
                                    list(start = p$start, lambda_init = p$lambda_init)))
if (!is.na(p$mu)) s$mu <- p$mu
check_settings(s)
set.seed(row)
t0 <- proc.time()[["elapsed"]]
offsets      <- make_offsets(s$half_width)
target_table <- make_target_table(s$n_side, offsets)

bi <- burn_in_or_fail(init_landscape(s), s, offsets, target_table)
result <- list(pilot = p, settings = s, burn_in = bi$burn_in, pool = bi$state$pool)

if (is.na(bi$burn_in)) {
  # failed: record what is left of the start
  lab  <- as.vector(bi$state$trees)
  left <- lab[lab < bi$state$first_new_label]
  tab  <- sort(table(left), decreasing = TRUE)
  result$records <- bi$records
  result$failure <- data.frame(start_trees_left = length(left), start_share = length(left) / length(lab),
                               start_species_left = length(tab),
                               top_start_lambda = bi$state$lambda_of[as.integer(names(tab)[1])])
  cat(sprintf("Burn-in FAILED: start not forgotten within %d generations (%d start trees left)\n",
              s$max_gen, length(left)))
} else {
  cat(sprintf("Burn-in: start forgotten at generation B = %d (%.0f s)\n",
              bi$burn_in, proc.time()[["elapsed"]] - t0))
  result$top_at_B <- top_species(bi$state)
  if (p$check == "burn_in") {
    more <- run_generations(bi$state, s, offsets, target_table, extra_after_burn_in,
                            bi$burn_in, "after_B")
    result$records    <- rbind(bi$records, more$records)
    result$top_at_end <- top_species(more$state)
  } else {
    s_k <- modifyList(s, list(k = k_long))
    n_lost <- max(loss_schedule(s_k$n_side^2, s_k$step_pct, s_k$n_steps))
    lp <- run_loss_phase(bi$state, bi$burn_in, s_k, offsets, target_table,
                         loss_order(s_k$n_side, s_k$mu, n_lost))
    result$settings <- s_k
    result$records  <- rbind(bi$records, lp$records)
    result$steps    <- lp$steps
    result$species  <- lp$species
  }
}

result$seconds <- proc.time()[["elapsed"]] - t0
file <- sprintf("%s/pilot_%02d.rda", out_dir, row)
save(result, file = file)
cat(sprintf("Finished in %.0f s. Saved %s\n", result$seconds, file))

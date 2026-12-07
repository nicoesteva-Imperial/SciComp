# Part 3 main runs: COMBINE step (design notes section 11, 07/12)
#
# Pools the per-run files (from code/part3_hpc.R) into ONE summary file that is
# small enough to commit. Run by code/part3_combine.sh on the HPC after all array
# jobs succeed, or locally:
#   Rscript code/part3_combine.R                              # results/part3_runs -> results/part3_summary.rda
#   Rscript code/part3_combine.R sandbox/part3_hpc_test       # local test -> sandbox/part3_hpc_test/part3_summary.rda
#
# Saves (each a data frame; run_id links them to the run table):
#   runs          one row per run: settings, seed, B, richness before loss, top
#                 species' share and mean lambda at B, seconds, error (if failed)
#   steps         every loss step: richness just before, right after and k later
#   lambda_steps  mean lambda just before and right after every step, and at the end
#   species       every species alive at B: lambda, pool abundance, trees and cells
#                 at B, first absence (extinct_gen) and present at the end
#   trace         richness, species per cell and mean lambda every 10 generations
#   missing       run_ids with no result file

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})
source("code/part3_design.R")

args     <- commandArgs(trailingOnly = TRUE)
in_dir   <- if (length(args) >= 1) args[1] else "results/part3_runs"
out_file <- if (in_dir == "results/part3_runs") "results/part3_summary.rda" else file.path(in_dir, "part3_summary.rda")

run_table <- make_run_table()
files     <- run_file(in_dir, run_table$run_id)
have      <- file.exists(files)
missing   <- run_table$run_id[!have]
cat(sprintf("%d of %d run files found in %s (%d missing)\n", sum(have), nrow(run_table), in_dir, length(missing)))
if (sum(have) == 0) stop("No run files found.")

runs <- list(); steps <- list(); lambda_steps <- list(); species <- list(); trace <- list()
for (f in files[have]) {
  load(f)                                   # -> result
  r  <- result$run
  id <- r$run_id
  if (!is.null(result$error)) {
    runs[[length(runs) + 1]] <- cbind(r, B = NA, richness_B = NA, top_share_B = NA, mean_lambda_B = NA,
                                      seconds = NA, error = result$error)
    next
  }
  rec <- result$records
  B   <- result$burn_in
  at_B <- rec[rec$generation == B, ]
  sp  <- result$species
  runs[[length(runs) + 1]] <- cbind(r, B = B, richness_B = at_B$richness,
                                    top_share_B = max(sp$n_trees) / sum(sp$n_trees),
                                    mean_lambda_B = at_B$mean_lambda,
                                    seconds = result$seconds[["total"]], error = NA)
  steps[[length(steps) + 1]] <- cbind(run_id = id, result$steps)
  g_step <- result$steps$generation
  lam_at <- setNames(rec$mean_lambda, rec$generation)
  lambda_steps[[length(lambda_steps) + 1]] <- data.frame(
    run_id = id, step = c(result$steps$step, NA),
    pct_lost = c(result$steps$pct_lost, max(result$steps$pct_lost)),
    when = c(rep("step", nrow(result$steps)), "end"),
    mean_lambda_before = c(lam_at[as.character(g_step - 1)], NA),
    mean_lambda_after  = c(lam_at[as.character(g_step)], tail(rec$mean_lambda, 1)))
  species[[length(species) + 1]] <- cbind(run_id = id, sp)
  keep <- (rec$generation - B) %% 10 == 0
  trace[[length(trace) + 1]] <- cbind(run_id = id, rec[keep, c("generation", "phase", "pct_lost", "richness",
                                                              "cell_richness", "mean_lambda")],
                                      gen_from_B = rec$generation[keep] - B)
}
runs         <- do.call(rbind, runs)
steps        <- do.call(rbind, steps)
lambda_steps <- do.call(rbind, lambda_steps)
species      <- do.call(rbind, species)
trace        <- do.call(rbind, trace)
rownames(runs) <- rownames(steps) <- rownames(lambda_steps) <- rownames(species) <- rownames(trace) <- NULL

failed <- runs$run_id[!is.na(runs$error)]
save(runs, steps, lambda_steps, species, trace, missing, failed, run_table, file = out_file)
cat(sprintf("Failed runs: %d %s\n", length(failed), if (length(failed)) paste(failed, collapse = ", ") else ""))
cat(sprintf("Saved %s (%.1f MB): %d runs, %d steps, %d species, %d trace rows\n", out_file,
            file.size(out_file) / 1e6, nrow(runs), nrow(steps), nrow(species), nrow(trace)))

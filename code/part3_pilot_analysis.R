# Part 3 pilot step 2: analysis (design notes section 10)
#
# Reads results/part3_pilot2/pilot_XX.rda (from code/part3_pilot.R), prints two
# tables and draws notes/images/part3_pilot2.png:
#   Part A (rows 1-60): does the community after B depend on the start?
#   Part B (rows 61-90): how fast is the extinction debt paid after a loss step?
# Run from anywhere:  Rscript code/part3_pilot_analysis.R

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

files <- sprintf("results/part3_pilot2/pilot_%02d.rda", 1:90)
missing <- files[!file.exists(files)]
if (length(missing) > 0) cat("Missing:", basename(missing), "\n")
load_one <- function(f) { load(f); result }
runs <- lapply(files[file.exists(files)], load_one)
check <- sapply(runs, function(r) r$pilot$check)


# ---------------------------------------------------------------------------
# Part A: burn-in and start independence
# ---------------------------------------------------------------------------
# For each run: B, and the mean richness / mean lambda over B..B+500 (early) and
# B+500..B+1000 (late), and the top species' share at B and at B+1000.
part_a <- do.call(rbind, lapply(runs[check == "burn_in"], function(r) {
  p <- r$pilot
  start_label <- if (p$start == "max") "max" else paste0("dejager_", p$lambda_init)
  base <- data.frame(row = p$row, scenario = p$scenario, start = start_label, replicate = p$replicate,
                     B = r$burn_in)
  if (is.na(r$burn_in)) {
    return(cbind(base, rich_early = NA, rich_late = NA, lam_early = NA, lam_late = NA,
                 top_B = NA, top_end = NA, top_end_lambda = NA,
                 start_left = round(100 * r$failure$start_share, 1)))
  }
  rec <- r$records; g <- rec$generation - r$burn_in
  early <- g >= 0 & g < 500; late <- g >= 500 & g <= 1000
  cbind(base, rich_early = mean(rec$richness[early]), rich_late = mean(rec$richness[late]),
        lam_early = mean(rec$mean_lambda[early]), lam_late = mean(rec$mean_lambda[late]),
        top_B = r$top_at_B[["share"]], top_end = r$top_at_end[["share"]],
        top_end_lambda = r$top_at_end[["lambda"]], start_left = 0)
}))

se <- function(x) sd(x, na.rm = TRUE) / sqrt(sum(!is.na(x)))
summ_a <- do.call(rbind, lapply(split(part_a, list(part_a$scenario, part_a$start), drop = TRUE), function(d) {
  data.frame(scenario = d$scenario[1], start = d$start[1], finished = sum(!is.na(d$B)), of = nrow(d),
             B_median = median(d$B, na.rm = TRUE), B_max = suppressWarnings(max(d$B, na.rm = TRUE)),
             rich_late = mean(d$rich_late, na.rm = TRUE), rich_se = se(d$rich_late),
             lam_late = mean(d$lam_late, na.rm = TRUE), lam_se = se(d$lam_late),
             trend_rich = mean(d$rich_late - d$rich_early, na.rm = TRUE),
             trend_lam = mean(d$lam_late - d$lam_early, na.rm = TRUE),
             top_end = mean(d$top_end, na.rm = TRUE))
}))
summ_a <- summ_a[order(summ_a$scenario, summ_a$start), ]
cat("\n=== PART A: community after B, by start (late = generations B+500 .. B+1000) ===\n")
print(format(summ_a, digits = 3), row.names = FALSE)

# Pass check per scenario: the largest difference between start types (that finished
# in at least 3 replicates) against 2 x the typical standard error.
cat("\nStart-independence check (largest difference between starts vs 2 x mean SE):\n")
for (sc in unique(summ_a$scenario)) {
  d <- summ_a[summ_a$scenario == sc & summ_a$finished >= 3, ]
  cat(sprintf("  %-10s richness: diff %.1f vs 2SE %.1f | mean lambda: diff %.3f vs 2SE %.3f | %d start types\n",
              sc, diff(range(d$rich_late)), 2 * mean(d$rich_se), diff(range(d$lam_late)), 2 * mean(d$lam_se), nrow(d)))
}


# ---------------------------------------------------------------------------
# Part B: how fast is the extinction debt paid?
# ---------------------------------------------------------------------------
# For each step: R(t) = richness t generations after the step (t = 0 is right after
# it), the plateau P = mean R over t = 500..1000, the debt D = R(0) - P.
t_grid <- 0:1000
part_b_curves <- do.call(rbind, lapply(runs[check == "choose_k"], function(r) {
  if (is.na(r$burn_in)) return(NULL)
  rec <- r$records
  rich_at <- setNames(rec$richness, rec$generation)
  do.call(rbind, lapply(seq_len(nrow(r$steps)), function(i) {
    g0 <- r$steps$generation[i]
    R  <- rich_at[as.character(g0 + t_grid)]
    data.frame(row = r$pilot$row, scenario = r$pilot$scenario, mu = r$pilot$mu,
               replicate = r$pilot$replicate, step = i, pct_lost = r$steps$pct_lost[i],
               t = t_grid, drop = R[1] - R, debt = R[1] - mean(R[t_grid >= 500]))
  }))
}))
part_b_curves$level <- cut(part_b_curves$pct_lost, c(0, 30, 60, 100),
                           labels = c("low (5-30%)", "middle (35-60%)", "high (65-95%)"))

# Share paid by t = (mean drop by t) / (mean debt), pooled over steps and replicates
# (a ratio of means, robust when single-step debts are small and noisy).
paid_curve <- function(d) {
  debt <- mean(d$debt[d$t == 0])
  agg  <- tapply(d$drop, d$t, mean)
  smooth <- stats::filter(agg, rep(1 / 11, 11), sides = 2)   # 11-generation running mean
  data.frame(t = as.numeric(names(agg)), paid = as.numeric(smooth) / debt, debt = debt)
}
key <- function(d, by) split(d, d[by], drop = TRUE)
curves_scen  <- lapply(key(part_b_curves, "scenario"), paid_curve)
curves_level <- lapply(key(part_b_curves, "level"), paid_curve)
summ_row <- function(name, cv) {
  at <- function(tt) cv$paid[cv$t == tt]
  half <- cv$t[which(cv$paid >= 0.5)[1]]
  data.frame(group = name, mean_debt_species = round(cv$debt[1], 2), paid_by_10 = round(at(10), 2),
             paid_by_50 = round(at(50), 2), paid_by_100 = round(at(100), 2), paid_by_200 = round(at(200), 2),
             half_life = half)
}
summ_b <- rbind(do.call(rbind, Map(summ_row, names(curves_scen), curves_scen)),
                do.call(rbind, Map(summ_row, names(curves_level), curves_level)))
cat("\n=== PART B: share of the extinction debt paid t generations after a step ===\n")
print(summ_b, row.names = FALSE)
cat("Decision rule: keep k = 100 if >= 75% of the debt is paid within 100 generations.\n")


# ---------------------------------------------------------------------------
# Figure
# ---------------------------------------------------------------------------
cols  <- c(SD = "#2e7d32", DD_narrow = "#1565c0", DD_wide = "#c2410c")
png("notes/images/part3_pilot2.png", width = 2000, height = 1500, res = 160)
par(mfrow = c(2, 2), mar = c(7.5, 4.6, 3, 1))
for (what in c("rich_late", "lam_late")) {
  ok <- !is.na(part_a[[what]])
  grp <- interaction(part_a$scenario, part_a$start, drop = TRUE, sep = "\n", lex.order = TRUE)[ok]
  boxplot(part_a[[what]][ok] ~ grp, las = 2, cex.axis = 0.62, xlab = "",
          col = cols[sub("\n.*", "", levels(grp))],
          ylab = if (what == "rich_late") "species (mean, B+500 to B+1000)" else "mean lambda (B+500 to B+1000)",
          main = sprintf("%s. %s after B, by start (failed burn-ins left out)", c(rich_late = "a", lam_late = "b")[what],
                         c(rich_late = "Richness", lam_late = "Mean lambda")[what]), cex.main = 0.95)
}
par(mar = c(4.6, 4.6, 3, 1))
# c-d: mean extra species lost t generations after a step (absolute, log time axis),
# pooled over steps and replicates; t = 0 is right after the step (direct losses excluded)
drop_curve <- function(d) { agg <- tapply(d$drop, d$t, mean); data.frame(t = as.numeric(names(agg)), drop = as.numeric(agg)) }
for (j in 1:2) {
  groups <- if (j == 1) key(part_b_curves, "scenario") else key(part_b_curves, "level")
  cv  <- lapply(groups, drop_curve)
  pal <- if (j == 1) cols[names(cv)] else c("#9e9e9e", "#616161", "#212121")
  plot(NA, xlim = c(1, 1000), ylim = c(-1, 4), log = "x", las = 1,
       xlab = "generations after a 5% loss step (log scale)",
       ylab = "extra species lost since the step",
       main = sprintf("%s. Extinction debt after a step, by %s (k = 1,000 pilot)", c("c", "d")[j], c("scenario", "loss level")[j]),
       cex.main = 0.95)
  abline(h = 0, col = "grey70"); abline(v = 100, lty = 2); text(105, 3.8, "k = 100", adj = 0, cex = 0.75)
  for (i in seq_along(cv)) {
    sm <- stats::filter(cv[[i]]$drop, rep(1 / 11, 11), sides = 2)
    lines(cv[[i]]$t[-1], sm[-1], col = pal[i], lwd = 2.2)
  }
  legend("topleft", bty = "n", lwd = 2.2, col = pal, cex = 0.78,
         legend = sprintf("%s (plateau %.1f species)", names(cv),
                          sapply(groups, function(d) mean(d$debt[d$t == 0]))))
}
dev.off()
save(part_a, summ_a, part_b_curves, summ_b, file = "results/part3_pilot2/pilot2_summary.rda")
cat("\nSaved notes/images/part3_pilot2.png and results/part3_pilot2/pilot2_summary.rda\n")

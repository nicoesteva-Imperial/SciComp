# Part 3 main runs: ANALYSIS (design notes section 12, 07/12)
#
# Reads the combined summary (code/part3_combine.R) and builds every number the
# figures and the Results need. Each table answers one part of the question:
#   Q1 how many species are lost   -> remaining (curves), paired differences   (panels a-c)
#   Q2 how quickly                 -> split (immediate vs delayed), L50         (panel d)
#   Q3 short or long dispersers    -> lambda_curve, survival, regressions       (panels e-f)
#
#   Rscript code/part3_analysis.R                          # results/part3_summary.rda -> results/
#   Rscript code/part3_analysis.R sandbox/part3_hpc_test   # smoke test -> sandbox/part3_hpc_test/
#
# Saves <out>/part3_analysis.rda and <out>/part3_table1.csv, prints the key numbers.
#
# Baseline: richness JUST BEFORE THE FIRST LOSS STEP (100 generations after B) = 100%.
# Then "immediate + delayed" adds up exactly to the total lost by 95%, and chance
# turnover between B and the first step is not counted as loss.

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

args    <- commandArgs(trailingOnly = TRUE)
in_dir  <- if (length(args) >= 1) args[1] else "results"
smoke   <- in_dir != "results"                      # sandbox: few runs, checks relaxed
load(file.path(in_dir, "part3_summary.rda"))       # runs, steps, lambda_steps, species, trace, missing, failed, run_table

scen_levels <- c("SD", "DD_narrow", "DD_wide")
pattern_of  <- c("1" = "random", "3" = "fractal", "5" = "clustered")
runs <- runs[is.na(runs$error), ]
runs$scenario <- factor(runs$scenario, scen_levels)
runs$pattern  <- factor(pattern_of[as.character(runs$mu)], pattern_of)

# mean and 95% CI (t-based; NA when fewer than 2 values)
mean_ci <- function(x) {
  x <- x[is.finite(x)]; n <- length(x); m <- mean(x)
  h <- if (n >= 2) qt(0.975, n - 1) * sd(x) / sqrt(n) else NA
  c(mean = m, lo = m - h, hi = m + h, n = n)
}
by_group <- function(d, value, groups) {
  out <- do.call(rbind, lapply(split(d, d[groups], drop = TRUE), function(g)
    cbind(g[1, groups, drop = FALSE], t(mean_ci(g[[value]])))))
  rownames(out) <- NULL; out
}


# ---------------------------------------------------------------------------
# Per run, per step: % species remaining (Q1) and immediate / delayed losses (Q2)
# ---------------------------------------------------------------------------
st <- merge(steps, runs[, c("run_id", "block", "block_name", "scenario", "pattern", "m", "k", "replicate")])
st <- st[order(st$run_id, st$step), ]
base <- tapply(st$richness_before[st$step == 1], st$run_id[st$step == 1], identity)
st$base      <- base[as.character(st$run_id)]
st$remaining <- 100 * st$richness_end / st$base            # k generations after each step
st$immediate <- 100 * (st$richness_before - st$richness_after) / st$base
st$delayed   <- 100 * (st$richness_after - st$richness_end) / st$base

# One row per run
per_run <- do.call(rbind, lapply(split(st, st$run_id), function(d) {
  x <- c(0, d$pct_lost); y <- c(100, d$remaining)
  # L50: habitat lost when % remaining first reaches 50 (linear interpolation); Inf = never
  i <- which(y <= 50)[1]
  L50 <- if (is.na(i)) Inf else x[i - 1] + (x[i] - x[i - 1]) * (y[i - 1] - 50) / (y[i - 1] - y[i])
  data.frame(d[1, c("run_id", "block", "block_name", "scenario", "pattern", "m", "k", "replicate")],
             base = d$base[1], remaining_50 = d$remaining[d$pct_lost == 50], remaining_95 = tail(d$remaining, 1),
             immediate = sum(d$immediate), delayed = sum(d$delayed), L50 = L50)
}))
per_run$total   <- per_run$immediate + per_run$delayed
per_run$delayed_share <- 100 * per_run$delayed / per_run$total
per_run <- merge(per_run, runs[, c("run_id", "B", "richness_B", "mean_lambda_B")])
lam_end <- lambda_steps[lambda_steps$when == "end", c("run_id", "mean_lambda_after")]
names(lam_end)[2] <- "mean_lambda_95"
per_run <- merge(per_run, lam_end)

main_st  <- st[st$block_name == "main", ]
main_run <- per_run[per_run$block_name == "main", ]

# Panels a-c: mean curve with CI, plus the 0% point
curves <- by_group(main_st, "remaining", c("scenario", "pattern", "pct_lost"))
curves <- rbind(unique(transform(curves[, c("scenario", "pattern")], pct_lost = 0, mean = 100, lo = 100, hi = 100,
                                 n = NA)), curves)
curves <- curves[order(curves$scenario, curves$pattern, curves$pct_lost), ]

# Panel d: immediate and delayed totals by 95%
split_loss <- merge(by_group(main_run, "immediate", c("scenario", "pattern")),
                    by_group(main_run, "delayed",   c("scenario", "pattern")),
                    by = c("scenario", "pattern"), suffixes = c("_imm", "_del"))
split_loss <- merge(split_loss, setNames(by_group(main_run, "total", c("scenario", "pattern")),
                                         c("scenario", "pattern", "total", "total_lo", "total_hi", "n")))


# ---------------------------------------------------------------------------
# Panel e: mean lambda of the trees against % lost (before each step, and the end)
# ---------------------------------------------------------------------------
ls <- merge(lambda_steps, runs[, c("run_id", "block_name", "scenario", "pattern")])
ls <- ls[ls$block_name == "main", ]
ls$x      <- ifelse(ls$when == "end", ls$pct_lost, ls$pct_lost - 5)   # lambda just before losing step i = after (i-1) x 5%
ls$lambda <- ifelse(ls$when == "end", ls$mean_lambda_after, ls$mean_lambda_before)
lambda_curve <- by_group(ls, "lambda", c("scenario", "pattern", "x"))


# ---------------------------------------------------------------------------
# Panel f: which species survive? (DD only)
# ---------------------------------------------------------------------------
# survived      = never absent from B to the end (the planned definition)
# at_loss_start = still unbroken just before the first step (B + 100)
# survived_loss = at_loss_start and never absent until the end
# present_end   = present at the end (may have come back by immigration)
g1 <- tapply(steps$generation[steps$step == 1], steps$run_id[steps$step == 1], identity)
sp <- merge(species, runs[, c("run_id", "block_name", "scenario", "pattern", "B")])
sp <- sp[sp$block_name == "main" & sp$scenario != "SD", ]
sp$survived      <- is.na(sp$extinct_gen)
sp$at_loss_start <- sp$survived | sp$extinct_gen >= g1[as.character(sp$run_id)]
sp$survived_loss <- sp$survived                       # (same event, counted only among at_loss_start)
sp$lambda_bin <- NA
for (s in c("DD_narrow", "DD_wide")) {                 # 8 equal bins over each scenario's range
  rng <- if (s == "DD_narrow") c(0.6, 1.0) else c(0.2, 1.4)
  brk <- seq(rng[1], rng[2], length.out = 9)
  i <- sp$scenario == s
  sp$lambda_bin[i] <- (brk[-1] + brk[-9])[cut(sp$lambda[i], brk, include.lowest = TRUE, labels = FALSE)] / 2
}
prop_ci <- function(x) {                                # proportion with a Wilson 95% interval
  n <- length(x); p <- mean(x); z <- 1.96
  mid <- (p + z^2 / (2 * n)) / (1 + z^2 / n); h <- z * sqrt(p * (1 - p) / n + z^2 / (4 * n^2)) / (1 + z^2 / n)
  c(p = p, lo = mid - h, hi = mid + h, n = n)
}
survival <- do.call(rbind, lapply(split(sp, list(sp$scenario, sp$pattern, sp$lambda_bin), drop = TRUE), function(d) {
  ls_ <- d[d$at_loss_start, ]
  data.frame(d[1, c("scenario", "pattern", "lambda_bin")], t(prop_ci(d$survived)),
             p_loss = if (nrow(ls_)) mean(ls_$survived_loss) else NA, n_loss = nrow(ls_),
             p_end = mean(d$present_end))
}))
survival <- survival[order(survival$scenario, survival$pattern, survival$lambda_bin), ]
rownames(survival) <- NULL

# Panel d: survival by the species' lambda RANK in its run (1 = shortest disperser
# among the species alive at B), ranks 1-20, patterns pooled. Survivors are almost
# all among the ~10 shortest dispersers, which equal-width lambda bins cannot show.
sp$rank <- ave(sp$lambda, sp$run_id, FUN = function(x) rank(x, ties.method = "first"))
survival_rank <- do.call(rbind, lapply(split(sp[sp$rank <= 20, ], list(sp$scenario[sp$rank <= 20], sp$rank[sp$rank <= 20]),
                                             drop = TRUE), function(d)
  data.frame(scenario = d$scenario[1], rank = d$rank[1], t(prop_ci(d$survived)), median_lambda = median(d$lambda))))
survival_rank <- survival_rank[order(survival_rank$scenario, survival_rank$rank), ]
rownames(survival_rank) <- NULL

# Panel e: present at the END (re-arrival by immigration allowed) against lambda,
# 12 equal bins over each scenario's range, patterns pooled
present_end_curve <- do.call(rbind, lapply(c("DD_narrow", "DD_wide"), function(s) {
  d <- sp[sp$scenario == s, ]
  if (!nrow(d)) return(NULL)
  rng <- if (s == "DD_narrow") c(0.6, 1.0) else c(0.2, 1.4)
  brk <- seq(rng[1], rng[2], length.out = 13)
  bin <- cut(d$lambda, brk, include.lowest = TRUE, labels = FALSE)
  mids <- (brk[-1] + brk[-13]) / 2
  do.call(rbind, lapply(sort(unique(bin)), function(i)
    data.frame(scenario = s, lambda_mid = mids[i], t(prop_ci(d$present_end[bin == i])))))
}))
rownames(present_end_curve) <- NULL

# Logistic regressions: odds ratio for +0.1 in lambda, without and with abundance
regressions <- do.call(rbind, lapply(split(sp, list(sp$scenario, sp$pattern), drop = TRUE), function(d) {
  fit1 <- tryCatch(glm(survived ~ lambda, binomial, d), error = function(e) NULL)
  fit2 <- tryCatch(glm(survived ~ lambda + log(n_trees) + log(pool_abundance), binomial, d), error = function(e) NULL)
  or <- function(fit) {
    if (is.null(fit) || !"lambda" %in% rownames(coef(summary(fit)))) return(c(NA, NA, NA))
    cf <- coef(summary(fit))["lambda", ]
    c(exp(0.1 * cf[["Estimate"]]), exp(0.1 * (cf[["Estimate"]] + c(-1.96, 1.96) * cf[["Std. Error"]])))
  }
  o1 <- or(fit1); o2 <- or(fit2)
  data.frame(d[1, c("scenario", "pattern")], n_species = nrow(d), n_survived = sum(d$survived),
             OR_lambda = o1[1], OR_lo = o1[2], OR_hi = o1[3],
             OR_lambda_adj = o2[1], OR_adj_lo = o2[2], OR_adj_hi = o2[3])
}))
rownames(regressions) <- NULL


# ---------------------------------------------------------------------------
# Paired differences (same block, replicate and pattern = same seed and pool)
# ---------------------------------------------------------------------------
paired <- function(d, a, b, value) {
  w <- merge(d[d$scenario == a, c("block_name", "pattern", "replicate", value)],
             d[d$scenario == b, c("block_name", "pattern", "replicate", value)],
             by = c("block_name", "pattern", "replicate"))
  if (nrow(w) == 0) return(NULL)
  w$diff <- w[[paste0(value, ".x")]] - w[[paste0(value, ".y")]]
  cbind(comparison = paste(a, "-", b), measure = value, by_group(w, "diff", c("block_name", "pattern")))
}
paired_diff <- do.call(rbind, c(
  lapply(c("remaining_95", "remaining_50", "delayed", "L50"), function(v) paired(per_run, "SD", "DD_narrow", v)),
  lapply(c("remaining_95", "remaining_50", "delayed", "L50"), function(v) paired(per_run, "DD_narrow", "DD_wide", v))))
if (!is.null(paired_diff)) paired_diff <- paired_diff[paired_diff$block_name == "main", ]


# ---------------------------------------------------------------------------
# Table 1 (main block) and the sensitivity summary (supplementary S1)
# ---------------------------------------------------------------------------
fmt <- function(v, digits = 1) {
  ci <- mean_ci(v)
  if (is.na(ci[["lo"]])) sprintf(paste0("%.", digits, "f"), ci[["mean"]])
  else sprintf(paste0("%.", digits, "f (%.", digits, "f to %.", digits, "f)"), ci[["mean"]], ci[["lo"]], ci[["hi"]])
}
table1 <- do.call(rbind, lapply(split(main_run, list(main_run$scenario, main_run$pattern), drop = TRUE), function(d) {
  data.frame(scenario = d$scenario[1], pattern = d$pattern[1], runs = nrow(d),
             richness_B = fmt(d$richness_B), richness_before_loss = fmt(d$base),
             pct_remaining_at_50 = fmt(d$remaining_50), pct_remaining_at_95 = fmt(d$remaining_95),
             L50_median = if (all(is.infinite(d$L50))) ">95" else sprintf("%.1f", median(d$L50)),
             runs_reaching_L50 = sum(is.finite(d$L50)),
             immediate_pct = fmt(d$immediate), delayed_pct = fmt(d$delayed),
             delayed_share_pct = fmt(d$delayed_share, 0),
             mean_lambda_B = fmt(d$mean_lambda_B, 3), mean_lambda_95 = fmt(d$mean_lambda_95, 3))
}))
table1 <- table1[order(table1$pattern, table1$scenario), ]
rownames(table1) <- NULL

# S1: % remaining at 95% by scenario for every m (k = 100) and every k (m = 0.03), patterns pooled and per pattern
sens <- rbind(cbind(by_group(per_run, "remaining_95", c("scenario", "m", "k")), pattern = "pooled"),
              by_group(per_run, "remaining_95", c("scenario", "m", "k", "pattern")))
sens_delayed <- by_group(per_run, "delayed", c("scenario", "m", "k"))


# ---------------------------------------------------------------------------
# Checks (stop if broken)
# ---------------------------------------------------------------------------
stopifnot(all(curves$mean[curves$pct_lost == 0] == 100),
          isTRUE(all.equal(per_run$immediate + per_run$delayed,
                           100 * (per_run$base - per_run$remaining_95 * per_run$base / 100) / per_run$base)),
          all(survival$p >= 0 & survival$p <= 1, na.rm = TRUE),
          all(per_run$remaining_95 >= 0))
n_main <- sum(run_table$block_name == "main")
if (nrow(main_run) != n_main) {
  msg <- sprintf("main block: %d of %d runs present", nrow(main_run), n_main)
  if (smoke) cat("NOTE (smoke test):", msg, "\n") else stop(msg)
}


# ---------------------------------------------------------------------------
# Save and print
# ---------------------------------------------------------------------------
out_dir <- in_dir
save(per_run, curves, split_loss, lambda_curve, survival, survival_rank, present_end_curve, regressions, paired_diff, table1, sens, sens_delayed,
     file = file.path(out_dir, "part3_analysis.rda"))
write.csv(table1, file.path(out_dir, "part3_table1.csv"), row.names = FALSE)

options(width = 200)
cat("\n=== Table 1 (main block: m = 0.03, k = 100) ===\n"); print(table1, row.names = FALSE)
cat("\n=== Paired differences (main block) ===\n")
if (!is.null(paired_diff) && nrow(paired_diff)) print(format(paired_diff, digits = 3), row.names = FALSE) else cat("none (needs paired runs)\n")
cat("\n=== Who survives (DD): logistic regressions, odds ratio per +0.1 lambda ===\n"); print(format(regressions, digits = 3), row.names = FALSE)
cat(sprintf("\nSpecies alive at B (DD, main): %d | never absent to the end: %d (%.1f%%) | still unbroken at loss start: %d (%.1f%%)\n",
            nrow(sp), sum(sp$survived), 100 * mean(sp$survived), sum(sp$at_loss_start), 100 * mean(sp$at_loss_start)))
cat(sprintf("\nSaved %s and %s\n", file.path(out_dir, "part3_analysis.rda"), file.path(out_dir, "part3_table1.csv")))

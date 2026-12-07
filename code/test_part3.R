# Checks for the Part 3 functions in code/part3_model.R (design 6f)
#
# Run (from any directory):  source("code/test_part3.R")
#                       or:  Rscript code/test_part3.R
#
# Each check prints one line:  PASS/FAIL | what is checked | expected | got
# Takes about a minute (blocks 8 and 11 run small communities for many generations).

# Go to the project root (same block as the other scripts).
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

source("code/part3_model.R")
set.seed(3)

n_pass <- 0
n_fail <- 0

# Prints one PASS/FAIL line comparing what we got with what we expected.
check <- function(description, got, expected, tolerance = 1.5e-8) {
  ok <- isTRUE(all.equal(got, expected, tolerance = tolerance, check.attributes = FALSE))
  cat(sprintf("%s | %-62s | expected: %-15s | got: %s\n",
              if (ok) "PASS" else "FAIL", description,
              paste(format(expected, digits = 4), collapse = " "),
              paste(format(got, digits = 4), collapse = " ")))
  if (ok) n_pass <<- n_pass + 1 else n_fail <<- n_fail + 1
}

# Most checks use the original 15 x 15 x 75 world (the numbers in the design notes);
# block 10 checks the current defaults (10 x 10 x 50, DD range 0.6-1.0).
s       <- modifyList(default_settings, list(n_side = 15, n_trees = 75))
offsets <- make_offsets(5)
tt      <- make_target_table(15, offsets)
home    <- which(offsets$dist == 0)
cell_of <- function(row, col) (row - 1) * 15 + col


cat("\n--- 1. geometry ---\n")
check("15 x 15 grid has 225 cells", nrow(make_grid(15)), 225)
check("cell (2, 3) is number 18", make_grid(15)$cell[make_grid(15)$row == 2 & make_grid(15)$col == 3], 18)
check("11 x 11 window has 121 moves", nrow(offsets), 121)
check("one move has distance 0 (stay home)", sum(offsets$dist == 0), 1)
check("corner (1, 1): targets on the grid = 6 x 6", sum(tt[cell_of(1, 1), ] > 0), 36)
check("centre (8, 8): all 121 targets on the grid", sum(tt[cell_of(8, 8), ] > 0), 121)
check("one step right of (7, 7) is (7, 8)", target_cell(cell_of(7, 7), 0, 1, 15), cell_of(7, 8))
check("one step up from (1, 5) is off the grid (NA)", target_cell(cell_of(1, 5), -1, 0, 15), NA)


cat("\n--- 2. dispersal kernel ---\n")
p08 <- kernel_probs(0.8, offsets)
one_step <- offsets$dist > 0 & offsets$dist < 1.5
check("probabilities sum to 1", sum(p08), 1)
check("lambda = 0.8: stay home = 0.234", round(sum(p08[home]), 3), 0.234)
check("lambda = 0.8: lands 1 step away (incl. diagonals) = 0.427", round(sum(p08[one_step]), 3), 0.427)
check("lambda = 0.3: stay home = 0.841", round(kernel_probs(0.3, offsets)[home], 3), 0.841)
draws <- findInterval(runif(1e5), cumsum(p08)) + 1
check("100,000 sampled moves: stay home within 1% of 0.234", abs(mean(draws == home) - 0.234) < 0.01, TRUE)


cat("\n--- 3. seeds lost at the edge ---\n")
lost_share <- function(cell, lambda) sum(kernel_probs(lambda, offsets)[tt[cell, ] == 0])
check("lambda = 0.8, edge (1, 8): 29.0% of seeds off the grid", round(100 * lost_share(cell_of(1, 8), 0.8), 1), 29.0)
check("lambda = 0.8, corner (1, 1): 48.1% off the grid", round(100 * lost_share(cell_of(1, 1), 0.8), 1), 48.1)
check("lambda = 0.3, edge (1, 8): 4.8% off the grid", round(100 * lost_share(cell_of(1, 8), 0.3), 1), 4.8)
check("centre (8, 8): no seeds off the grid", lost_share(cell_of(8, 8), 0.8), 0)
# the same through the model: only the corner is habitat, SD, no immigration
corner_only <- init_landscape(modifyList(s, list(dispersal = "SD")))
corner_only <- destroy_cells(corner_only, setdiff(1:225, cell_of(1, 1)))
corner_only$trees[cell_of(1, 1), ] <- 999L
corner_only$trees[cell_of(1, 1), 1] <- 1000L    # one tree of species 1000
corner_only$lambda_of[c(999, 1000)] <- 0.8
n_changes <- 0; n_try <- 20000
for (r in seq_len(n_try)) {
  after <- birth_step(corner_only, 0, offsets, tt, "SD")
  n_changes <- n_changes + (!identical(after$trees, corner_only$trees))
}
# a seed only lands if it stays home (all other cells destroyed): 0.234; it then changes
# something only if parent and replaced tree are different species: 2 x (1/75)(74/75)
expected_change <- sum(p08[home]) * 2 * (1 / 75) * (74 / 75)
check("corner-only habitat: changes per attempt match home share", round(n_changes / n_try, 3),
      round(expected_change, 3), tolerance = 0.25)


cat("\n--- 4. zero-sum ---\n")
st <- init_landscape(s)
st <- destroy_cells(st, 1:30)
for (r in 1:3) st <- birth_generation(st, 0.05, offsets, tt, "DD")
check("after 3 generations: every habitat cell has 75 trees",
      all(rowSums(!is.na(st$trees[st$habitat, ])) == 75), TRUE)
check("destroyed cells have no trees", all(is.na(st$trees[!st$habitat, ])), TRUE)
check("no tree is NA in habitat", any(is.na(st$trees[st$habitat, ])), FALSE)


cat("\n--- 5. labels and dispersal values ---\n")
st0 <- init_landscape(s)
check("de Jager start: every cell holds species 1..75", all(apply(st0$trees, 1, sort) == 1:75), TRUE)
check("de Jager start: 75 species in the landscape", landscape_richness(st0), 75)
check("max start: 16,875 species", landscape_richness(init_landscape(modifyList(s, list(start = "max")))), 16875)
check("first_new_label = 76", st0$first_new_label, 76)
# every cell different but only 3 species in total (catches unique() acting on matrix rows)
st3 <- st0
st3$trees[] <- sample(1:3, length(st3$trees), replace = TRUE)
check("richness counts species, not distinct cells: 3", landscape_richness(st3), 3)
st3 <- destroy_cells(st3, 1:5)
st3$trees[st3$habitat, ][1, 1] <- 3L
check("richness ignores destroyed cells (NA): still 3", landscape_richness(st3), 3)
st <- st0
for (r in 1:5) st <- birth_generation(st, 0.01, offsets, tt, "DD")
labels_now <- unique(as.vector(st$trees))
n_all <- length(st$lambda_of)
check("pool labels are 76 .. 75 + pool species", range(st$pool$label), c(76, 75 + nrow(st$pool)))
check("lambda_of covers start + pool species exactly", n_all, 75 + nrow(st$pool))
check("immigrants arrived (some pool labels in the landscape)", any(labels_now >= 76), TRUE)
check("every label is a start label or a pool label", all(labels_now >= 1 & labels_now <= n_all), TRUE)
check("lambda_of of pool labels = the pool's lambda", identical(st$lambda_of[st$pool$label], st$pool$lambda), TRUE)
check("DD: all lambda values (start + pool) in [0.6, 1.0]", all(st$lambda_of >= 0.6 & st$lambda_of <= 1), TRUE)
check("DD default start: every start species has lambda 0.8 (lambda_init = \"mean\")", all(st0$lambda_of[1:75] == 0.8), TRUE)
check("DD default start: pool species still spread over [0.6, 1.0] (sd > 0.1)", sd(st0$pool$lambda) > 0.1, TRUE)
st_u <- init_landscape(modifyList(s, list(lambda_init = "uniform")))
check("lambda_init = \"uniform\": start species spread over [0.6, 1.0]",
      c(all(st_u$lambda_of[1:75] >= 0.6 & st_u$lambda_of[1:75] <= 1), sd(st_u$lambda_of[1:75]) > 0.1), c(TRUE, TRUE))
st_sd <- init_landscape(modifyList(s, list(dispersal = "SD")))
check("SD: every lambda is 0.8 (start + pool)", all(st_sd$lambda_of == 0.8), TRUE)
check("DD uniform: mean of 10,000 draws = 0.80 (+/- 0.01)", abs(mean(draw_lambda(1e4, "DD")) - 0.8) < 0.01, TRUE)
check("DD uniform: all draws within [0.6, 1.0]", all(range(draw_lambda(1e4, "DD")) >= 0.6 & range(draw_lambda(1e4, "DD")) <= 1), TRUE)
check("lambda_init 'low': median near 0.6 + 0.4 x 0.18 = 0.67", round(median(draw_lambda(1e4, "DD", how = "low")), 2), 0.67, tolerance = 0.02)
check("lambda_init 'high': median near 0.6 + 0.4 x 0.82 = 0.93", round(median(draw_lambda(1e4, "DD", how = "high")), 2), 0.93, tolerance = 0.02)
check("settings error: lambda_range not containing lambda_sd", inherits(try(check_settings(modifyList(s, list(lambda_range = c(0.1, 0.5)))), silent = TRUE), "try-error"), TRUE)


cat("\n--- 6. habitat loss ---\n")
sch <- loss_schedule(225, 5, 19)
check("schedule starts 11, 22, 34, 45", sch[1:4], c(11, 22, 34, 45))
check("schedule ends at 214 cells (95.1%)", sch[19], 214)
check("cells per step are 11 or 12", all(diff(c(0, sch)) %in% c(11, 12)), TRUE)
o1 <- loss_order(15, 1, 214); o5 <- loss_order(15, 5, 214)
check("loss order: 214 cells, no repeats (mu = 1)", length(unique(o1)), 214)
check("loss order: 214 cells, no repeats (mu = 5)", length(unique(o5)), 214)
# share of new cells (2nd..45th) that touch an already-destroyed cell (8 neighbours)
g <- make_grid(15)
touch_share <- function(o, n = 45) {
  mean(sapply(2:n, function(i) {
    prev <- o[1:(i - 1)]
    any(abs(g$row[prev] - g$row[o[i]]) <= 1 & abs(g$col[prev] - g$col[o[i]]) <= 1)
  }))
}
t1 <- mean(replicate(20, touch_share(loss_order(15, 1, 45))))
t5 <- mean(replicate(20, touch_share(loss_order(15, 5, 45))))
cat(sprintf("     (share of new cells touching the hole, first 20%% loss: mu = 1: %.2f, mu = 5: %.2f)\n", t1, t5))
check("mu = 5 picks neighbours of the hole more than mu = 1", t5 > t1 + 0.2, TRUE)
st <- destroy_cells(init_landscape(s), o1[1:11])
check("destroy_cells: 214 habitat cells left after 11", sum(st$habitat), 214)


cat("\n--- 7. burn-in rule ---\n")
st <- init_landscape(s)
check("start not forgotten at generation 0", start_forgotten(st), FALSE)
st$trees[] <- 76L
check("forgotten when every label >= 76", start_forgotten(st), TRUE)
st$trees[5, 5] <- 75L
check("not forgotten if one tree of species 75 is left", start_forgotten(st), FALSE)
small <- list(n_side = 3, n_trees = 10, m = 0.05, max_gen = 5000)
bi <- run_burn_in(init_landscape(modifyList(s, small)), modifyList(s, small),
                  make_offsets(5), make_target_table(3, make_offsets(5)))
check("run_burn_in ends with the start forgotten, after > 0 generations",
      c(start_forgotten(bi$state), bi$burn_in > 0), c(TRUE, TRUE))
check("records have B + 1 rows (generations 0..B)", nrow(bi$records), bi$burn_in + 1)
check("max_gen error when the start can't be forgotten in time",
      inherits(try(run_burn_in(init_landscape(modifyList(s, list(n_side = 3, n_trees = 10, m = 1e-6, max_gen = 3))),
                               modifyList(s, list(n_side = 3, n_trees = 10, m = 1e-6, max_gen = 3)),
                               make_offsets(5), make_target_table(3, make_offsets(5))), silent = TRUE),
               "try-error"), TRUE)


cat("\n--- 8. the neutral pool against theory (links to Part 2's E[S]) ---\n")
# Ewens sampling: expected species in J trees = sum theta / (theta + i - 1), the same
# formula as Part 2's E[S]; expected single-tree species = theta x J / (theta + J - 1).
th <- 50; Jp <- 1000
ES_pool <- sum(th / (th + 0:(Jp - 1)))
pools   <- replicate(200, make_pool_abundances(th, Jp), simplify = FALSE)
n_sp    <- sapply(pools, length)
n_one   <- sapply(pools, function(a) sum(a == 1))
cat(sprintf("     (200 pools of 1,000 trees, theta = 50: mean species %.1f (theory %.1f); mean singletons %.1f (theory %.1f))\n",
            mean(n_sp), ES_pool, mean(n_one), th * Jp / (th + Jp - 1)))
check("mean species within 2% of E[S] = 152.7", abs(mean(n_sp) / ES_pool - 1) < 0.02, TRUE)
check("mean single-tree species within 5% of 47.7 (about theta)",
      abs(mean(n_one) / (th * Jp / (th + Jp - 1)) - 1) < 0.05, TRUE)
check("abundances always sum to the pool size", all(sapply(pools, sum) == Jp), TRUE)
check("default pool (theta 50, 100,000 trees): 340-420 species (theory 381)",
      nrow(init_landscape(default_settings)$pool) >= 340 && nrow(init_landscape(default_settings)$pool) <= 420, TRUE)


cat("\n--- 9. reproducibility and a complete small run ---\n")
tiny <- list(n_side = 5, n_trees = 10, m = 0.05, k = 5, n_steps = 4, step_pct = 20, max_gen = 5000)
r1 <- run_one(tiny, seed = 7, verbose = FALSE)
r2 <- run_one(tiny, seed = 7, verbose = FALSE)
check("same seed -> identical records", identical(r1$records, r2$records), TRUE)
check("same seed -> identical species fates", identical(r1$species, r2$species), TRUE)
check("records cover generations 0..B + (n_steps + 1) * k", nrow(r1$records), r1$burn_in + 1 + 25)
check("% lost at the end = 80", tail(r1$records$pct_lost, 1), 80)
check("4 loss steps recorded", nrow(r1$steps), 4)
check("richness right after a step <= just before", all(r1$steps$richness_after <= r1$steps$richness_before), TRUE)
check("extinct species went extinct after B", all(is.na(r1$species$extinct_gen) | r1$species$extinct_gen > r1$burn_in), TRUE)
check("present_end is FALSE only for species that were absent at some point",
      all(r1$species$present_end | !is.na(r1$species$extinct_gen)), TRUE)
check("tracked species are pool species with their pool abundance",
      c(all(r1$species$label %in% r1$pool$label),
        identical(r1$species$pool_abundance, r1$pool$abundance[match(r1$species$label, r1$pool$label)])), c(TRUE, TRUE))
bad <- function(x) inherits(try(check_settings(modifyList(s, x)), silent = TRUE), "try-error")
check("settings errors: m = 0, theta = 0, pool_size 10.5, pool_weight 'x' all stop",
      c(bad(list(m = 0)), bad(list(theta = 0)), bad(list(pool_size = 10.5)), bad(list(pool_weight = "x"))),
      c(TRUE, TRUE, TRUE, TRUE))


cat("\n--- 10. current defaults: small closed world ---\n")
d <- default_settings
check("default world: 10 x 10 cells x 50 trees", c(d$n_side, d$n_trees), c(10, 50))
check("default DD range 0.6-1.0, centred on the SD value 0.8", c(d$lambda_range, mean(d$lambda_range)), c(0.6, 1.0, 0.8))
check("5% steps of 100 cells are exactly 5 cells: 5, 10, ..., 95", loss_schedule(100, 5, 19), seq(5, 95, 5))
sd0 <- init_landscape(d)
check("default start: 100 cells x 50 trees, 50 species, first new label 51",
      c(dim(sd0$trees), landscape_richness(sd0), sd0$first_new_label), c(100, 50, 50, 51))
check("default world: one generation = 2,500 attempts", ceiling(sum(sd0$habitat) * ncol(sd0$trees) / 2), 2500)

check("default immigration: m = 0.03, theta = 50, pool of 100,000 trees, weight abundance x lambda",
      c(d$m, d$theta, d$pool_size), c(0.03, 50, 1e5))
check("default pool_weight is \"lambda\"", d$pool_weight, "lambda")


cat("\n--- 11. immigration from the pool ---\n")
# same seed -> same pool abundances in SD and DD (only lambda differs)
set.seed(11); p_sd <- init_landscape(modifyList(d, list(dispersal = "SD")))$pool
set.seed(11); p_dd <- init_landscape(modifyList(d, list(dispersal = "DD")))$pool
check("same seed: SD and DD pools have identical abundances", identical(p_sd$abundance, p_dd$abundance), TRUE)
check("pool weights sum to 1", sum(p_dd$weight), 1)
check("weight 'lambda' = abundance x lambda (normalised)",
      isTRUE(all.equal(p_dd$weight, p_dd$abundance * p_dd$lambda / sum(p_dd$abundance * p_dd$lambda))), TRUE)
check("weight 'abundance' = abundance (normalised)",
      { set.seed(11); pa <- init_landscape(modifyList(d, list(pool_weight = "abundance")))$pool
        isTRUE(all.equal(pa$weight, p_dd$abundance / sum(p_dd$abundance))) }, TRUE)

# arrival frequencies through the model: a 1-tree cell where every attempt is an immigrant
one_tree <- modifyList(d, list(n_side = 1, n_trees = 1, half_width = 0, dispersal = "DD"))
o0 <- make_offsets(0); t0 <- make_target_table(1, o0)
arrivals <- function(pool, n = 20000) {
  st <- init_landscape(one_tree); st$pool <- pool
  st$lambda_of <- c(st$lambda_of[1], pool$lambda)
  table(factor(replicate(n, birth_step(st, 1, o0, t0, "DD")$trees[1, 1]), levels = pool$label))
}
two <- data.frame(label = 2:3, abundance = c(1, 10), lambda = c(0.8, 0.8))
two$weight <- two$abundance / sum(two$abundance)
a1 <- arrivals(two)
check("10x the pool abundance -> about 10x the arrivals (+/- 15%)", round(a1[2] / a1[1], 1), 10, tolerance = 0.15)
two <- data.frame(label = 2:3, abundance = c(5, 5), lambda = c(0.6, 1.0))
two$weight <- two$abundance * two$lambda / sum(two$abundance * two$lambda)
a2 <- arrivals(two)
check("lambda 1.0 vs 0.6 at equal abundance -> about 1.67x the arrivals", round(a2[2] / a2[1], 2), 1.67, tolerance = 0.06)

# m = 1 in one cell: every tree is an independent draw from the pool weights, so the
# expected richness is sum over pool species of 1 - (1 - p_i)^J
cell <- modifyList(d, list(n_side = 1, n_trees = 50, half_width = 0, m = 1, theta = 50, pool_size = 1000))
st <- run_burn_in(init_landscape(cell), cell, o0, t0)$state
rich <- numeric(3000)
for (r in seq_along(rich)) { st <- birth_generation(st, 1, o0, t0, "DD"); rich[r] <- landscape_richness(st) }
ES_m1 <- sum(1 - (1 - st$pool$weight)^50)
cat(sprintf("     (m = 1, 50 trees: expected richness %.2f; simulated mean over 3,000 generations %.2f)\n", ES_m1, mean(rich)))
check("m = 1: mean richness within 2% of the sampling expectation", abs(mean(rich) / ES_m1 - 1) < 0.02, TRUE)

# immigrants never land in destroyed cells
st <- destroy_cells(init_landscape(modifyList(d, list(m = 1))), 1:40)
for (r in 1:3) st <- birth_generation(st, 1, make_offsets(5), make_target_table(10, make_offsets(5)), "DD")
check("m = 1: destroyed cells stay empty (NA), habitat cells stay full",
      c(all(is.na(st$trees[!st$habitat, ])), any(is.na(st$trees[st$habitat, ]))), c(TRUE, FALSE))

cat("\n--- 12. HPC run table (code/part3_design.R) ---\n")
source("code/part3_design.R")
rt <- make_run_table()
check("run table: 1,170 runs with unique ids 1..1170", c(nrow(rt), all(rt$run_id == seq_len(nrow(rt)))), c(1170, 1))
check("runs per block: main 450, each sensitivity block 180", as.vector(table(rt$block)), c(450, 180, 180, 180, 180))
check("each block: every scenario x pattern equally often", all(sapply(split(rt, rt$block), function(b) length(unique(table(b$scenario, b$mu)))) == 1), TRUE)
check("block settings: m = 0.03/0.01/0.1/0.03/0.03, k = 100/100/100/20/500",
      c(sapply(split(rt$m, rt$block), unique), sapply(split(rt$k, rt$block), unique)),
      c(0.03, 0.01, 0.1, 0.03, 0.03, 100, 100, 100, 20, 500))
check("paired seeds: SD, narrow, wide (and all mu) share a seed per block x replicate",
      all(tapply(rt$seed, paste(rt$block, rt$replicate), function(x) length(unique(x))) == 1), TRUE)
check("seeds differ between blocks and replicates", length(unique(rt$seed)), 50 + 4 * 20)
all_jobs <- unlist(lapply(1:n_jobs, job_runs, n_runs = nrow(rt), n_jobs = n_jobs))
check("20 jobs cover every run exactly once", c(length(all_jobs), length(unique(all_jobs)), all(sort(all_jobs) == rt$run_id)), c(1170, 1170, 1))
check("job 7 runs rows 7, 27, 47, ...", head(job_runs(7, nrow(rt), 20), 3), c(7, 27, 47))
check("jobs get 58 or 59 runs", range(sapply(1:n_jobs, function(j) length(job_runs(j, nrow(rt), n_jobs)))), c(58, 59))
check("run_settings: row 3 is DD wide, range 0.2-1.4, mu 1, m 0.03, k 100",
      { x <- run_settings(rt[3, ]); c(x$lambda_range, x$mu, x$m, x$k) }, c(0.2, 1.4, 1, 0.03, 100))
check("same seed -> SD and DD runs get identical pool abundances",
      { set.seed(rt$seed[1]); a <- init_landscape(modifyList(default_settings, run_settings(rt[1, ])))$pool$abundance
        set.seed(rt$seed[3]); b <- init_landscape(modifyList(default_settings, run_settings(rt[3, ])))$pool$abundance
        identical(a, b) }, TRUE)

cat(sprintf("\n%d passed, %d failed\n", n_pass, n_fail))

# Checks for the Part 3 functions in code/part3_model.R (design 6f)
#
# Run (from any directory):  source("code/test_part3.R")
#                       or:  Rscript code/test_part3.R
#
# Each check prints one line:  PASS/FAIL | what is checked | expected | got
# Takes about a minute (test 8 runs a small community to equilibrium).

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

s       <- default_settings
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
st <- st0
for (r in 1:5) st <- birth_generation(st, 0.01, offsets, tt, "DD")
labels_now <- unique(as.vector(st$trees))
check("next_label went up (immigrants arrived)", st$next_label > 76, TRUE)
check("no label >= next_label in the landscape", all(labels_now < st$next_label), TRUE)
check("every immigrant label 76..next_label-1 used once (no reuse)",
      all(st$lambda_of[76:(st$next_label - 1)] > 0), TRUE)
check("DD: all lambda values in (0, 1)", all(st$lambda_of[1:(st$next_label - 1)] > 0 &
                                             st$lambda_of[1:(st$next_label - 1)] <= 1), TRUE)
st_sd <- init_landscape(modifyList(s, list(dispersal = "SD")))
for (r in 1:3) st_sd <- birth_generation(st_sd, 0.01, offsets, tt, "SD")
check("SD: every lambda is 0.8", all(st_sd$lambda_of[1:(st_sd$next_label - 1)] == 0.8), TRUE)
check("lambda_init 'low' has median near 0.18", round(median(draw_lambda(1e4, "DD", how = "low")), 1), 0.2)
check("lambda_init 'high' has median near 0.82", round(median(draw_lambda(1e4, "DD", how = "high")), 1), 0.8)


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
small <- list(n_side = 3, n_trees = 10, nu = 0.05, max_gen = 5000)
bi <- run_burn_in(init_landscape(modifyList(s, small)), modifyList(s, small),
                  make_offsets(5), make_target_table(3, make_offsets(5)))
check("run_burn_in ends with the start forgotten, after > 0 generations",
      c(start_forgotten(bi$state), bi$burn_in > 0), c(TRUE, TRUE))
check("records have B + 1 rows (generations 0..B)", nrow(bi$records), bi$burn_in + 1)
check("max_gen error when the start can't be forgotten in time",
      inherits(try(run_burn_in(init_landscape(modifyList(s, list(n_side = 3, n_trees = 10, nu = 1e-6, max_gen = 3))),
                               modifyList(s, list(n_side = 3, n_trees = 10, nu = 1e-6, max_gen = 3)),
                               make_offsets(5), make_target_table(3, make_offsets(5))), silent = TRUE),
               "try-error"), TRUE)


cat("\n--- 8. reduction to Part 2 (1 cell of 100 trees, all seeds stay home) ---\n")
# one cell, window of size 1 (half_width = 0): every seed lands at home, so the model
# is Part 2's, except a seed can replace its own parent (a do-nothing step, chance 1/J).
# Per effective step the chance of a new species is nu' = nu / (nu + (1 - nu)(1 - 1/J)).
J <- 100; nu <- 0.1
nu_eff <- nu / (nu + (1 - nu) * (1 - 1 / J))
theta  <- nu_eff * (J - 1) / (1 - nu_eff)
ES     <- sum(theta / (theta + 0:(J - 1)))
one <- modifyList(s, list(n_side = 1, n_trees = J, half_width = 0, nu = nu, dispersal = "SD"))
o0 <- make_offsets(0); t0 <- make_target_table(1, o0)
st <- run_burn_in(init_landscape(one), one, o0, t0)$state
rich <- numeric(4000)
for (r in seq_along(rich)) { st <- birth_generation(st, nu, o0, t0, "SD"); rich[r] <- landscape_richness(st) }
cat(sprintf("     (theory E[S] = %.2f with nu' = %.4f; simulated mean over 4,000 generations = %.2f)\n",
            ES, nu_eff, mean(rich)))
check("mean richness within 1 species of E[S] (= 26.0)", abs(mean(rich) - ES) < 1, TRUE)


cat("\n--- 9. reproducibility and a complete small run ---\n")
tiny <- list(n_side = 5, n_trees = 10, nu = 0.05, k = 5, n_steps = 4, step_pct = 20, max_gen = 5000)
r1 <- run_one(tiny, seed = 7, verbose = FALSE)
r2 <- run_one(tiny, seed = 7, verbose = FALSE)
check("same seed -> identical records", identical(r1$records, r2$records), TRUE)
check("same seed -> identical species fates", identical(r1$species, r2$species), TRUE)
check("records cover generations 0..B + (n_steps + 1) * k", nrow(r1$records), r1$burn_in + 1 + 25)
check("% lost at the end = 80", tail(r1$records$pct_lost, 1), 80)
check("4 loss steps recorded", nrow(r1$steps), 4)
check("richness right after a step <= just before", all(r1$steps$richness_after <= r1$steps$richness_before), TRUE)
check("extinct species went extinct after B", all(is.na(r1$species$extinct_gen) | r1$species$extinct_gen > r1$burn_in), TRUE)
check("settings errors: nu = 0 stops", inherits(try(check_settings(modifyList(s, list(nu = 0))), silent = TRUE), "try-error"), TRUE)


cat(sprintf("\n%d passed, %d failed\n", n_pass, n_fail))

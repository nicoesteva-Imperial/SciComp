# Checks for the Part 2 functions in code/part2_neutral_model.R
#
# Run (from any directory):  source("code/test_part2.R")
#                       or:  Rscript code/test_part2.R
#
# Each check prints one line:  PASS/FAIL | what is checked | expected | got
# Add a new block here each time a new function is written.

# Go to the project root (same block as the other scripts).
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

run_part2 <- FALSE                     # load the functions only: skip the 50 s simulation
source("code/part2_neutral_model.R")   # loads the functions
rm(run_part2)                          # so sourcing the script afterwards runs it normally

n_pass <- 0
n_fail <- 0

# Prints one PASS/FAIL line comparing what we got with what we expected.
check <- function(description, got, expected) {
  ok <- isTRUE(all.equal(got, expected, check.attributes = FALSE))
  cat(sprintf("%s | %-55s | expected: %-15s | got: %s\n",
              if (ok) "PASS" else "FAIL", description,
              paste(expected, collapse = " "), paste(got, collapse = " ")))
  if (ok) n_pass <<- n_pass + 1 else n_fail <<- n_fail + 1
}


cat("\n--- init_community_max / init_community_min ---\n")
check("init_community_max(5)", init_community_max(5), 1:5)
check("init_community_min(5)", init_community_min(5), rep(1, 5))
check("init_community_min(100) has 100 entries", length(init_community_min(100)), 100)

cat("\n--- species_richness ---\n")
check("richness of c(1, 1, 2, 3, 3, 3)", species_richness(c(1, 1, 2, 3, 3, 3)), 3)
check("richness of the max start (J = 100)", species_richness(init_community_max(100)), 100)
check("richness of the min start (J = 100)", species_richness(init_community_min(100)), 1)

cat("\n--- species_abundance ---\n")
check("abundance of c(1, 1, 2, 3, 3, 3)", species_abundance(c(1, 1, 2, 3, 3, 3)), c(3, 2, 1))
check("abundance of the min start (J = 5)", species_abundance(init_community_min(5)), 5)
check("abundance of the max start (J = 4)", species_abundance(init_community_max(4)), c(1, 1, 1, 1))
check("abundances add up to J", sum(species_abundance(c(4, 4, 9, 2, 2, 2))), 6)

cat("\n--- octaves ---\n")
check("octaves of snapshot A (Q8)", octaves(c(20, 8, 5, 3, 2, 1, 1, 1)), c(3, 2, 1, 1, 1))
check("octaves of snapshot B (Q8), with a 0", octaves(c(40, 10, 6, 4, 3, 2, 1, 1, 1, 1)), c(4, 2, 2, 1, 0, 1))
check("one species of 100 is in octave 7", octaves(species_abundance(init_community_min(100))), c(0, 0, 0, 0, 0, 0, 1))
check("bin edges: 1, 2, 3, 4, 7, 8 -> 1 2 2 1", octaves(c(1, 2, 3, 4, 7, 8)), c(1, 2, 2, 1))

cat("\n--- neutral_step ---\n")
set.seed(1)
r <- neutral_step(init_community_min(10), 0.1, 11)
check("community still has 10 entries", length(r$community), 10)
check("next_label is 11 or 12", r$next_label %in% c(11, 12), TRUE)

r <- neutral_step(c(1, 1, 2, 3), 0, 4)
check("nu = 0: only labels 1, 2, 3 appear", all(r$community %in% c(1, 2, 3)), TRUE)
check("nu = 0: next_label stays 4", r$next_label, 4)
check("nu = 0: exactly one position changed at most", sum(r$community != c(1, 1, 2, 3)) <= 1, TRUE)

r <- neutral_step(c(1, 1, 2, 3), 1, 4)
check("nu = 1: the new label 4 appears", 4 %in% r$community, TRUE)
check("nu = 1: next_label becomes 5", r$next_label, 5)

# Many steps in a row: catches problems that only show up occasionally.
comm <- init_community_max(10)
next_label <- 11
for (i in 1:5000) {
  r <- neutral_step(comm, 0.1, next_label)
  comm <- r$community
  next_label <- r$next_label
}
check("5000 steps: no NA anywhere", any(is.na(comm)), FALSE)
check("5000 steps: community still has 10 entries", length(comm), 10)
check("5000 steps: every label is below next_label", all(comm < next_label), TRUE)

# With J = 2 the parent must always be the other individual.
comm <- c(1, 2)
same_as_other <- TRUE
for (i in 1:200) {
  r <- neutral_step(comm, 0, 3)
  if (r$community[1] != r$community[2]) same_as_other <- FALSE
  comm <- c(1, 2)
}
check("J = 2, nu = 0: newborn always copies the other one", same_as_other, TRUE)

cat("\n--- neutral_generation ---\n")
r <- neutral_generation(init_community_max(100), 0.1, 101)
check("community length stays 100 after a generation", length(r$community), 100)
r <- neutral_generation(init_community_max(100), 0, 101)
check("nu = 0: next_label does not change", r$next_label, 101)
r <- neutral_generation(init_community_max(10), 1, 11)
check("J = 10, nu = 1: 5 steps, so next_label 11 -> 16", r$next_label, 16)
r <- neutral_generation(init_community_max(11), 1, 12)
check("J = 11, nu = 1: ceiling(5.5) = 6 steps, so 12 -> 18", r$next_label, 18)
check("J = 1 stops with an error",
      inherits(try(neutral_generation(1, 0.1, 2), silent = TRUE), "try-error"), TRUE)

cat("\n--- neutral_time_series ---\n")
r <- neutral_time_series(init_community_max(20), 0.1, 50, 21)
check("50 generations give 51 richness values", length(r$richness), 51)
check("first value = J for the max start", r$richness[1], 20)
r <- neutral_time_series(init_community_min(20), 0.1, 50, 21)
check("first value = 1 for the min start", r$richness[1], 1)
r <- neutral_time_series(init_community_max(20), 0.1, 0, 21)
check("0 generations give just the starting value", r$richness, 20)
check("returns the final community too", length(r$community), 20)

cat("\n--- sum_vect ---\n")
check("Q8 example: (3,2,1,1,1) + (4,2,2,1,0,1)", sum_vect(c(3, 2, 1, 1, 1), c(4, 2, 2, 1, 0, 1)), c(7, 4, 3, 2, 1, 1))
check("order of inputs doesn't matter", sum_vect(c(4, 2, 2, 1, 0, 1), c(3, 2, 1, 1, 1)), c(7, 4, 3, 2, 1, 1))
check("equal lengths add normally", sum_vect(c(1, 2), c(3, 4)), c(4, 6))
check("empty + vector gives the vector", sum_vect(numeric(0), c(5, 1)), c(5, 1))
check("padding with zeros: (2) + (0,0,0)", sum_vect(2, numeric(3)), c(2, 0, 0))

# Returns TRUE if the code stops with an error.
gives_error <- function(code) inherits(try(code, silent = TRUE), "try-error")

cat("\n--- check_parameters ---\n")
check("defaults are accepted", check_parameters(100, 200, 0.1, 5), TRUE)
check("nu = 0 stops with an error (never forgets)", gives_error(check_parameters(100, 200, 0, 5)), TRUE)
check("nu above 1 stops with an error", gives_error(check_parameters(100, 200, 1.5, 5)), TRUE)
check("J = 1 stops with an error", gives_error(check_parameters(1, 200, 0.1, 5)), TRUE)
check("T_gen = 0 is accepted", check_parameters(100, 0, 0.1, 5), TRUE)
check("gap = 0 stops with an error", gives_error(check_parameters(100, 200, 0.1, 0)), TRUE)

cat("\n--- exact burn-in (forgetting time) ---\n")
set.seed(3)
r <- neutral_time_series(init_community_max(10), 0.5, 100, 11)
check("max start forgets within 100 generations (J = 10, nu = 0.5)", is.na(r$forget_gen), FALSE)
check("saved state has only new labels (>= 11)", all(r$forget_state$community >= 11), TRUE)
check("saved state has J individuals", length(r$forget_state$community), 10)
check("first_new_label is the starting counter", r$first_new_label, 11)
set.seed(3)                                           # same seed: the same run, stopped 1 generation early
r_short <- neutral_time_series(init_community_max(10), 0.5, r$forget_gen - 1, 11)
check("stopping just before forget_gen gives NA (same seed)", is.na(r_short$forget_gen), TRUE)
r <- neutral_time_series(init_community_min(10), 0.5, 100, 11)
check("min start also forgets (all labels become >= 11)", all(r$forget_state$community >= 11), TRUE)
r <- neutral_time_series(init_community_max(10), 0.5, 0, 11)
check("0 generations: not forgotten yet (NA)", is.na(r$forget_gen), TRUE)

cat("\n--- run_until_forgotten ---\n")
f <- run_until_forgotten(init_community_max(10), 0.5, 11, 11, 0, Sys.time() + 10, "test")
check("returns a forgetting generation of at least 1", f$forget_gen >= 1, TRUE)
check("its saved state has only new labels", all(f$forget_state$community >= 11), TRUE)
check("deadline already passed with tiny nu: stops with an error",
      gives_error(run_until_forgotten(init_community_max(10), 1e-9, 11, 11, 0, Sys.time() - 1, "test")), TRUE)
check("panel a stops with an error if its deadline has passed",
      gives_error(neutral_time_series(init_community_max(10), 0.1, 5, 11, Sys.time() - 1)), TRUE)

cat("\n--- coalescence_time / coalescence_reference ---\n")
set.seed(1)
times <- replicate(5000, coalescence_time(100, 0.1))
N <- 1:100
p <- (N / 100) * (0.1 + 0.9 * (N - 1) / 99)
expected <- sum(1 / p) / 50                                # equations 1-3: about 62.4 generations
check("every forgetting time is positive", all(times > 0), TRUE)
check(sprintf("mean of 5000 runs is within 2 of the formula (%.1f)", expected), abs(mean(times) - expected) < 2, TRUE)
# With nu = 1 a line ends the first time its own individual is the newborn
# (chance N/J per step), so the mean is 2 x (1 + 1/2 + ... + 1/J) generations.
times1 <- replicate(20000, coalescence_time(10, 1))
check(sprintf("nu = 1: mean matches 2 x (1 + 1/2 + ... + 1/10) = %.2f", 2 * sum(1 / (1:10))),
      abs(mean(times1) - 2 * sum(1 / (1:10))) < 0.1, TRUE)
cr <- coalescence_reference(100, 0.1, 50, 10)
check("stops at max_runs (50)", cr$n_runs, 50)
t0 <- Sys.time()
cr <- coalescence_reference(5000, 0.1, 1e6, 0.2)
check("stops at the time limit (0.2 s) before max_runs", cr$n_runs < 1e6 && seconds_since(t0) < 1, TRUE)

cat("\n--- equilibrium_octaves (time-based) ---\n")
set.seed(1)
start_comm <- neutral_time_series(init_community_max(50), 0.1, 100, 51)
t0 <- Sys.time()
eq <- equilibrium_octaves(start_comm$community, 0.1, start_comm$next_label, 0, 5, Sys.time() + 0.3)
check("takes snapshots until the deadline (0.3 s), not much longer", seconds_since(t0) < 0.6, TRUE)
check("reports how many snapshots it took (more than 1)", eq$n_snapshots > 1, TRUE)
check("average octaves add up to the average richness (positive)", sum(eq$octaves) > 0, TRUE)
eq <- equilibrium_octaves(start_comm$community, 0.1, start_comm$next_label, 3, 5, Sys.time() - 1)
check("deadline already passed: exactly 1 snapshot", eq$n_snapshots, 1)
check("one snapshot: SD is 0 for every class", all(eq$sd == 0), TRUE)

cat("\n--- standard deviation across snapshots ---\n")
eq <- equilibrium_octaves(start_comm$community, 0.1, start_comm$next_label, 0, 5, Sys.time() + 0.3)
check("one SD per octave class", length(eq$sd), length(eq$octaves))
check("SDs are never negative", all(eq$sd >= 0), TRUE)
check("classes do fluctuate between snapshots (some SD > 0)", any(eq$sd > 0), TRUE)
# A community that never changes (nu = 0, one species: every snapshot is identical) has SD 0
eq <- equilibrium_octaves(rep(1, 20), 0, 2, 0, 1, Sys.time() + 0.1)
check("identical snapshots (one species, nu = 0) give SD = 0", all(eq$sd == 0), TRUE)
# The running-total formula matches R's own sd() on the same snapshots
set.seed(4)
comm <- start_comm$community; nl <- start_comm$next_label; photos <- list()
for (s in 1:30) {
  for (g in 1:5) { r <- neutral_generation(comm, 0.1, nl); comm <- r$community; nl <- r$next_label }
  photos[[s]] <- octaves(species_abundance(comm))
}
len <- max(lengths(photos))
mat <- t(sapply(photos, function(o) c(o, rep(0, len - length(o)))))   # one row per snapshot
total    <- Reduce(sum_vect, photos)                                  # as in equilibrium_octaves
total_sq <- Reduce(sum_vect, lapply(photos, function(o) o^2))
sd_formula <- sqrt(pmax(0, (total_sq - 30 * (total / 30)^2) / 29))
check("running-total SD formula equals R's sd() (30 snapshots)", sd_formula, apply(mat, 2, sd))


cat(sprintf("\n%d passed, %d failed\n", n_pass, n_fail))

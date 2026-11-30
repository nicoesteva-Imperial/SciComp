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

source("code/part2_neutral_model.R")   # loads the functions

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


cat(sprintf("\n%d passed, %d failed\n", n_pass, n_fail))

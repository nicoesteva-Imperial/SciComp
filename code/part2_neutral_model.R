# Part 2: neutral model of an ecological community
#
# Panel a: species richness over time from two starting communities
#          (maximum richness and minimum richness).
# Panel b: average species abundance octaves at equilibrium, for both.
#
# Run (from any directory):  source("code/part2_neutral_model.R")
#                       or:  Rscript code/part2_neutral_model.R
# Output:  results/part2_neutral_model.pdf

# Go to the project root (the folder above code/), so the relative paths below
# work from any directory, whether this file is sourced or run with Rscript.
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})


# ---------------------------------------------------------------------------
# Parameters (change these; nothing below should need editing)
# ---------------------------------------------------------------------------
J     <- 100    # community size (number of individuals)
T_gen <- 200    # length of the panel a time series, in generations
nu    <- 0.1    # speciation rate
seed  <- 2026   # random seed, so the figure is reproduced exactly

n_snapshots <- 100   # panel b: number of equilibrium snapshots averaged (design Q7)
gap         <- 5     # panel b: generations between snapshots (design Q7)

set.seed(seed)   # once, here, before anything random (design question 11)


# ---------------------------------------------------------------------------
# Step 1: functions with no randomness
# ---------------------------------------------------------------------------

# Starting community with MAXIMUM richness: every individual is its own species.
# Input:  J, the community size
# Output: a vector of length J, e.g. J = 5 gives 1 2 3 4 5
init_community_max <- function(J) {
  return(1:J)
}

# Starting community with MINIMUM richness: every individual is the same species.
# Input:  J, the community size
# Output: a vector of length J, e.g. J = 5 gives 1 1 1 1 1
init_community_min <- function(J) {
  return(rep(1, J))
}

# Species richness: how many DIFFERENT species are in the community.
# Input:  community, a vector of species labels
# Output: one number, e.g. c(1, 1, 2, 3, 3, 3) gives 3
species_richness <- function(community) {
  return(length(unique(community)))
}

# Species abundances: how many individuals each species has, biggest first.
# Input:  community, a vector of species labels
# Output: a vector of counts, e.g. c(1, 1, 2, 3, 3, 3) gives 3 2 1
#         (species 3 has 3 individuals, species 1 has 2, species 2 has 1)
species_abundance <- function(community) {
  counts <- table(community)
  return(sort(as.numeric(counts), decreasing = TRUE))
}

# Octaves: how many species fall in each abundance class.
#   octave 1 = abundance 1, octave 2 = 2-3, octave 3 = 4-7, octave 4 = 8-15, ...
#   (octave n holds abundances from 2^(n-1) up to 2^n - 1)
# Input:  abundances, e.g. the output of species_abundance()
# Output: a vector of counts, e.g. abundances 20 8 5 3 2 1 1 1 give 3 2 1 1 1
octaves <- function(abundances) {
  octave_of_each <- floor(log2(abundances)) + 1
  return(tabulate(octave_of_each))
}



# ---------------------------------------------------------------------------
# Step 2: one neutral step (the first function with randomness)
# ---------------------------------------------------------------------------

# One neutral step: one individual dies and is replaced.
# Input:  community, nu (speciation rate), next_label (the next unused species label)
# Output: a list with the new community and the updated next_label
neutral_step <- function(community, nu, next_label) {
  J <- length(community)
  dead <- sample.int(J, 1)  # which individual dies
  parent <- sample.int(J-1, 1)  # which individual reproduces
  if (parent >= dead) {
    parent <- parent + 1  # skip over the dead individual's position
  }
  if (runif(1) < nu) {
    # speciation: the new individual is a new species
    community[dead] <- next_label
    next_label <- next_label + 1
  } else {
    # reproduction: the new individual is the same species as the parent
    community[dead] <- community[parent]
  }
  return(list(community = community, next_label = next_label))
}

# One generation: ceiling(J/2) neutral steps in a row (design question 4: round up).
# Input:  community, nu, next_label
# Output: a list with the community and next_label after the whole generation
neutral_generation <- function(community, nu, next_label) {
  if (length(community) < 2) {
    stop("The community needs at least 2 individuals (there must be a possible parent).")
  }
  n_steps <- ceiling(length(community) / 2)
  for (i in 1:n_steps) {
    result     <- neutral_step(community, nu, next_label)
    community  <- result$community
    next_label <- result$next_label
  }
  return(list(community = community, next_label = next_label))
}


# ---------------------------------------------------------------------------
# Step 3: many generations (panel a)
# ---------------------------------------------------------------------------

# Time series of species richness: runs `generations` generations and records
# richness at generation 0 (the start) and after every generation (design Q5),
# so the result has generations + 1 values.
# Input:  community, nu, generations, next_label
# Output: a list with
#           richness   - vector of length generations + 1
#           community  - the community after the last generation
#           next_label - the counter after the last generation
#         (the last two let panel b carry on from here, design Q9)
neutral_time_series <- function(community, nu, generations, next_label) {
    richness <- numeric(generations + 1)            # one slot per recording
  richness[1] <- species_richness(community)    # generation 0: the starting community
  for (g in seq_len(generations)) {
    result     <- neutral_generation(community,nu,next_label)
    community  <- result$community
    next_label <- result$next_label
    richness[g+1] <- species_richness(community)   # generation g goes in slot g + 1
  }
  return(list(richness = richness, community = community, next_label = next_label))
}


# ---------------------------------------------------------------------------
# Step 4: drawing panel a
# ---------------------------------------------------------------------------

# Panel a: species richness over time from both starting communities.
# Input:  richness_max - richness vector from the maximum-richness start
#         richness_min - richness vector from the minimum-richness start
#         (both of length generations + 1, from neutral_time_series)
#         nu           - speciation rate (only used in the subtitle)
# Output: draws the plot (nothing is returned)
plot_panel_a <- function(richness_max, richness_min, nu) {
  n_generations <- length(richness_max)-1
  generations <- 0:n_generations

  plot(generations, richness_max, type = "l", col = "red",
    ylim = c(0, max(richness_max, richness_min)),
    xlab = "Time (generations)", ylab = "Species richness")
  lines(generations,richness_min, col = "blue")
  title("Species richness over time")
  # subtitle built from the real values; richness_max[1] is J (the max start
  # has J species at generation 0), so it updates if the parameters change
  mtext(paste0("J = ", richness_max[1], ", nu = ", nu), side = 3, line = 0.4, cex = 0.9)
  
  legend("topright",
    legend = c("Maximum initial richness", "Minimum initial richness"),
    col = c("red","blue"), lty = 1, bty = "n")

  
}


# ---------------------------------------------------------------------------
# Step 5: panel b (average octaves at equilibrium)
# ---------------------------------------------------------------------------

# Adds two vectors of possibly different lengths, padding the shorter one
# with zeros at the END first (design Q8).
# Input:  x, y - two numeric vectors
# Output: their sum, as long as the longer one, e.g. c(3,2,1,1,1) and
#         c(4,2,2,1,0,1) give 7 4 3 2 1 1
sum_vect <- function(x, y) {
  longest <- max(length(x), length(y))
  x <- c(x, rep(0, longest - length(x)))
  y <- c(y, rep(0, longest - length(y)))
  return(x + y)
}

# Average octaves at equilibrium: carries on from a community, burns in,
# then takes snapshots `gap` generations apart and averages their octaves
# (design Q6, Q7, Q9).
# Input:  community, nu, next_label - where the run currently is
#         burn_in     - generations to run before the first snapshot
#         n_snapshots - how many snapshots to average
#         gap         - generations between snapshots
# Output: the average octave vector
equilibrium_octaves <- function(community, nu, next_label, burn_in, n_snapshots, gap) {
  for (g in seq_len(burn_in)){
    result <- neutral_generation(community, nu, next_label)
    community <- result$community
    next_label <- result$next_label
  }

  total <- numeric(0)
  for (s in seq_len(n_snapshots)) {
      for (s in seq_len(gap)) {
        result <- neutral_generation(community, nu, next_label)
        community <- result$community
        next_label <- result$next_label
    }
    photo <- octaves(species_abundance(community))
    total <- sum_vect(total, photo)
  }

  return(total/n_snapshots)
}





# Panel b: bar plot of the average octaves from both starting communities.
# Input:  octaves_max, octaves_min - average octave vectors (may differ in length)
# Output: draws the plot (nothing is returned)
plot_panel_b <- function(octaves_max, octaves_min) {
  
    # 1. same length
  n <- max(length(octaves_max), length(octaves_min))   # max(5, 5) = 5
  octaves_max <- sum_vect(octaves_max, numeric(n))     # 10.05 7.21 5.27 2.87 0.75 (already 5 long)
  octaves_min <- sum_vect(octaves_min, numeric(n))     #  9.93 7.24 5.48 2.98 0.68 (already 5 long)

  # 2. bar labels
  lower  <- 2^(0:(n - 1))                              # 2^0 2^1 2^2 2^3 2^4 = 1 2 4 8 16
  upper  <- 2^(1:n) - 1                                # 2^1-1 ... 2^5-1   = 1 3 7 15 31
  labels <- ifelse(lower == upper, lower, paste0(lower, "-", upper))
                                                       # "1" "2-3" "4-7" "8-15" "16-31"

  # 3. the bars
  barplot(rbind(octaves_max, octaves_min), beside = TRUE, col = c("red", "blue"),
          names.arg = labels, las = 2,
          xlab = "Species abundance (individuals)", ylab = "Mean number of species")

  # 4. title and legend
  title("Species abundance distribution at equilibrium")
  legend("topright", legend = c("Maximum initial richness", "Minimum initial richness"),
         fill = c("red", "blue"), bty = "n")
}


# ===========================================================================
# RUN: everything above only defines functions. This part uses them with the
# parameters at the top of the script and saves the figure.
# ===========================================================================

# Panel a: one run from each starting community. The counter starts at J + 1
# for both, so new species never reuse a starting label (design Q1).
run_max <- neutral_time_series(init_community_max(J), nu, T_gen, J + 1)
run_min <- neutral_time_series(init_community_min(J), nu, T_gen, J + 1)

# Save the figure (panel b will be added next to panel a later).
dir.create("results", showWarnings = FALSE)   # make results/ if it is missing
pdf("results/part2_neutral_model.pdf", width = 7, height = 5)
plot_panel_a(run_max$richness, run_min$richness, nu)
invisible(dev.off())   # close the PDF; invisible() stops it printing "null device 1"
cat("Saved results/part2_neutral_model.pdf\n")

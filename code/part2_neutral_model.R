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

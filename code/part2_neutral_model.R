# Part 2: neutral model of an ecological community
#
# Panel a: species richness over time from two starting communities
#          (maximum richness and minimum richness).
# Panel b: average species abundance octaves at equilibrium, for both.
#
# The burn-in is measured exactly in this run: the first generation in which
# no species from the starting community is left (in both runs). A coalescence
# estimate of the average burn-in is drawn as a reference line. Panel b then
# takes snapshots until the time budget (50 s in total) is used up, so the
# number of snapshots varies slightly between runs.
#
# Run (from any directory):  source("code/part2_neutral_model.R")
#                       or:  Rscript code/part2_neutral_model.R
# Output:  results/part2_neutral_model.pdf, plus messages reporting the numbers used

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
seed  <- 2026   # random seed: each seed is one simulation; change it to analyse another run
gap   <- 5      # panel b: generations between snapshots (design Q7)

time_total      <- 50     # seconds: the whole run must finish within this (the limit is 60)
coal_runs       <- 5000   # coalescence reference line: at most this many runs...
coal_time_limit <- 3      # ...or this many seconds, whichever comes first

set.seed(seed)   # once, here, before anything random (design question 11)


# ---------------------------------------------------------------------------
# Step 0: checking the parameters and measuring time
# ---------------------------------------------------------------------------

# Stops with a clear message if the parameters can't work.
# Input:  J, T_gen, nu, gap (the parameters above)
# Output: nothing if everything is fine; otherwise an error
check_parameters <- function(J, T_gen, nu, gap) {
  if (nu == 0) {
    stop("nu = 0 means there is no speciation, so the starting community is never ",
         "forgotten and no burn-in exists. Use a speciation rate above 0.")
  }
  if (nu < 0 || nu > 1) {
    stop("nu is a probability: it must be above 0 and at most 1.")
  }
  if (J < 2 || J != round(J)) {
    stop("J must be a whole number of at least 2 (a newborn needs a parent other ",
         "than the individual that died).")
  }
  if (T_gen < 0 || T_gen != round(T_gen)) {
    stop("T_gen must be a whole number of generations, 0 or more.")
  }
  if (gap < 1 || gap != round(gap)) {
    stop("gap must be a whole number of generations, 1 or more.")
  }
  invisible(TRUE)
}

# Seconds that have passed since a starting time (from Sys.time()).
seconds_since <- function(start) {
  return(as.numeric(difftime(Sys.time(), start, units = "secs")))
}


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
# Step 3: many generations (panel a) and the exact burn-in
# ---------------------------------------------------------------------------

# Time series of species richness: runs `generations` generations and records
# richness at generation 0 (the start) and after every generation (design Q5),
# so the result has generations + 1 values.
# It also finds the EXACT burn-in of this run: every label that exists at the
# start is below `next_label`, and every new species gets a label at or above
# it, so the start is completely forgotten at the first generation in which
# all labels are >= the starting value of next_label. The community at that
# generation is saved so panel b can start from it.
# Input:  community, nu, generations, next_label
#         deadline - a time (from Sys.time()); stop with an error if it passes
# Output: a list with
#           richness        - vector of length generations + 1
#           community       - the community after the last generation
#           next_label      - the counter after the last generation
#           first_new_label - the counter's starting value (labels >= this are new)
#           forget_gen      - generation when the start was forgotten (NA if not yet)
#           forget_state    - community and next_label at that generation (NULL if not yet)
neutral_time_series <- function(community, nu, generations, next_label, deadline = NULL) {
  first_new_label <- next_label                  # every label made from now on is >= this
  forget_gen   <- NA
  forget_state <- NULL

  richness <- numeric(generations + 1)           # one slot per recording
  richness[1] <- species_richness(community)     # generation 0: the starting community
  for (g in seq_len(generations)) {
    if (!is.null(deadline) && Sys.time() > deadline) {
      stop(sprintf("Panel a did not finish within the time budget (%d of %d generations done). ", g - 1, generations),
           "Use a smaller J or T_gen.")
    }
    result     <- neutral_generation(community, nu, next_label)
    community  <- result$community
    next_label <- result$next_label
    richness[g + 1] <- species_richness(community)   # generation g goes in slot g + 1

    # exact burn-in: the first generation with no starting species left
    if (is.na(forget_gen) && all(community >= first_new_label)) {
      forget_gen   <- g
      forget_state <- list(community = community, next_label = next_label)
    }
  }
  return(list(richness = richness, community = community, next_label = next_label,
              first_new_label = first_new_label,
              forget_gen = forget_gen, forget_state = forget_state))
}

# Carries a run on (recording nothing) until it has forgotten its start. Only
# needed when a run hasn't forgotten by the end of panel a.
# Input:  community, nu, next_label - where the run currently is
#         first_new_label - labels at or above this are new (from neutral_time_series)
#         generation      - the generation the run is currently at
#         deadline        - stop with an error if this time passes first
#         name            - which community, used in the error message
# Output: a list with forget_gen and forget_state (community and next_label)
run_until_forgotten <- function(community, nu, next_label, first_new_label,
                                generation, deadline, name) {
  while (!all(community >= first_new_label)) {
    if (Sys.time() > deadline) {
      stop(sprintf("The %s community had still not forgotten its starting species after %d generations, ",
                   name, generation),
           "when the time budget ran out. These parameters are too extreme for the time limit ",
           "(try a larger nu or a smaller J).")
    }
    result     <- neutral_generation(community, nu, next_label)
    community  <- result$community
    next_label <- result$next_label
    generation <- generation + 1
  }
  return(list(forget_gen = generation,
              forget_state = list(community = community, next_label = next_label)))
}


# ---------------------------------------------------------------------------
# Step 4: coalescence reference for the burn-in
# ---------------------------------------------------------------------------

# One coalescence run: how many generations back until every lineage of today's
# J individuals has ended in a speciation ("forgetting time").
# With N lines left, something happens to them in a step with probability
#   p_N = (N/J) * (nu + (1 - nu) * (N - 1) / (J - 1))      (equation 1)
# and the wait for it is geometric with mean 1 / p_N steps   (equation 2).
# Each event removes exactly one line, so a run is exactly J waits, one for each
# N = J, ..., 1, and the forgetting time is their sum         (equation 3).
# Input:  J, nu
# Output: one forgetting time, in generations (J/2 steps = 1 generation)
coalescence_time <- function(J, nu) {
  N <- 1:J                                                  # lines left: 1, 2, ..., J
  p <- (N / J) * (nu + (1 - nu) * (N - 1) / (J - 1))        # equation 1
  p <- pmin(p, 1)                                           # rounding can push N = J just above 1
  waits <- rgeom(J, p) + 1                                  # equation 2: steps until each event
  return(sum(waits) / (J / 2))                              # equation 3, in generations
}

# Average forgetting time over many coalescence runs (the reference line).
# Input:  J, nu
#         max_runs   - stop after this many runs...
#         time_limit - ...or after this many seconds, whichever comes first
# Output: a list with the mean forgetting time and how many runs were done
coalescence_reference <- function(J, nu, max_runs, time_limit) {
  start <- Sys.time()
  times <- numeric(max_runs)
  n_runs <- 0
  while (n_runs < max_runs && seconds_since(start) < time_limit) {
    n_runs <- n_runs + 1
    times[n_runs] <- coalescence_time(J, nu)
  }
  return(list(mean = mean(times[1:n_runs]), n_runs = n_runs))
}


# ---------------------------------------------------------------------------
# Step 5: drawing panel a
# ---------------------------------------------------------------------------

# Panel a: species richness over time from both starting communities.
# Input:  richness_max - richness vector from the maximum-richness start
#         richness_min - richness vector from the minimum-richness start
#         (both of length generations + 1, from neutral_time_series)
#         nu           - speciation rate (only used in the subtitle)
#         burn_in      - exact burn-in of this run (dashed line)
#         coal_mean    - coalescence mean forgetting time (dotted line)
#         coal_runs    - how many coalescence runs that mean is based on
# Output: draws the plot (nothing is returned)
plot_panel_a <- function(richness_max, richness_min, nu, burn_in, coal_mean, coal_runs) {
  n_generations <- length(richness_max)-1
  generations <- 0:n_generations

  plot(generations, richness_max, type = "l", col = "red",
    xlim = c(0, max(n_generations, burn_in, coal_mean)),
    ylim = c(0, max(richness_max, richness_min)),
    xlab = "Time (generations)", ylab = "Species richness")
  lines(generations,richness_min, col = "blue")
  abline(v = burn_in, lty = 2, col = "grey20")      # this run's exact burn-in
  abline(v = coal_mean, lty = 3, col = "grey20")    # coalescence average
  title("Species richness over time", line = 2.4)
  # subtitle built from the real values; richness_max[1] is J (the max start
  # has J species at generation 0), so it updates if the parameters change
  mtext(paste0("J = ", richness_max[1], ", nu = ", nu), side = 3, line = 1.0, cex = 0.8)
  mtext("a", side = 3, line = 2.4, adj = -0.12, font = 2, cex = 1.5)   # panel label

  legend("topright",
    legend = c("Maximum initial richness", "Minimum initial richness",
               paste0("Burn-in, this run (", burn_in, " gen.)"),
               paste0("Coalescence mean (", round(coal_mean), " gen., ",
                      format(coal_runs, big.mark = ","), " runs)")),
    col = c("red", "blue", "grey20", "grey20"), lty = c(1, 1, 2, 3),
    bg = "white", box.col = NA, inset = 0.02, cex = 0.85)   # white background so the vertical lines don't run through it
}


# ---------------------------------------------------------------------------
# Step 6: panel b (average octaves at equilibrium)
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

# Average octaves at equilibrium: carries on from a community, runs `burn_in`
# generations first (used to catch a run up to the shared burn-in), then takes
# a snapshot every `gap` generations until the deadline, and averages them
# (design Q6, Q7, Q9). At least one snapshot is always taken.
# Input:  community, nu, next_label - where the run currently is
#         burn_in  - generations to run before the first snapshot
#         gap      - generations between snapshots
#         deadline - keep taking snapshots until this time (from Sys.time())
# Output: a list with the average octave vector, its standard deviation across
#         snapshots (how much each class fluctuates at equilibrium), and the
#         number of snapshots
equilibrium_octaves <- function(community, nu, next_label, burn_in, gap, deadline) {
  for (g in seq_len(burn_in)) {
    result <- neutral_generation(community, nu, next_label)
    community <- result$community
    next_label <- result$next_label
  }

  total <- numeric(0)
  total_sq <- numeric(0)                       # running total of squared photos, for the SD
  n_snapshots <- 0
  while (n_snapshots == 0 || Sys.time() < deadline) {
    for (g in seq_len(gap)) {
      result <- neutral_generation(community, nu, next_label)
      community <- result$community
      next_label <- result$next_label
    }
    photo <- octaves(species_abundance(community))
    total <- sum_vect(total, photo)
    total_sq <- sum_vect(total_sq, photo^2)
    n_snapshots <- n_snapshots + 1
  }

  mean_octaves <- total / n_snapshots
  # standard deviation across snapshots: sqrt((sum of squares - n * mean^2) / (n - 1));
  # pmax(0, ...) guards against tiny negative values from rounding; one snapshot gives 0
  if (n_snapshots > 1) {
    sd_octaves <- sqrt(pmax(0, (total_sq - n_snapshots * mean_octaves^2) / (n_snapshots - 1)))
  } else {
    sd_octaves <- numeric(length(mean_octaves))
  }
  return(list(octaves = mean_octaves, sd = sd_octaves, n_snapshots = n_snapshots))
}

# Panel b: bar plot of the average octaves from both starting communities.
# Input:  octaves_max, octaves_min - average octave vectors (may differ in length)
#         n_max, n_min             - number of snapshots behind each average
#         gap                      - generations between snapshots
#         burn_in                  - generation of the first snapshot's starting point (B)
#         sd_max, sd_min           - standard deviations across snapshots (error bars)
# Output: draws the plot (nothing is returned)
plot_panel_b <- function(octaves_max, octaves_min, n_max, n_min, gap, burn_in, sd_max, sd_min) {
  # 1. same length (pad the shorter ones with zeros)
  n <- max(length(octaves_max), length(octaves_min))
  octaves_max <- sum_vect(octaves_max, numeric(n))
  octaves_min <- sum_vect(octaves_min, numeric(n))
  sd_max <- sum_vect(sd_max, numeric(n))
  sd_min <- sum_vect(sd_min, numeric(n))
  means <- rbind(octaves_max, octaves_min)             # row 1 = red bars, row 2 = blue bars
  sds   <- rbind(sd_max, sd_min)

  # 2. bar labels: "1", "2-3", "4-7", ...
  lower  <- 2^(0:(n - 1))                              # 1, 2, 4, 8, ...
  upper  <- 2^(1:n) - 1                                # 1, 3, 7, 15, ...
  labels <- ifelse(lower == upper, lower, paste0(lower, "-", upper))

  # 3. the bars, with +/- 1 SD error bars (cut off at 0: species can't be negative)
  x <- barplot(means, beside = TRUE, col = c("red", "blue"),
               names.arg = labels, las = 2,
               ylim = c(0, 1.15 * max(means + sds)),   # headroom above the tallest error bar
               ylab = "Mean number of species in class")
  # barplot returns the x position of every bar, in the same layout as `means`
  arrows(x, pmax(0, means - sds), x, means + sds, angle = 90, code = 3, length = 0.03, lwd = 0.8)
  title(xlab = "Individuals per species (abundance class)", line = 3.6)   # below the sideways labels

  # 4. title, subtitle, panel label and legend
  title("Species abundance distribution at equilibrium", line = 2.4)
  # subtitle from the actual run: totals over both runs (each snapshot = gap generations)
  big <- function(x) format(x, big.mark = ",")
  mtext(sprintf("One snapshot every %d generations after the burn-in (generation %s)", gap, big(burn_in)),
        side = 3, line = 1.2, cex = 0.8)
  mtext(sprintf("Total: %s snapshots covering %s generations",
                big(n_max + n_min), big((n_max + n_min) * gap)),
        side = 3, line = 0.3, cex = 0.8)
  mtext("b", side = 3, line = 2.4, adj = -0.12, font = 2, cex = 1.5)   # panel label
  legend("topright", legend = c(sprintf("Maximum initial richness (%s snapshots)", big(n_max)),
                                sprintf("Minimum initial richness (%s snapshots)", big(n_min)),
                                "Error bars: ± 1 SD across snapshots"),
         fill = c("red", "blue", NA), border = c("black", "black", NA), bty = "n", cex = 0.85)
}


# ===========================================================================
# RUN: everything above only defines functions. This part uses them with the
# parameters at the top of the script and saves the figure.
# (The test file sets run_part2 <- FALSE so it can load the functions without
# running the 50 s simulation; sourcing this file normally always runs it.)
# ===========================================================================
if (!exists("run_part2") || isTRUE(run_part2)) {

  start_time <- Sys.time()                     # stopwatch for the time budget
  deadline   <- start_time + time_total - 1    # keep about 1 s for drawing the PDF

  check_parameters(J, T_gen, nu, gap)
  cat(sprintf("Parameters: J = %d, T = %d, nu = %g, gap = %d, seed = %d, time budget = %g s\n",
              J, T_gen, nu, gap, seed, time_total))

  # 1. Coalescence reference: the average forgetting time over many runs.
  coal_start <- Sys.time()
  coal <- coalescence_reference(J, nu, coal_runs, coal_time_limit)
  cat(sprintf("Coalescence reference: mean forgetting time %.1f generations (%d runs, %.2f s)\n",
              coal$mean, coal$n_runs, seconds_since(coal_start)))

  # 2. Panel a: one run from each starting community. The counter starts at
  #    J + 1 for both, so new species never reuse a starting label (design Q1).
  run_max <- neutral_time_series(init_community_max(J), nu, T_gen, J + 1, deadline)
  run_min <- neutral_time_series(init_community_min(J), nu, T_gen, J + 1, deadline)

  # 3. Exact burn-in. A run that hasn't forgotten its start by T carries on until it has.
  if (is.na(run_max$forget_gen)) {
    f <- run_until_forgotten(run_max$community, nu, run_max$next_label, run_max$first_new_label,
                             T_gen, deadline, "maximum-richness")
    run_max$forget_gen   <- f$forget_gen
    run_max$forget_state <- f$forget_state
  }
  if (is.na(run_min$forget_gen)) {
    f <- run_until_forgotten(run_min$community, nu, run_min$next_label, run_min$first_new_label,
                             T_gen, deadline, "minimum-richness")
    run_min$forget_gen   <- f$forget_gen
    run_min$forget_state <- f$forget_state
  }
  B <- max(run_max$forget_gen, run_min$forget_gen)   # the later of the two runs
  cat(sprintf("Burn-in (exact, this run): maximum-richness run forgot at generation %d, minimum-richness run at %d -> B = %d\n",
              run_max$forget_gen, run_min$forget_gen, B))
  if (B <= T_gen) {
    cat(sprintf("Panel b photos start at generation %d (inside panel a, which runs to %d)\n", B, T_gen))
  } else {
    cat(sprintf("Panel b photos start at generation %d (after panel a, which ends at %d)\n", B, T_gen))
  }

  # 4. Panel b: both runs carry on from their saved state; the one that forgot
  #    earlier first catches up to B. The time left is split in half.
  time_left <- as.numeric(difftime(deadline, Sys.time(), units = "secs"))
  if (time_left <= 0) {
    stop(sprintf("No time left for panel b after %.1f s. These parameters are too slow ",
                 seconds_since(start_time)),
         "for the time limit (try a smaller J or T_gen).")
  }
  halfway <- Sys.time() + time_left / 2
  eq_max <- equilibrium_octaves(run_max$forget_state$community, nu, run_max$forget_state$next_label,
                                B - run_max$forget_gen, gap, halfway)
  eq_min <- equilibrium_octaves(run_min$forget_state$community, nu, run_min$forget_state$next_label,
                                B - run_min$forget_gen, gap, deadline)
  cat(sprintf("Panel b: %d snapshots (maximum-richness run) and %d (minimum-richness run), every %d generations\n",
              eq_max$n_snapshots, eq_min$n_snapshots, gap))

  # 5. Save the two-panel figure.
  dir.create("results", showWarnings = FALSE)   # make results/ if it is missing
  pdf("results/part2_neutral_model.pdf", width = 11, height = 4.8)
  par(mfrow = c(1, 2), mar = c(5.5, 4.5, 4.5, 1))   # 1 row, 2 panels; room for titles and labels
  plot_panel_a(run_max$richness, run_min$richness, nu, B, coal$mean, coal$n_runs)
  plot_panel_b(eq_max$octaves, eq_min$octaves, eq_max$n_snapshots, eq_min$n_snapshots, gap, B,
               eq_max$sd, eq_min$sd)
  invisible(dev.off())   # close the PDF; invisible() stops it printing "null device 1"
  cat(sprintf("Finished in %.1f s. Saved results/part2_neutral_model.pdf\n", seconds_since(start_time)))
}

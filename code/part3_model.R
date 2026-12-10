# Part 3: habitat loss in a spatial community with same vs different dispersal
#
# Question: how does variation in dispersal ability between species (DD vs SD)
# affect which species survive, and how fast species are lost, when cells of
# habitat disappear in a random, fractal or clustered pattern?
#
# Model (design: notes/Part3_Combined_design.md, section 6):
#   - 10 x 10 grid of cells, 50 trees per cell, closed edges (small world, 04/12)
#   - birth first (de Jager & Pos 2026): a random tree sends one seed to a cell
#     drawn from its dispersal kernel e^(-distance/lambda) over an 11 x 11 window;
#     a seed aimed at a destroyed or off-grid cell is lost; otherwise it replaces
#     a random tree in the target cell (zero-sum: n_trees = 50 trees per habitat cell)
#   - immigration from a neutral metacommunity (plan v4, 04/12): with probability
#     m per attempt, a species from a regional pool replaces a random tree in a
#     random habitat cell. The pool (theta = 50, 100,000 trees) is built with the
#     neutral sampling rule; a pool species arrives with probability proportional
#     to its pool abundance x lambda (de Jager & Pos 2026). No local speciation (nu).
#   - SD: every species has lambda = 0.8; DD: lambda ~ Uniform(0.6, 1.0), mean 0.8,
#     so SD and DD differ ONLY in the variation between species (plan v2, 04/12)
#   - start (de Jager & Pos 2026): every cell holds species 1..n_trees, one tree each
#   - exact burn-in: first generation with no starting species left (Part 2 rule;
#     start species have labels 1..n_start, pool species n_start + 1 onwards)
#   - habitat loss: round(i x 5% of cells) lost after step i, one step every
#     k generations; cells chosen by de Jager & Pos eq. 2 (mu = 1, 3, 5)
#
# This file only DEFINES functions. Use it with
#     source("code/part3_model.R")
# then call run_one(...) (see code/part3_pilot.R and code/part3_hpc.R).

# Go to the project root (the folder above code/), so the relative paths below
# work from any directory, whether this file is sourced or run with Rscript.
local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

# Reuse the Part 2 community functions. They are loaded into a separate
# environment so that Part 2's parameters (J, nu, seed, ...) and its
# set.seed() call don't leak into Part 3; only the functions are copied out.
local({
  p2 <- new.env()
  assign("run_part2", FALSE, envir = p2)          # load functions only, no simulation
  sys.source("code/part2_neutral_model.R", envir = p2)
  for (f in c("species_richness", "species_abundance", "octaves", "sum_vect")) {
    assign(f, get(f, envir = p2), envir = globalenv())
  }
})


# ---------------------------------------------------------------------------
# Default settings (one run). The pilot and HPC scripts change some of these.
# ---------------------------------------------------------------------------
default_settings <- list(
  n_side      = 10,      # grid is n_side x n_side cells (small world: shorter burn-in)
  n_trees     = 50,      # trees per habitat cell -> 5,000 trees in total
  half_width  = 5,       # dispersal window is (2 * half_width + 1)^2 = 11 x 11 cells
  m           = 0.03,    # probability per attempt that an immigrant from the pool arrives
  theta       = 50,      # pool diversity (fundamental biodiversity number; BCI: Hubbell 2001)
  pool_size   = 100000,  # trees in the metacommunity pool
  pool_weight = "lambda",  # arrival chance ~ abundance x lambda ("lambda") or abundance only ("abundance")
  dispersal   = "DD",    # "SD" (all lambda = lambda_sd) or "DD" (lambda ~ Uniform(lambda_range))
  lambda_sd   = 0.8,     # SD value (median DD value in de Jager & Pos 2026)
  lambda_range = c(0.6, 1.0),  # DD range, centred on lambda_sd (nearly neutral; plan v2)
  start       = "dejager",  # "dejager": species 1..n_trees in every cell; "max": every tree unique
  lambda_init = "mean",   # DD start species only: "mean" (all lambda_sd = 0.8, so no start species
                          # has an edge advantage that stops it being forgotten; 07/12), "uniform",
                          # "low" or "high" (bunched near either end of lambda_range; pilot only)
  mu          = 1,       # loss pattern: 1 random, 3 fractal, 5 clustered (eq. 2)
  k           = 100,     # generations between loss steps
  n_steps     = 19,      # number of loss steps (19 x 5% = 95%)
  step_pct    = 5,       # % of cells lost per step
  max_gen     = 20000    # burn-in must finish within this many generations
)


# ---------------------------------------------------------------------------
# Step 0: checking the settings
# ---------------------------------------------------------------------------

# Stops with a clear message if the settings can't work.
# Input:  a settings list (like default_settings)
# Output: nothing if everything is fine; otherwise an error
check_settings <- function(s) {
  if (s$m <= 0 || s$m > 1) {
    stop("m must be above 0 and at most 1: with m = 0 no pool species ever ",
         "arrive, so the starting community is never forgotten (no burn-in).")
  }
  if (s$theta <= 0) stop("theta must be above 0.")
  if (s$pool_size < 1 || s$pool_size != round(s$pool_size)) {
    stop("pool_size must be a whole number of at least 1.")
  }
  if (!s$pool_weight %in% c("lambda", "abundance")) {
    stop("pool_weight must be \"lambda\" or \"abundance\".")
  }
  if (!s$dispersal %in% c("SD", "DD")) stop("dispersal must be \"SD\" or \"DD\".")
  if (!s$start %in% c("dejager", "max")) stop("start must be \"dejager\" or \"max\".")
  if (!s$lambda_init %in% c("mean", "uniform", "low", "high")) {
    stop("lambda_init must be \"mean\", \"uniform\", \"low\" or \"high\".")
  }
  if (s$n_side < 1 || s$n_trees < 1 || s$half_width < 0) {
    stop("n_side and n_trees must be at least 1, half_width at least 0.")
  }
  r <- s$lambda_range
  if (length(r) != 2 || r[1] <= 0 || r[1] >= r[2] || s$lambda_sd < r[1] || s$lambda_sd > r[2]) {
    stop("lambda_range must be two numbers 0 < lower < upper, containing lambda_sd.")
  }
  if (s$mu < 1) stop("mu must be at least 1 (de Jager & Pos 2026, eq. 2).")
  if (s$n_steps * s$step_pct >= 100) stop("n_steps x step_pct must stay below 100%.")
  if (s$k < 1 || s$max_gen < 1) stop("k and max_gen must be at least 1.")
}


# ---------------------------------------------------------------------------
# Step 1: the grid and the dispersal kernel
# ---------------------------------------------------------------------------

# Cell numbers run 1..n_side^2, row by row: cell = (row - 1) * n_side + col.
# Input:  n_side (15)
# Output: data frame with columns cell, row, col (225 rows)
make_grid <- function(n_side) {
  cells <- seq_len(n_side^2)
  data.frame(cell = cells,
             row  = (cells - 1) %/% n_side + 1,
             col  = (cells - 1) %%  n_side + 1)
}

# All moves a seed can make inside the dispersal window, with their distances.
# Input:  half_width (5 -> an 11 x 11 window)
# Output: data frame with columns d_row, d_col, dist (121 rows; row 61 = stay home)
make_offsets <- function(half_width) {
  o <- expand.grid(d_col = -half_width:half_width, d_row = -half_width:half_width)
  o <- o[, c("d_row", "d_col")]
  o$dist <- sqrt(o$d_row^2 + o$d_col^2)
  o
}

# Probability of each move for a species with dispersal value lambda
# (de Jager & Pos 2026, eq. 1). Normalised over the WHOLE window, so seeds
# aimed at destroyed or off-grid cells keep their share (and are then lost).
# The constant 1 / (2 pi lambda^2) cancels in the normalisation.
# Input:  lambda (> 0), offsets (from make_offsets)
# Output: vector of 121 probabilities summing to 1
kernel_probs <- function(lambda, offsets) {
  w <- exp(-offsets$dist / lambda)
  w / sum(w)
}

# The cell a seed lands in, or NA if it falls off the grid (closed edges).
# Input:  cell, the move (d_row, d_col), n_side
# Output: target cell number, or NA
target_cell <- function(cell, d_row, d_col, n_side) {
  row <- (cell - 1) %/% n_side + 1 + d_row
  col <- (cell - 1) %%  n_side + 1 + d_col
  ifelse(row < 1 | row > n_side | col < 1 | col > n_side, NA,
         (row - 1) * n_side + col)
}

# Lookup table: target_table[cell, move] = target cell, or 0 if off the grid.
# Computed once so each birth step only needs one table lookup.
# Input:  n_side, offsets
# Output: integer matrix, n_side^2 rows x 121 columns
make_target_table <- function(n_side, offsets) {
  cells <- seq_len(n_side^2)
  tab <- sapply(seq_len(nrow(offsets)), function(m)
    target_cell(cells, offsets$d_row[m], offsets$d_col[m], n_side))
  tab <- matrix(as.integer(tab), nrow = length(cells))
  tab[is.na(tab)] <- 0L
  tab
}


# ---------------------------------------------------------------------------
# Step 2: the starting landscape
# ---------------------------------------------------------------------------

# Dispersal values for n new species.
# Input:  n, dispersal ("SD"/"DD"), lambda_sd (0.8), how ("mean"/"uniform"/"low"/"high"),
#         lambda_range (DD range, c(0.6, 1.0))
# Output: SD: n copies of lambda_sd. DD: n values in lambda_range; "uniform" is
#         spread evenly; "low"/"high" are bunched near the lower/upper end (de Jager
#         & Pos's sensitivity analysis: logit-normal, mean -1.5 or +1.5, SD 1,
#         rescaled into the range). Only the pilot uses "low"/"high". "mean" gives
#         every species lambda_sd (used for the start species by default).
draw_lambda <- function(n, dispersal, lambda_sd = 0.8, how = "uniform",
                        lambda_range = c(0.6, 1.0)) {
  if (dispersal == "SD" || how == "mean") return(rep(lambda_sd, n))
  u <- switch(how,
              uniform = runif(n),
              low     = plogis(rnorm(n, mean = -1.5, sd = 1)),
              high    = plogis(rnorm(n, mean =  1.5, sd = 1)))
  lambda_range[1] + (lambda_range[2] - lambda_range[1]) * u
}

# Abundances in a neutral metacommunity of pool_size trees (Ewens sampling, the
# "Chinese restaurant" rule; the same process as Part 2's coalescence, run forwards):
# trees are added one at a time; tree i is a new species with probability
# theta / (theta + i - 1), otherwise it copies the species of a random earlier tree.
# Expected number of species: sum over i of theta / (theta + i - 1) (about 381 for
# theta = 50 and 100,000 trees); about theta species have a single tree.
# Input:  theta (50), pool_size (100000)
# Output: integer vector of abundances, one per pool species (in order of appearance)
make_pool_abundances <- function(theta, pool_size) {
  i       <- seq_len(pool_size)
  is_new  <- runif(pool_size) < theta / (theta + i - 1)        # always TRUE for tree 1
  earlier <- floor(runif(pool_size) * (i - 1)) + 1             # a random earlier tree
  species <- integer(pool_size)
  n_sp    <- 0L
  for (t in i) {
    if (is_new[t]) {
      n_sp <- n_sp + 1L
      species[t] <- n_sp
    } else {
      species[t] <- species[earlier[t]]
    }
  }
  tabulate(species, nbins = n_sp)
}

# The metacommunity pool: one row per pool species.
# The abundances are drawn FIRST, so SD and DD runs with the same seed share them.
# Input:  settings list, first_label (the first pool label, n_start + 1)
# Output: data frame label, abundance, lambda, weight (arrival probabilities, sum 1)
make_pool <- function(s, first_label) {
  abundance <- make_pool_abundances(s$theta, s$pool_size)
  n_pool    <- length(abundance)
  lambda    <- draw_lambda(n_pool, s$dispersal, s$lambda_sd, "uniform", s$lambda_range)
  w         <- if (s$pool_weight == "lambda") abundance * lambda else abundance
  data.frame(label = first_label - 1L + seq_len(n_pool), abundance = abundance,
             lambda = lambda, weight = w / sum(w))
}

# Builds the landscape at generation 0.
# Input:  settings list
# Output: the "state", a list with
#   trees      n_cells x n_trees matrix of species labels (NA in destroyed cells)
#   habitat    TRUE/FALSE for each cell
#   lambda_of  lambda_of[label] = that species' dispersal value (start + pool species)
#   pool       the metacommunity pool (from make_pool)
#   first_new_label  labels >= this are pool species (burn-in rule)
init_landscape <- function(s) {
  n_cells <- s$n_side^2
  if (s$start == "dejager") {
    # every cell holds species 1..n_trees, one tree each (de Jager & Pos 2026)
    trees    <- matrix(rep(seq_len(s$n_trees), each = n_cells), nrow = n_cells)
    n_start  <- s$n_trees
  } else {
    # every tree is its own species (Part 2's maximum start)
    n_start  <- n_cells * s$n_trees
    trees    <- matrix(seq_len(n_start), nrow = n_cells)
  }
  storage.mode(trees) <- "integer"
  pool <- make_pool(s, n_start + 1L)                      # drawn first (same pool for SD and DD)
  lambda_of <- c(draw_lambda(n_start, s$dispersal, s$lambda_sd, s$lambda_init, s$lambda_range),
                 pool$lambda)
  list(trees = trees, habitat = rep(TRUE, n_cells), lambda_of = lambda_of,
       pool = pool, first_new_label = n_start + 1L)
}


# ---------------------------------------------------------------------------
# Step 3: birth steps and generations
# ---------------------------------------------------------------------------

# Runs n_attempts birth attempts (design 6b). One attempt:
#   - with probability m: a pool species (drawn with probability state$pool$weight)
#     replaces a random tree in a random habitat cell (immigration)
#   - otherwise: a random tree is the parent; its seed goes to a cell drawn from
#     its kernel; if that cell is destroyed or off the grid the seed is lost,
#     otherwise it replaces a random tree there
# All the steps happen inside one loop on local copies, so the tree matrix is not
# copied at every step. birth_step() below is this with n_attempts = 1.
# Input:  state, m, offsets, target_table, n_attempts, dispersal ("SD"/"DD"), lambda_sd
# Output: the updated state
birth_attempts <- function(state, m, offsets, target_table, n_attempts,
                           dispersal, lambda_sd = 0.8) {
  trees      <- state$trees
  habitat    <- state$habitat
  lambda_of  <- state$lambda_of
  n_trees    <- ncol(trees)
  hab_cells  <- which(habitat)
  n_hab      <- length(hab_cells)
  dist       <- offsets$dist
  n_moves    <- length(dist)

  # random numbers for all attempts drawn at once (faster than one at a time)
  immigrant <- runif(n_attempts) < m
  pool      <- state$pool
  arrivals  <- pool$label[sample.int(nrow(pool), sum(immigrant), replace = TRUE,
                                     prob = pool$weight)]         # who arrives, in order
  n_arrived <- 0L
  cell_a    <- hab_cells[sample.int(n_hab, n_attempts, replace = TRUE)]  # parent cell / immigrant cell
  slot_a    <- sample.int(n_trees, n_attempts, replace = TRUE)          # parent tree
  slot_b    <- sample.int(n_trees, n_attempts, replace = TRUE)          # tree that gets replaced
  u         <- runif(n_attempts)                                        # picks the move

  # SD: every species has the same kernel, so its cumulative probabilities are computed once
  cum_sd <- cumsum(kernel_probs(lambda_sd, offsets))

  for (a in seq_len(n_attempts)) {
    if (immigrant[a]) {
      n_arrived <- n_arrived + 1L
      trees[cell_a[a], slot_b[a]] <- arrivals[n_arrived]
    } else {
      species <- trees[cell_a[a], slot_a[a]]
      if (dispersal == "SD") {
        cum <- cum_sd
      } else {
        w   <- exp(-dist / lambda_of[species])
        cum <- cumsum(w) / sum(w)
      }
      move   <- min(findInterval(u[a], cum) + 1L, n_moves)
      target <- target_table[cell_a[a], move]
      if (target > 0L && habitat[target]) {     # else: the seed is lost
        trees[target, slot_b[a]] <- species
      }
    }
  }
  state$trees <- trees
  state
}

# One birth attempt (for tests and for following the logic step by step).
birth_step <- function(state, m, offsets, target_table, dispersal, lambda_sd = 0.8) {
  birth_attempts(state, m, offsets, target_table, 1, dispersal, lambda_sd)
}

# One generation = ceiling(trees alive / 2) attempts (as in Part 2). Seeds that
# are lost still count as attempts.
birth_generation <- function(state, m, offsets, target_table, dispersal, lambda_sd = 0.8) {
  n_alive <- sum(state$habitat) * ncol(state$trees)
  birth_attempts(state, m, offsets, target_table, ceiling(n_alive / 2), dispersal, lambda_sd)
}


# ---------------------------------------------------------------------------
# Step 4: habitat loss
# ---------------------------------------------------------------------------

# Cumulative number of cells lost after each step: round(i x n_cells x pct / 100),
# so the percentages stay exact (11, 22, 34, 45, ... 214 for 225 cells and 5%).
# Input:  n_cells, step_pct, n_steps
# Output: vector of length n_steps
loss_schedule <- function(n_cells, step_pct, n_steps) {
  round(seq_len(n_steps) * n_cells * step_pct / 100)
}

# The order in which cells are destroyed (de Jager & Pos 2026, eq. 2). The first
# cell is random; each next cell is drawn with weight proportional to the sum of
# (distance to each destroyed cell)^(-mu). The constant in eq. 2 cancels.
# mu = 1 is close to random, mu = 3 fractal, mu = 5 clustered.
# Input:  n_side, mu, n_lost (how many cells to order)
# Output: vector of n_lost cell numbers, no repeats
loss_order <- function(n_side, mu, n_lost) {
  g <- make_grid(n_side)
  d <- as.matrix(dist(g[, c("row", "col")]))      # distances between cell centres
  n_cells <- nrow(g)
  order  <- integer(n_lost)
  weight <- numeric(n_cells)                      # running sum of distance^(-mu)
  left   <- rep(TRUE, n_cells)
  for (i in seq_len(n_lost)) {
    if (i == 1) {
      pick <- sample.int(n_cells, 1)
    } else {
      cand <- which(left)
      pick <- cand[sample.int(length(cand), 1, prob = weight[cand])]
    }
    order[i]   <- pick
    left[pick] <- FALSE
    weight     <- weight + ifelse(left, d[, pick]^(-mu), 0)
  }
  order
}

# Destroys cells: they stop being habitat and all their trees die.
# Input:  state, cells to destroy
# Output: the updated state
destroy_cells <- function(state, cells) {
  state$habitat[cells] <- FALSE
  state$trees[cells, ] <- NA_integer_
  state
}


# ---------------------------------------------------------------------------
# Step 5: measuring the community
# ---------------------------------------------------------------------------

# Species in the whole landscape (habitat cells only).
# as.vector() matters: unique() on a MATRIX returns its unique ROWS, so without it
# the "richness" would be (distinct cells x n_trees) instead of the number of species.
landscape_richness <- function(state) {
  species_richness(as.vector(state$trees[state$habitat, ]))
}

# Average number of species per habitat cell.
mean_cell_richness <- function(state) {
  t <- state$trees[state$habitat, , drop = FALSE]
  mean(apply(t, 1, function(r) length(unique(r))))
}

# Average dispersal value over all living trees (each tree counts once).
mean_lambda <- function(state) {
  mean(state$lambda_of[state$trees[state$habitat, ]])
}

# TRUE when no species from the starting community is left (burn-in rule).
start_forgotten <- function(state) {
  all(state$trees[state$habitat, ] >= state$first_new_label)
}

# One row of the per-generation record.
record_row <- function(state, generation, phase, n_cells) {
  data.frame(generation = generation, phase = phase,
             pct_lost   = 100 * (1 - sum(state$habitat) / n_cells),
             richness   = landscape_richness(state),
             cell_richness = mean_cell_richness(state),
             mean_lambda   = mean_lambda(state))
}

# Every species alive now, with its dispersal value, number of trees and number
# of cells it occupies (the species whose fates are followed after the burn-in).
# Output: data frame with columns label, lambda, n_trees, n_cells, pool_abundance
#         (pool_abundance = the species' abundance in the pool; NA for start species)
species_snapshot <- function(state) {
  t      <- state$trees
  hab    <- which(state$habitat)
  labels <- as.vector(t[hab, ])
  cells  <- rep(hab, times = ncol(t))
  ab     <- table(labels)
  occ    <- table(unique(data.frame(cells, labels))$labels)
  lab    <- as.integer(names(ab))
  data.frame(label = lab, lambda = state$lambda_of[lab],
             n_trees = as.integer(ab), n_cells = as.integer(occ[names(ab)]),
             pool_abundance = state$pool$abundance[match(lab, state$pool$label)])
}


# ---------------------------------------------------------------------------
# Step 6: the two phases of a run
# ---------------------------------------------------------------------------

# Burn-in in intact habitat: generations until no starting species is left.
# Input:  state, settings, offsets, target_table
# Output: list(state at B, B, per-generation records from 0 to B)
run_burn_in <- function(state, s, offsets, target_table) {
  n_cells <- s$n_side^2
  rec <- vector("list", 1000)
  rec[[1]] <- record_row(state, 0, "burn_in", n_cells)
  g <- 0
  while (!start_forgotten(state)) {
    if (g >= s$max_gen) {
      stop(sprintf("The starting community was not forgotten within max_gen = %d generations ",
                   s$max_gen), "(m = ", s$m, "). Increase max_gen or m.")
    }
    state <- birth_generation(state, s$m, offsets, target_table, s$dispersal, s$lambda_sd)
    g <- g + 1
    if (g + 1 > length(rec)) rec <- c(rec, vector("list", 1000))
    rec[[g + 1]] <- record_row(state, g, "burn_in", n_cells)
  }
  list(state = state, burn_in = g, records = do.call(rbind, rec[seq_len(g + 1)]))
}

# Runs n more generations with no habitat loss, recording each one
# (used by the pilot to check that richness and mean lambda stay flat after B).
# Input:  state, settings, offsets, target_table, n, first generation number, phase label
# Output: list(state, records)
run_generations <- function(state, s, offsets, target_table, n, from_gen, phase) {
  rec <- vector("list", n)
  for (i in seq_len(n)) {
    state <- birth_generation(state, s$m, offsets, target_table, s$dispersal, s$lambda_sd)
    rec[[i]] <- record_row(state, from_gen + i, phase, s$n_side^2)
  }
  list(state = state, records = do.call(rbind, rec))
}

# Loss phase: k generations, then a loss step, repeated n_steps times, then k more
# generations (so every loss level gets k generations).
# Input:  state at B, B, settings, offsets, target_table, order (from loss_order)
# Output: list(
#   records  per-generation records from B + 1 to B + (n_steps + 1) * k,
#   steps    one row per step: generation, cells and % lost, richness just before,
#            immediately after, and k generations later (just before the next step),
#   species  the species alive at B with the generation they were FIRST absent from the
#            landscape (extinct_gen; NA = never absent) and present_end (TRUE if present
#            at the end: pool species can return by immigration),
#   state    the final state)
run_loss_phase <- function(state, B, s, offsets, target_table, order) {
  n_cells  <- s$n_side^2
  schedule <- loss_schedule(n_cells, s$step_pct, s$n_steps)
  tracked  <- species_snapshot(state)
  tracked$extinct_gen <- NA_integer_
  n_gen    <- (s$n_steps + 1) * s$k
  rec      <- vector("list", n_gen)
  steps    <- data.frame(step = seq_len(s$n_steps), generation = NA_integer_,
                         cells_lost = schedule, pct_lost = 100 * schedule / n_cells,
                         richness_before = NA_integer_, richness_after = NA_integer_,
                         richness_end = NA_integer_)
  lost_so_far <- 0
  for (i in seq_len(n_gen)) {
    g <- B + i
    state <- birth_generation(state, s$m, offsets, target_table, s$dispersal, s$lambda_sd)

    # which tracked species are gone now (record the first generation only)
    present <- tabulate(state$trees[state$habitat, ], nbins = length(state$lambda_of))
    gone    <- is.na(tracked$extinct_gen) & present[tracked$label] == 0
    tracked$extinct_gen[gone] <- g

    # loss step at the end of every k-th generation (not after the last interval)
    step <- i / s$k
    if (step == round(step) && step <= s$n_steps) {
      if (step > 1) steps$richness_end[step - 1] <- landscape_richness(state)
      steps$generation[step]      <- g
      steps$richness_before[step] <- landscape_richness(state)
      state <- destroy_cells(state, order[(lost_so_far + 1):schedule[step]])
      lost_so_far <- schedule[step]
      steps$richness_after[step]  <- landscape_richness(state)
      gone <- is.na(tracked$extinct_gen) &
        tabulate(state$trees[state$habitat, ], nbins = length(state$lambda_of))[tracked$label] == 0
      tracked$extinct_gen[gone] <- g      # killed directly by the loss
    }
    rec[[i]] <- record_row(state, g, "loss", n_cells)
  }
  steps$richness_end[s$n_steps] <- landscape_richness(state)
  tracked$present_end <- tabulate(state$trees[state$habitat, ],
                                  nbins = length(state$lambda_of))[tracked$label] > 0
  list(records = do.call(rbind, rec), steps = steps, species = tracked, state = state)
}


# ---------------------------------------------------------------------------
# Step 7: one complete run
# ---------------------------------------------------------------------------

# Builds the landscape, runs the burn-in and the loss phase, and returns everything.
# Input:  settings (list; missing entries are taken from default_settings), seed
# Output: list(settings, seed, burn_in, records, steps, species, pool, loss_order, seconds)
run_one <- function(settings = list(), seed = 1, verbose = TRUE) {
  s <- modifyList(default_settings, settings)
  check_settings(s)
  set.seed(seed)
  t0 <- proc.time()[["elapsed"]]
  offsets      <- make_offsets(s$half_width)
  target_table <- make_target_table(s$n_side, offsets)

  state <- init_landscape(s)
  bi    <- run_burn_in(state, s, offsets, target_table)
  t_burn <- proc.time()[["elapsed"]] - t0
  if (verbose) cat(sprintf("Burn-in: start forgotten at generation B = %d (%.0f s)\n",
                           bi$burn_in, t_burn))

  n_lost <- max(loss_schedule(s$n_side^2, s$step_pct, s$n_steps))
  order  <- loss_order(s$n_side, s$mu, n_lost)
  lp     <- run_loss_phase(bi$state, bi$burn_in, s, offsets, target_table, order)
  secs   <- proc.time()[["elapsed"]] - t0
  if (verbose) cat(sprintf("Loss phase: %d steps of %g%%, k = %d; final richness %d; total %.0f s\n",
                           s$n_steps, s$step_pct, s$k,
                           tail(lp$records$richness, 1), secs))

  list(settings = s, seed = seed, burn_in = bi$burn_in,
       records = rbind(bi$records, lp$records), steps = lp$steps,
       species = lp$species, pool = state$pool, loss_order = order,
       seconds = c(burn_in = t_burn, total = secs))
}

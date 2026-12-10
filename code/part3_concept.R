# Part 3: CONCEPTUAL DIAGRAM for the report (Fig. 1)
#
# Panel a (model): the landscape and one cell, one birth attempt, dispersal
#   kernels for the shortest, SD and longest lambda, and the three loss patterns.
#   Kernels and loss patterns are drawn with the model's own functions
#   (kernel_probs, loss_order), so the pictures match the simulation.
# Panel b (workflow): pilots -> choices -> HPC runs -> responses -> answer.
#
#   Rscript code/part3_concept.R   # -> results/part3_concept.pdf (landscape)
#                                  #    + results/part3_concept_vertical.pdf (portrait)
#                                  #    + PNG copies of both in notes/images/

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})
source("code/part3_model.R")

out_pdf <- "results/part3_concept.pdf"
out_png <- "notes/images/part3_concept.png"
vert_pdf <- "results/part3_concept_vertical.pdf"        # portrait version
vert_png <- "notes/images/part3_concept_vertical.png"

s        <- default_settings
habitat  <- "#7baf43"
lost     <- "#4a4a4a"
gold     <- "#f9a825"
cols     <- c(SD = "#2e7d32", DD_narrow = "#1565c0", DD_wide = "#c2410c")   # as in part3_figure.R
heat     <- colorRampPalette(c("#ffffff", "#fdd49e", "#fc8d59", "#b30000"))(100)

# A box with centred text (coordinates in the current plot window)
box <- function(x, y, w, h, txt, fill = "#eef3fb", border = "#4a6fa5", cex = 0.72, font = 1) {
  rect(x - w / 2, y - h / 2, x + w / 2, y + h / 2, col = fill, border = border, lwd = 1.1)
  text(x, y, txt, cex = cex, font = font)
}
arrow <- function(x0, y0, x1, y1, ...) arrows(x0, y0, x1, y1, length = 0.06, lwd = 1, col = "#444444", ...)
label <- function(txt) title(main = txt, adj = 0, cex.main = 0.95, font.main = 2, line = 0.3)

# A 10 x 10 map of habitat (TRUE) / destroyed (FALSE) cells, lower-left corner at (x0, y0)
draw_map <- function(is_habitat, x0, y0, size, n_side = s$n_side) {
  g <- make_grid(n_side)
  u <- size / n_side
  rect(x0 + (g$col - 1) * u, y0 + (n_side - g$row) * u, x0 + g$col * u, y0 + (n_side - g$row + 1) * u,
       col = ifelse(is_habitat, habitat, lost), border = "white", lwd = 0.4)
  rect(x0, y0, x0 + size, y0 + size, border = "black", lwd = 1.4)        # closed edges
}
habitat_after <- function(mu, n_lost, seed) {
  set.seed(seed)
  h <- rep(TRUE, s$n_side^2)
  h[loss_order(s$n_side, mu, n_lost)] <- FALSE
  h
}

# ---- a1: landscape and one cell -------------------------------------------
panel_landscape <- function() {
  par(mar = c(0.5, 0.5, 1.6, 0.5))
  plot.new(); plot.window(c(0, 16.5), c(-2.6, 10.4), asp = 1)
  label("a  Model")
  h <- habitat_after(mu = 5, n_lost = 30, seed = 3)
  draw_map(h, 0, 0, 10)
  zr <- 4; zc <- 9                                          # highlighted habitat cell
  if (!h[(zr - 1) * 10 + zc]) zc <- which(h[(zr - 1) * 10 + 1:10])[1]
  hx <- zc - 1; hy <- 10 - zr
  rect(hx, hy, hx + 1, hy + 1, border = gold, lwd = 2.2)
  zx <- 11.3; zy <- 2.2; zw <- 4.6; zh <- 7.2              # zoom box: 50 trees, 5 x 10
  segments(hx + 1, hy + 1, zx, zy + zh, col = gold); segments(hx + 1, hy, zx, zy, col = gold)
  rect(zx, zy, zx + zw, zy + zh, border = gold, lwd = 2.2, col = "white")
  set.seed(8)
  tree_cols <- sample(c("#1b9e77", "#d95f02", "#7570b3", "#e7298a", "#66a61e", "#e6ab02", "#a6761d"),
                      50, replace = TRUE, prob = c(8, 6, 5, 3, 2, 1, 1))
  xy <- expand.grid(i = 1:5, j = 1:10)
  points(zx + (xy$i - 0.5) * zw / 5, zy + (xy$j - 0.5) * zh / 10, pch = 19, cex = 0.75, col = tree_cols)
  text(zx + zw / 2, zy - 0.6, "one cell: 50 trees\n(colour = species)", cex = 0.62, adj = c(0.5, 1))
  text(0, -0.55, paste0("10 × 10 cells, 5,000 trees; zero-sum.\n",
                        "Closed edges: a reserve in unsuitable land.\n",
                        "Green = habitat, grey = destroyed (30% shown)."),
       cex = 0.62, adj = c(0, 1))
}

# ---- a2: one birth attempt -------------------------------------------------
panel_birth <- function() {
  par(mar = c(0.5, 0.5, 1.6, 0.5))
  plot.new(); plot.window(c(0, 10), c(0, 10))
  label("One birth attempt (2,500 per generation, intact)")
  box(5, 9.1, 5.4, 1.0, "random tree in a habitat cell", fill = "#f2f2f2", border = "#777777")
  arrow(3.9, 8.6, 2.6, 7.35); arrow(6.1, 8.6, 7.4, 7.35)
  text(2.65, 8.15, "prob. m = 0.03", cex = 0.62, font = 3, adj = 1)
  text(7.35, 8.15, "prob. 1 − m", cex = 0.62, font = 3, adj = 0)
  box(2.45, 6.3, 4.6, 2.0, paste0("IMMIGRANT replaces it:\n",
                                  "species from a neutral pool\n",
                                  "(θ = 50, 100,000 trees);\n",
                                  "chance ∝ abundance × λ"),
      fill = "#e3f2fd", border = "#1565c0")
  box(7.55, 6.3, 4.6, 2.0, paste0("BIRTH: it sends a seed\n",
                                  "to a cell drawn from its\n",
                                  "kernel P ∝ e^(−d/λ)\n",
                                  "(11 × 11 window)"),
      fill = "#e8f5e9", border = "#2e7d32")
  arrow(6.5, 5.3, 5.3, 4.05); arrow(8.6, 5.3, 8.6, 4.05)
  box(4.9, 3.3, 3.6, 1.4, "destroyed or\noff the grid:\nseed LOST", fill = "#fdecea", border = "#c62828")
  box(8.6, 3.3, 2.6, 1.4, "habitat:\nreplaces a\nrandom tree", fill = "#e8f5e9", border = "#2e7d32")
  text(0.2, 1.4, paste0("Species differ only in λ (dispersal):\n",
                        "long dispersers send more seeds to destroyed cells and off the grid."),
       cex = 0.64, adj = c(0, 0.5), font = 3)
}

# ---- a3: dispersal kernels -------------------------------------------------
panel_kernels <- function() {
  par(mar = c(0.5, 0.5, 1.6, 0.5))
  plot.new(); plot.window(c(0, 3 * 11 + 4), c(-11, 13), asp = 1)
  label("Dispersal: where seeds land")
  off <- make_offsets(s$half_width)
  lams <- c(0.2, 0.8, 1.4)
  P <- lapply(lams, kernel_probs, offsets = off)
  pmax_all <- max(unlist(P)[unlist(P) < max(unlist(P))])    # scale to the largest non-home share
  for (i in seq_along(lams)) {
    p  <- P[[i]]
    x0 <- (i - 1) * 13
    idx <- pmin(100, 1 + floor(99 * sqrt(pmin(p, pmax_all) / pmax_all)))
    rect(x0 + off$d_col + 5, off$d_row + 5, x0 + off$d_col + 6, off$d_row + 6,
         col = heat[idx], border = "grey88", lwd = 0.3)
    rect(x0, 0, x0 + 11, 11, lwd = 0.8)
    text(x0 + 5.5, 12.1, bquote(lambda == .(lams[i])), cex = 0.72, font = 2)
    home <- p[off$d_row == 0 & off$d_col == 0]
    text(x0 + 5.5, -0.9, sprintf("%.0f%% stay home\nmean %.2f cells", 100 * home, sum(p * off$dist)),
         cex = 0.58, adj = c(0.5, 1))
  }
  yy <- c(-5.4, -7.6, -9.8)
  txt <- c("SD: every species λ = 0.8",
           "DD narrow: λ ~ Uniform(0.6, 1.0)",
           "DD wide: λ ~ Uniform(0.2, 1.4)")
  for (i in 1:3) {
    segments(1, yy[i], 4, yy[i], col = cols[i], lwd = 3)
    text(5, yy[i], txt[i], cex = 0.64, adj = 0, col = cols[i], font = 2)
  }
  text(37, -7.6, "same mean\n(0.8): only the\nvariation differs", cex = 0.58, adj = c(1, 0.5), font = 3)
}

# ---- a4: habitat loss ------------------------------------------------------
panel_loss <- function() {
  par(mar = c(0.5, 0.5, 1.6, 0.5))
  plot.new(); plot.window(c(0, 3 * 10 + 4), c(-9, 12.5), asp = 1)
  label("Habitat loss (50% shown)")
  mus <- c(random = 1, fractal = 3, clustered = 5)
  for (i in 1:3) {
    x0 <- (i - 1) * 12
    draw_map(habitat_after(mus[i], 50, seed = 1), x0, 0, 10)   # seed 1: typical clumping for each mu
    text(x0 + 5, 11.2, sprintf("μ = %d: %s", mus[i], names(mus)[i]), cex = 0.66, font = 2)
  }
  text(0, -1.0, paste0("5% of cells lost every k = 100 generations, 19 steps to 95%.\n",
                       "Next cell weighted by Σ (distance to destroyed cells)^−μ.\n",
                       "Destroyed cells: all trees die; never recover."),
       cex = 0.62, adj = c(0, 1))
}

# ---- b: workflow -----------------------------------------------------------
# across = FALSE: one column of boxes (landscape page, panel b on the right)
# across = TRUE:  two rows of boxes, read left to right then back (portrait page, panel b below)
panel_workflow <- function(across = FALSE) {
  par(mar = c(0.5, 0.5, 1.6, 0.5))
  fills <- c(pilot = "#fdecea", choice = "#e3f2fd", main = "#eef3fb", out = "#f3e5f5")
  bord  <- c(pilot = "#c62828", choice = "#1565c0", main = "#4a6fa5", out = "#6a1b9a")
  steps <- list(
    list("pilot",  "Pilot 1: with rare speciation only,\none DD species took over (62–98%)"),
    list("choice", "Immigration from a neutral pool;\nm = 0.03 chosen from 0.01, 0.03, 0.1"),
    list("pilot",  "Pilot 2 (90 runs): start forgotten by\nburn-in B (median 214–302 gen.);\n87% of delayed losses within 100 gen."),
    list("choice", "Burn-in B measured in every run;\nk = 100 generations between steps"),
    list("main",   paste0("Main runs, Imperial HPC\n",
                          "(20 PBS array jobs, 1,170 runs):\n",
                          "3 dispersal scenarios × 3 patterns\n",
                          "× 50 replicates = 450 runs\n",
                          "+ sensitivity: m = 0.01, 0.1;\n",
                          "k = 20, 500")),
    list("main",   paste0("Each run: burn-in, then 19 loss steps.\n",
                          "Recorded: richness before, right after\n",
                          "and 100 gen. after each step;\n",
                          "mean λ; each species' fate")),
    list("out",    paste0("Answer:\n",
                          "• how many species are lost\n",
                          "• how quickly (immediate vs delayed)\n",
                          "• which dispersers survive\n",
                          "• does the loss pattern matter"))
  )
  if (!across) {
    plot.new(); plot.window(c(0, 10), c(0, 20))
    pos <- data.frame(x = 5, y = c(19.0, 17.1, 15.0, 12.8, 10.0, 6.75, 3.6), w = 9.2,
                      h = c(1.3, 1.3, 1.6, 1.3, 2.6, 2.1, 2.4))
    txt_cex <- 0.66
    leg <- c(0.4, 1.9)
  } else {
    plot.new(); plot.window(c(0, 20), c(0, 10))
    pos <- data.frame(x = c(2.5, 7.5, 12.5, 17.5, 17.5, 12.5, 7.5),
                      y = c(7.7, 7.7, 7.7, 7.7, 2.6, 2.6, 2.6), w = 4.7,
                      h = c(2.9, 2.9, 2.9, 2.9, 4.4, 4.4, 4.4))
    txt_cex <- 0.64
    leg <- c(0.1, 3.4)
  }
  label("b  Workflow")
  for (i in seq_along(steps)) {
    box(pos$x[i], pos$y[i], pos$w[i], pos$h[i], steps[[i]][[2]],
        fill = fills[steps[[i]][[1]]], border = bord[steps[[i]][[1]]], cex = txt_cex)
  }
  for (i in seq_len(length(steps) - 1)) {                    # arrows between box edges
    a <- pos[i, ]; b <- pos[i + 1, ]
    if (a$x == b$x) {                                          # same column: downwards
      arrow(a$x, a$y - a$h / 2, b$x, b$y + b$h / 2)
    } else {                                                   # same row: left or right
      dir <- sign(b$x - a$x)
      arrow(a$x + dir * a$w / 2, a$y, b$x - dir * b$w / 2, b$y)
    }
  }
  legend(leg[1], leg[2], c("pilot finding", "design choice", "main runs", "responses"),
         fill = fills, border = bord, bty = "n", cex = 0.6, ncol = if (across) 1 else 2)
}

# Landscape: panel a in a 2 x 2 block, panel b as a column on the right.
# Portrait (vertical = TRUE): panel a in a 2 x 2 block, panel b below it.
draw_concept <- function(vertical = FALSE) {
  if (!vertical) {
    layout(matrix(c(1, 2, 5,
                    3, 4, 5), nrow = 2, byrow = TRUE), widths = c(1, 1, 0.78), heights = c(1.05, 1))
  } else {
    layout(matrix(c(1, 2,
                    3, 4,
                    5, 5), nrow = 3, byrow = TRUE), heights = c(1.05, 1, 0.72))
  }
  par(family = "sans")
  panel_landscape(); panel_birth(); panel_kernels(); panel_loss(); panel_workflow(across = vertical)
}

cairo_pdf(out_pdf, width = 9.5, height = 5.9); draw_concept(); invisible(dev.off())
png(out_png, width = 9.5, height = 5.9, units = "in", res = 220); draw_concept(); invisible(dev.off())
cairo_pdf(vert_pdf, width = 7.2, height = 9.2); draw_concept(vertical = TRUE); invisible(dev.off())
png(vert_png, width = 7.2, height = 9.2, units = "in", res = 220); draw_concept(vertical = TRUE); invisible(dev.off())
cat("Saved", out_pdf, out_png, vert_pdf, "and", vert_png, "\n")

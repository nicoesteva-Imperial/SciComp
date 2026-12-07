# Part 3 main runs: FIGURES (design notes section 12, 07/12)
#
# Reads part3_analysis.rda (code/part3_analysis.R) and draws:
#   main figure (2 x 3): a-c % species remaining vs % habitat lost (random, fractal, clustered)
#                        d   immediate vs delayed losses by 95%
#                        e   mean lambda of the trees vs % lost (DD)
#                        f   proportion of species surviving vs their lambda (DD)
#   supplementary S1:    % species remaining at 95% loss vs m and vs k
#
#   Rscript code/part3_figure.R                          # results/ -> results/part3_figure.pdf, _S1.pdf
#                                                        #   + notes/images/part3_results.png
#   Rscript code/part3_figure.R sandbox/part3_hpc_test   # smoke test -> files in that folder

local({
  f <- unlist(lapply(sys.frames(), function(e) e$ofile))   # set by source()
  if (is.null(f)) f <- sub("^--file=", "", grep("^--file=", commandArgs(FALSE), value = TRUE))  # set by Rscript
  if (length(f) > 0) setwd(dirname(dirname(normalizePath(tail(f, 1)))))
  if (!dir.exists("code")) stop("Could not find the project root: setwd() to the SCSE folder and retry.")
})

args   <- commandArgs(trailingOnly = TRUE)
in_dir <- if (length(args) >= 1) args[1] else "results"
load(file.path(in_dir, "part3_analysis.rda"))
main_pdf <- file.path(in_dir, "part3_figure.pdf")
s1_pdf   <- file.path(in_dir, "part3_figure_S1.pdf")
main_png <- if (in_dir == "results") "notes/images/part3_results.png" else file.path(in_dir, "part3_figure.png")

cols   <- c(SD = "#2e7d32", DD_narrow = "#1565c0", DD_wide = "#c2410c")
labels <- c(SD = "SD (all 0.8)", DD_narrow = "DD narrow U(0.6, 1.0)", DD_wide = "DD wide U(0.2, 1.4)")
ltys   <- c(random = 1, fractal = 2, clustered = 3)
patterns <- c("random", "fractal", "clustered")
mu_of    <- c(random = 1, fractal = 3, clustered = 5)
alpha  <- function(col, a) adjustcolor(col, alpha.f = a)
ribbon <- function(x, lo, hi, col) {
  ok <- !is.na(lo) & !is.na(hi)
  if (sum(ok) >= 2) polygon(c(x[ok], rev(x[ok])), c(lo[ok], rev(hi[ok])), col = alpha(col, 0.18), border = NA)
}
panel_title <- function(txt) title(main = txt, adj = 0, cex.main = 1, font.main = 2, line = 0.8)

draw_main <- function() {
  par(mfrow = c(2, 3), mar = c(4.4, 4.6, 2.6, 1), mgp = c(2.6, 0.7, 0), las = 1, cex.axis = 0.9)

  # a-c: how many species are lost
  for (j in seq_along(patterns)) {
    p <- patterns[j]
    plot(NA, xlim = c(0, 95), ylim = c(0, 105), xaxs = "i", xlab = "habitat lost (%)",
         ylab = "species remaining (% of before loss)")
    abline(a = 100, b = -1, lty = 3, col = "grey55")
    if (j == 1) text(40, 63, "% habitat\nremaining", col = "grey45", cex = 0.75, adj = 0)
    for (s in names(cols)) {
      d <- curves[curves$scenario == s & curves$pattern == p, ]
      if (!nrow(d)) next
      ribbon(d$pct_lost, d$lo, d$hi, cols[s]); lines(d$pct_lost, d$mean, col = cols[s], lwd = 2.2)
    }
    panel_title(sprintf("%s. %s loss (mu = %d)", letters[j], tools::toTitleCase(p), mu_of[p]))
    if (j == 1) legend("bottomleft", legend = labels, col = cols, lwd = 2.2, bty = "n", cex = 0.85)
  }

  # d: how quickly: immediate vs delayed losses by 95%
  sl  <- split_loss[order(match(split_loss$pattern, patterns), match(split_loss$scenario, names(cols))), ]
  gap <- rep(c(0, 0, 0), length.out = nrow(sl)) + (match(sl$pattern, patterns) - 1) * 0.8
  x   <- seq_len(nrow(sl)) + gap
  top <- max(c(sl$total_hi, sl$total), na.rm = TRUE)
  plot(NA, xlim = c(0.4, max(x) + 0.6), ylim = c(0, 1.08 * max(100, top)), xaxt = "n", xlab = "",
       ylab = "species lost by 95% habitat loss (%)")
  for (i in seq_len(nrow(sl))) {
    col <- cols[as.character(sl$scenario[i])]
    rect(x[i] - 0.4, 0, x[i] + 0.4, sl$mean_imm[i], col = col, border = NA)
    rect(x[i] - 0.4, sl$mean_imm[i], x[i] + 0.4, sl$total[i], col = alpha(col, 0.35), border = col)
    if (!is.na(sl$total_lo[i])) arrows(x[i], sl$total_lo[i], x[i], sl$total_hi[i], angle = 90, code = 3, length = 0.03)
  }
  centres <- tapply(x, as.character(sl$pattern), mean)
  axis(1, at = centres, labels = names(centres), tick = FALSE)
  legend("topleft", bty = "n", cex = 0.85, fill = c("grey30", alpha("grey30", 0.35)), border = c(NA, "grey30"),
         legend = c("immediate (at the step)", "delayed (within k = 100 gens)"))
  panel_title("d. How quickly: immediate vs delayed")

  # e: who takes over: mean lambda of the trees
  plot(NA, xlim = c(0, 95), ylim = c(0.2, 1.0), xaxs = "i", xlab = "habitat lost (%)",
       ylab = expression("mean " * lambda * " of the trees (cells)"))
  abline(h = 0.8, lty = 2, col = "grey55"); text(94, 0.83, "SD = range mean = 0.8", adj = 1, cex = 0.75, col = "grey45")
  for (s in c("DD_narrow", "DD_wide")) for (p in patterns) {
    d <- lambda_curve[lambda_curve$scenario == s & lambda_curve$pattern == p, ]
    if (!nrow(d)) next
    ribbon(d$x, d$lo, d$hi, cols[s]); lines(d$x, d$mean, col = cols[s], lwd = 2, lty = ltys[p])
  }
  legend("bottomleft", bty = "n", cex = 0.85, lty = ltys, lwd = 2, legend = names(ltys), title = "loss pattern")
  panel_title("e. Who takes over: mean dispersal")

  # f: who survives: proportion of species never absent from B to the end, by lambda
  sv <- survival
  plot(NA, xlim = c(0.2, 1.4), ylim = c(0, max(0.05, 1.1 * max(sv$hi, sv$p, na.rm = TRUE))),
       xlab = expression("species' " * lambda * " (cells)"), ylab = "proportion of species surviving")
  for (s in c("DD_narrow", "DD_wide")) for (p in patterns) {
    d <- sv[sv$scenario == s & sv$pattern == p, ]
    if (!nrow(d)) next
    ribbon(d$lambda_bin, d$lo, d$hi, cols[s])
    lines(d$lambda_bin, d$p, col = cols[s], lwd = 2, lty = ltys[p]); points(d$lambda_bin, d$p, col = cols[s], pch = 16, cex = 0.7)
  }
  panel_title("f. Who survives: by dispersal distance")
}

pdf(main_pdf, width = 13, height = 8.2); draw_main(); invisible(dev.off())
png(main_png, width = 2600, height = 1640, res = 200); draw_main(); invisible(dev.off())


# ---------------------------------------------------------------------------
# Supplementary S1: robustness to m and k (patterns pooled)
# ---------------------------------------------------------------------------
pooled <- sens[sens$pattern == "pooled", ]
pdf(s1_pdf, width = 10, height = 4.4)
par(mfrow = c(1, 2), mar = c(4.4, 4.6, 2.6, 1), mgp = c(2.6, 0.7, 0), las = 1)
for (what in c("m", "k")) {
  d <- if (what == "m") pooled[pooled$k == 100, ] else pooled[pooled$m == 0.03, ]
  xs <- sort(unique(d[[what]]))
  plot(NA, xlim = range(xs) * c(0.8, 1.25), ylim = c(0, max(60, d$hi, na.rm = TRUE)), log = "x", xaxt = "n",
       xlab = if (what == "m") "immigration probability m (k = 100)" else "generations between steps k (m = 0.03)",
       ylab = "species remaining at 95% loss (%)")
  axis(1, at = xs, labels = xs)
  for (s in names(cols)) {
    e <- d[d$scenario == s, ]; e <- e[order(e[[what]]), ]
    if (!nrow(e)) next
    lines(e[[what]], e$mean, col = cols[s], lwd = 2, type = "b", pch = 16)
    ok <- !is.na(e$lo)
    if (any(ok)) arrows(e[[what]][ok], e$lo[ok], e[[what]][ok], e$hi[ok], angle = 90, code = 3, length = 0.03, col = cols[s])
  }
  panel_title(sprintf("S1%s. Sensitivity to %s", c(m = "a", k = "b")[what], what))
  if (what == "m") legend("topleft", legend = labels, col = cols, lwd = 2, bty = "n", cex = 0.8)
}
invisible(dev.off())
cat(sprintf("Saved %s, %s and %s\n", main_pdf, main_png, s1_pdf))

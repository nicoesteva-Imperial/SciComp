# Part 3 main runs: FIGURES (design notes section 12, 07/12)
#
# Reads part3_analysis.rda (code/part3_analysis.R) and draws:
#   main figure: a   % species remaining vs % habitat lost (all 3 patterns, line type)
#                b   immediate vs delayed losses by 95%
#                c   mean lambda of the trees vs % lost (DD)
#                d   never absent vs lambda rank; e present at the end vs lambda (DD)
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
# Two-line panel title: the part of the question (bold) and the finding (plain, below)
# (with no finding, as in S1, the question sits on the lower line)
panel_title <- function(question, finding = NULL) {
  title(main = question, adj = 0, cex.main = 1, font.main = 2, line = if (is.null(finding)) 0.8 else 2.0)
  if (!is.null(finding)) mtext(finding, side = 3, adj = 0, line = 0.6, cex = 0.82 * par("cex"))
}

# One function per panel, so the same panels can be drawn in any layout
panel_a <- function() {
  # how many species are lost (colour = dispersal scenario, line type = loss pattern)
  plot(NA, xlim = c(0, 95), ylim = c(0, 102), xaxs = "i", xlab = "habitat lost (%)",
       ylab = "species remaining (% of before loss)")
  abline(a = 100, b = -1, lty = 3, col = "grey55")
  # label parallel to the dotted line, whatever the panel's shape
  pin <- par("pin"); usr <- par("usr")
  angle <- atan(-(pin[2] / diff(usr[3:4])) / (pin[1] / diff(usr[1:2]))) * 180 / pi
  text(70, 34, "% habitat remaining", col = "grey45", cex = 0.8, srt = angle)
  for (s in names(cols)) for (p in patterns) {
    d <- curves[curves$scenario == s & curves$pattern == p, ]
    if (!nrow(d)) next
    ribbon(d$pct_lost, d$lo, d$hi, cols[s]); lines(d$pct_lost, d$mean, col = cols[s], lwd = 2, lty = ltys[p])
  }
  legend("bottomleft", bty = "n", cex = 0.8, lwd = 2, seg.len = 2.5,
         legend = c(labels, sprintf("%s loss (mu = %d)", patterns, mu_of[patterns])),
         col = c(cols, rep("grey25", 3)), lty = c(1, 1, 1, ltys))
  panel_title("a. How many species are lost?",
              "DD loses more species than SD, and wide DD the most; the loss pattern (line type) matters little")
}

panel_b <- function() {
  # how quickly: immediate and delayed losses side by side (each from 0, own CI)
  sl  <- split_loss[order(match(split_loss$pattern, patterns), match(split_loss$scenario, names(cols))), ]
  pos <- (match(sl$pattern, patterns) - 1) * 7.5 + (match(sl$scenario, names(cols)) - 1) * 2.3
  top <- max(c(sl$hi_imm, sl$hi_del, sl$mean_imm), na.rm = TRUE)
  plot(NA, xlim = c(-0.8, max(pos) + 2), ylim = c(0, 1.18 * top), xaxt = "n", xlab = "", xaxs = "i",
       ylab = "species lost by 95% loss (%)")
  for (i in seq_len(nrow(sl))) {
    col <- cols[as.character(sl$scenario[i])]
    xi <- pos[i]; xd <- pos[i] + 1
    rect(xi - 0.45, 0, xi + 0.45, sl$mean_imm[i], col = col, border = NA)
    rect(xd - 0.45, 0, xd + 0.45, sl$mean_del[i], col = alpha(col, 0.35), border = col)
    if (!is.na(sl$lo_imm[i])) arrows(xi, sl$lo_imm[i], xi, sl$hi_imm[i], angle = 90, code = 3, length = 0.02)
    if (!is.na(sl$lo_del[i])) arrows(xd, sl$lo_del[i], xd, sl$hi_del[i], angle = 90, code = 3, length = 0.02)
  }
  centres <- tapply(pos + 0.5, as.character(sl$pattern), mean)
  axis(1, at = centres, labels = names(centres), tick = FALSE)
  legend("topleft", bty = "n", cex = 0.8, fill = c("grey30", alpha("grey30", 0.35)), border = c(NA, "grey30"),
         legend = c("immediate (at the step)", "delayed (within k = 100 gens)"))
  panel_title("b. How quickly?",
              "Half are lost at once; DD adds more extinction debt")
}

panel_c <- function() {
  # who takes over: mean lambda of the trees
  plot(NA, xlim = c(0, 95), ylim = c(0.2, 1.0), xaxs = "i", xlab = "habitat lost (%)",
       ylab = expression("mean " * lambda * " of the trees (cells)"))
  abline(h = 0.8, lty = 2, col = "grey55"); text(94, 0.83, "SD = range mean = 0.8", adj = 1, cex = 0.75, col = "grey45")
  for (s in c("DD_narrow", "DD_wide")) for (p in patterns) {
    d <- lambda_curve[lambda_curve$scenario == s & lambda_curve$pattern == p, ]
    if (!nrow(d)) next
    ribbon(d$x, d$lo, d$hi, cols[s]); lines(d$x, d$mean, col = cols[s], lwd = 2, lty = ltys[p])
  }
  # legend in the empty band between the narrow (~0.65-0.72) and wide (<= 0.49) lines
  legend(95, 0.62, xjust = 1, yjust = 1, bty = "n", cex = 0.85, col = cols[c("DD_narrow", "DD_wide")], lwd = 2,
         legend = labels[c("DD_narrow", "DD_wide")])
  panel_title("c. Who takes over?",
              expression("Short dispersers: mean " * lambda * " falls as habitat is lost"))
}

panel_d <- function() {
  # who survives: never absent from B to the end, by lambda rank in the run (patterns pooled)
  sr <- survival_rank
  plot(NA, xlim = c(1, 20), ylim = c(0, max(0.05, 1.05 * max(sr$hi, na.rm = TRUE))),
       xlab = expression(lambda * " rank in its run (1 = shortest disperser)"),
       ylab = "proportion never absent (B to end)")
  for (s in c("DD_narrow", "DD_wide")) {
    d <- sr[sr$scenario == s, ]
    if (!nrow(d)) next
    ribbon(d$rank, d$lo, d$hi, cols[s]); lines(d$rank, d$p, col = cols[s], lwd = 2, type = "o", pch = 16, cex = 0.6)
  }
  med1 <- sapply(c("DD_narrow", "DD_wide"), function(s) sr$median_lambda[sr$scenario == s & sr$rank == 1])
  legend("topright", bty = "n", cex = 0.8, col = cols[c("DD_narrow", "DD_wide")], lwd = 2,
         legend = sprintf("DD %s (rank 1: median %.2f)", c("narrow", "wide"), unlist(med1)))
  panel_title("d. Who persists?",
              "The shortest dispersers in each run, from burn-in to the end")
}

panel_e <- function() {
  # present at the end (re-arrival by immigration allowed), by lambda (patterns pooled)
  pe <- present_end_curve
  plot(NA, xlim = c(0.2, 1.4), ylim = c(0, max(0.05, 1.1 * max(pe$hi, na.rm = TRUE))),
       xlab = expression("species' " * lambda * " (cells)"), ylab = "proportion present at the end")
  for (s in c("DD_narrow", "DD_wide")) {
    d <- pe[pe$scenario == s, ]
    if (!nrow(d)) next
    ribbon(d$lambda_mid, d$lo, d$hi, cols[s]); lines(d$lambda_mid, d$p, col = cols[s], lwd = 2, type = "o", pch = 16, cex = 0.6)
  }
  legend("topright", bty = "n", cex = 0.85, col = cols[c("DD_narrow", "DD_wide")], lwd = 2,
         legend = labels[c("DD_narrow", "DD_wide")])
  panel_title("e. Who is present at the end?",
              "Short dispersers, even counting immigrant returns")
}

panels <- list(a = panel_a, b = panel_b, c = panel_c, d = panel_d, e = panel_e)
set_par <- function(cex = 1) par(mar = c(4.4, 4.6, 3.6, 1), mgp = c(2.6, 0.7, 0), las = 1, cex.axis = 0.9, cex = cex)

# Landscape: a a b / c d e        Vertical (for a narrow page): a a / b c / d e
draw_main <- function(vertical = FALSE) {
  if (vertical) layout(matrix(c(1, 1, 2, 3, 4, 5), 3, byrow = TRUE), heights = c(1.15, 1, 1))
  else          layout(matrix(c(1, 1, 2, 3, 4, 5), 2, byrow = TRUE))
  set_par(if (vertical) 0.85 else 1)
  for (f in panels) f()
}

pdf(main_pdf, width = 14, height = 8.4); draw_main(); invisible(dev.off())
png(main_png, width = 2800, height = 1680, res = 200); draw_main(); invisible(dev.off())

# Vertical figure (7.2 x 10 in, 300 dpi) and each panel on its own (300 dpi)
vert_png  <- file.path(in_dir, "part3_figure_vertical.png")
panel_dir <- file.path(in_dir, "part3_panels")
dir.create(panel_dir, showWarnings = FALSE)
png(vert_png, width = 7.2, height = 10, units = "in", res = 300); draw_main(vertical = TRUE); invisible(dev.off())
for (L in names(panels)) {
  png(file.path(panel_dir, sprintf("part3_panel_%s.png", L)), width = if (L == "a") 7 else 5.5, height = 4.5,
      units = "in", res = 300)
  set_par(0.9); panels[[L]](); invisible(dev.off())
}


# ---------------------------------------------------------------------------
# Supplementary S1: robustness to m and k (patterns pooled)
# ---------------------------------------------------------------------------
pooled <- sens[sens$pattern == "pooled", ]
draw_s1 <- function() {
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
}
s1_png <- file.path(in_dir, "part3_figure_S1.png")
pdf(s1_pdf, width = 10, height = 4.4); draw_s1(); invisible(dev.off())
png(s1_png, width = 10, height = 4.4, units = "in", res = 300); draw_s1(); invisible(dev.off())
cat(sprintf("Saved %s, %s, %s, %s/part3_panel_[a-e].png, %s and %s\n",
            main_pdf, main_png, vert_png, panel_dir, s1_pdf, s1_png))

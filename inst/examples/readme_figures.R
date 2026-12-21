# Generates the README figures from reach.uq alone. Run from the package root:
#   Rscript inst/examples/readme_figures.R
# Every number plotted is computed by the package. Inputs are illustrative.
suppressMessages(pkgload::load_all(".", quiet = TRUE))
col <- "#0b6e75"; grey <- "grey35"
dir.create("man/figures", showWarnings = FALSE)
png_ <- function(f) png(file.path("man/figures", f), width = 1500, height = 750, res = 150)

# 1. Shared against independent error: n readings of u = 1 summed
n <- c(1, 2, 5, 10, 20, 50, 100, 200)
u_ind <- sapply(n, function(k) uq_standard(uq_weighted_sum(uq_quantity(rep(1, k), u = 1, id = "noise"), rep(1, k))))
u_sh  <- sapply(n, function(k) uq_standard(uq_weighted_sum(
  uq_shared_source(uq_quantity(rep(1, k), u = 0, id = "none"), "bias", u = 1), rep(1, k))))
png_("shared-vs-independent.png"); par(mar = c(4.5, 4.5, 3, 1))
plot(n, u_sh, type = "b", pch = 19, col = "#b4531a", log = "xy", xlab = "Number of readings summed",
     ylab = "Standard uncertainty of the sum",
     main = "Shared error grows as n, independent error as the square root of n")
lines(n, u_ind, type = "b", pch = 19, col = col)
legend("topleft", c("one shared systematic source (u = n)", "independent noise (u = sqrt n)"),
       col = c("#b4531a", col), pch = 19, lty = 1, bty = "n"); dev.off()

# 2. First order against Monte Carlo at a rating step
fn <- function(h) ifelse(h < 2, 10 * h, 10 * h + 4)
h <- uq_quantity(2.001, u = 0.01, id = "h")
fo <- uq_propagate(h, fn); mc <- uq_monte_carlo(h, fn, n = 20000, seed = 2)
png_("first-order-vs-monte-carlo.png"); par(mar = c(4.5, 4.5, 3, 1))
hist(mc@samples[, 1], breaks = 60, col = adjustcolor(col, 0.5), border = NA, freq = FALSE,
     xlab = "Discharge", main = sprintf("A rating step: first order u = %.2f, Monte Carlo sd = %.2f",
                                         uq_standard(fo), mc@sd))
est <- fo@estimate; u <- uq_standard(fo)
abline(v = c(est - 2 * u, est + 2 * u), lwd = 2, lty = 2, col = "#b4531a")
legend("top", c("Monte Carlo draws", "first-order estimate plus or minus 2u"),
       fill = c(adjustcolor(col, 0.5), NA), border = NA, lty = c(NA, 2), col = c(NA, "#b4531a"), bty = "n"); dev.off()

# 3. Correlated error through time
pos <- seq(0, 30, length.out = 240)
e <- uq_correlated(rep(0, 240), u = 1, positions = pos, kernel = "exponential", range = 5, id = "drift")
d <- uq_sample(e, n = 6, seed = 3)
M <- if (is.list(d)) d[[1]] else d
M <- if (is.matrix(M) && nrow(M) == 240) t(M) else M
png_("correlated-errors.png"); par(mar = c(4.5, 4.5, 3, 1))
matplot(pos, t(M), type = "l", lty = 1, lwd = 1.5, col = adjustcolor(col, 0.6),
        xlab = "Time (days)", ylab = "Error (units of u)",
        main = "Six realisations of exponentially correlated error (range 5 days)")
abline(h = c(-2, 2), lty = 2, col = grey); dev.off()
cat("done\n")

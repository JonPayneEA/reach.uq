# Methods gallery

> **In plain English.** There are several ways to put a number on doubt,
> and they suit different jobs. Some work from a stated bound on an
> instrument. Some work from repeated readings. Some push the doubt
> through a formula by algebra, and some by brute-force simulation. This
> page shows each method on one small example and one picture, so you
> can see what it does before deciding which you need.

One example and one figure per method. Every number plotted is computed
by the package. Inputs are illustrative and are not measurements of any
real gauge. The equations are in
[`vignette("user-guide")`](https://jonpayneea.github.io/reach.uq/articles/user-guide.md).

## 1. Type B evaluation: stating the distribution

A half-width of 1 means different standard uncertainties under different
distributions. The package makes you choose.

``` r

a <- 1
u <- c(rectangular = uq_type_b(a, "rectangular"),
       triangular  = uq_type_b(a, "triangular"),
       normal      = uq_type_b(a, "normal", k = 2))
round(u, 3)
#> rectangular  triangular      normal 
#>       0.577       0.408       0.500
op()
x <- seq(-1.6, 1.6, length.out = 400)
plot(x, dnorm(x, sd = u[["normal"]]), type = "l", lwd = 2, col = teal, ylim = c(0, 1.1),
     xlab = "Error", ylab = "Density", main = "Same half-width, three distributions")
lines(x, ifelse(abs(x) <= a, 1 / (2 * a), 0), lwd = 2, col = rust)
lines(x, pmax(0, (a - abs(x)) / a^2), lwd = 2, col = grey)
legend("topright", sprintf("%s (u = %.3f)", names(u), u), col = c(rust, grey, teal), lwd = 2, bty = "n")
```

![](methods-gallery_files/figure-html/type-b-1.png)

## 2. Type A evaluation: repeated readings

The uncertainty of a mean falls as the square root of the number of
independent readings. The function also reports the lag-1
autocorrelation and an effective sample size, so dependent readings are
not mistaken for independent ones.

``` r

set.seed(2)
n <- c(3, 5, 10, 20, 50, 100, 200)
ua <- sapply(n, function(k) uq_type_a(rnorm(k, sd = 1))$u_mean)
op()
plot(n, ua, log = "x", pch = 19, col = teal, ylim = c(0, max(ua) * 1.1),
     xlab = "Number of readings", ylab = "Standard uncertainty of the mean",
     main = "Type A: u = s / sqrt(n)")
curve(1 / sqrt(x), add = TRUE, col = rust, lwd = 2)
legend("topright", c("computed from random readings (s about 1)", "1 / sqrt(n)"),
       pch = c(19, NA), lty = c(NA, 1), col = c(teal, rust), lwd = c(NA, 2), bty = "n")
```

![](methods-gallery_files/figure-html/type-a-1.png)

## 3. Resolution

A reading rounded to an increment `d` carries a rectangular uncertainty
of `d / sqrt(12)`.

``` r

d <- 0.2
uq_resolution(d)
#> [1] 0.05773503
op()
tt <- seq(0, 6, length.out = 300)
true <- 0.5 + 0.7 * tt + 0.3 * sin(tt * 2)
read <- round(true / d) * d
plot(tt, true, type = "l", lwd = 2, col = grey, xlab = "Time", ylab = "Value",
     main = "A 0.2 resolution reading and its uncertainty")
lines(tt, read, type = "s", lwd = 2, col = teal)
polygon(c(tt, rev(tt)), c(read - 2 * uq_resolution(d), rev(read + 2 * uq_resolution(d))),
        col = tint(teal), border = NA)
legend("topleft", c("true value", "reading", "reading plus or minus 2u"),
       col = c(grey, teal, tint(teal)), lwd = c(2, 2, 8), bty = "n")
```

![](methods-gallery_files/figure-html/resolution-1.png)

## 4. Budgets and components

A budget lists components, each with a source name. Components in one
dependence group are fully shared. The stage example has an
element-level accuracy term and a shared datum term. The profile is
**illustrative**, not an assessed instrument.

``` r

p <- uq_instrument_profile("demo", "0.1", "transducer", components = list(
  uq_component("accuracy", standard_uncertainty = 0.002),
  uq_component("datum", standard_uncertainty = 0.005, dependence_group = "zero")))
h <- uq_stage(c(1.2, 1.5, 2.1), p, id = "gauge_A", units = "m")
cmp <- uq_components(h, element = 1)
cmp
#>                             source variance standard    share
#> 1                     gauge_A/zero  2.5e-05    0.005 0.862069
#> 2 gauge_A/accuracy (element-level)  4.0e-06    0.002 0.137931
op()
bp <- barplot(cmp$share * 100, names.arg = sub(" \\(element-level\\)", "", cmp$source),
              col = c(teal, rust), ylab = "Share of variance (%)", ylim = c(0, 100),
              main = "Which source contributes what")
text(bp, cmp$share * 100 + 5, sprintf("u = %.3f m", cmp$standard))
```

![](methods-gallery_files/figure-html/budget-1.png)

## 5. Shared sources and correlation

Correlation changes the sum and the difference in opposite directions.

``` r

x <- uq_quantity(10, u = 2, id = "x")
y <- uq_quantity(20, u = 3, id = "y")
rho <- seq(-1, 1, by = 0.1)
us <- sapply(rho, function(r) uq_standard(uq_sum(x, uq_correlate(x, y, rho = r))))
ud <- sapply(rho, function(r) uq_standard(uq_difference(x, uq_correlate(x, y, rho = r))))
op()
plot(rho, us, type = "l", lwd = 2, col = teal, ylim = c(min(c(us, ud)), max(c(us, ud)) + 0.5),
     xlab = "Correlation between x and y", ylab = "Standard uncertainty",
     main = "Sum and difference of x (u = 2) and y (u = 3)")
lines(rho, ud, lwd = 2, col = rust)
points(0, sqrt(13), pch = 19, col = grey)
legend("top", c("x + y", "x - y", "independent: sqrt(13)"), col = c(teal, rust, grey),
       lwd = c(2, 2, NA), pch = c(NA, NA, 19), bty = "n", ncol = 3)
```

![](methods-gallery_files/figure-html/correlation-1.png)

## 6. Product and ratio

First-order propagation of a ratio fails as the denominator approaches
zero relative to its uncertainty. The package warns. Monte Carlo does
not rely on the linearisation. The standard deviation of a ratio with a
Gaussian denominator is not finite in theory, so the Monte Carlo curve
uses the spread of the 5 to 95% quantiles.

``` r

ub <- seq(0.02, 0.45, length.out = 12)
fo <- sapply(ub, function(s) suppressWarnings(
  uq_standard(uq_ratio(uq_quantity(2, u = 0.1, id = "a"), uq_quantity(1, u = s, id = "b")))))
mc <- sapply(ub, function(s) {
  r <- uq_monte_carlo(list(a = uq_quantity(2, u = 0.1, id = "a"), b = uq_quantity(1, u = s, id = "b")),
                      function(a, b) a / b, n = 20000, seed = 1)
  q <- quantile(r@samples[, 1], c(0.05, 0.95), names = FALSE)
  (q[2] - q[1]) / (2 * qnorm(0.95))     # spread from the 5 to 95% quantiles
})
op()
plot(ub, mc, type = "b", pch = 19, col = rust, ylim = range(c(fo, mc)),
     xlab = "Standard uncertainty of the denominator (estimate 1)", ylab = "Standard uncertainty of a / b",
     main = "First order against Monte Carlo for a ratio")
lines(ub, fo, type = "b", pch = 19, col = teal)
legend("topleft", c("Monte Carlo (from 5 to 95% quantiles)", "first order"), col = c(rust, teal), pch = 19, lty = 1, bty = "n")
```

![](methods-gallery_files/figure-html/ratio-1.png)

The warning class is `uq_warning_denominator`.

``` r

w <- tryCatch(uq_ratio(uq_quantity(2, u = 0.1, id = "a"), uq_quantity(1, u = 0.6, id = "b")),
              warning = function(w) class(w)[1])
w
#> [1] "uq_warning_denominator"
```

## 7. Non-linear propagation through a rating

The rating is a closure the domain package supplies. A shared gauge-zero
error and a rating-coefficient error both propagate, and the band is
wider where the curve is steeper.

``` r

hh <- seq(0.4, 3, length.out = 60)
stage <- uq_shared_source(uq_quantity(hh, u = 0.003, id = "stage"), "gauge_zero", u = 0.01)
C <- uq_quantity(10, u = 0.3, id = "C")
Q <- uq_propagate(list(h = stage, C = C), function(h, C) C * h^1.6)
u <- uq_standard(Q)
op()
plot(hh, Q@estimate, type = "n", ylim = c(0, max(Q@estimate + 2 * u)),
     xlab = "Stage (m)", ylab = "Discharge", main = "Rating with propagated uncertainty (2u band)")
polygon(c(hh, rev(hh)), c(Q@estimate - 2 * u, rev(Q@estimate + 2 * u)), col = tint(teal), border = NA)
lines(hh, Q@estimate, lwd = 2, col = teal)
```

![](methods-gallery_files/figure-html/propagate-1.png)

``` r

uq_components(Q, element = 40)
#>                  source    variance   standard       share
#> 2                     C 0.994553417 0.99727299 0.935389870
#> 1            gauge_zero 0.063024523 0.25104685 0.059275348
#> 3 stage (element-level) 0.005672207 0.07531406 0.005334781
```

## 8. Numerical derivatives and their convergence

A numerical Jacobian depends on the step. The package halves the step
and warns when the derivative has not settled.

``` r

x0 <- uq_quantity(0.3, u = 1e-4, id = "xs")
analytic <- abs(1000 * cos(300)) * 1e-4
steps <- c(1e-2, 1e-3, 1e-4, 1e-5, 1e-6, 1e-7)
res <- t(sapply(steps, function(s) {
  warned <- FALSE
  val <- withCallingHandlers(
    uq_standard(uq_propagate(x0, function(x) sin(1000 * x), step = s)),
    uq_warning_convergence = function(w) { warned <<- TRUE; invokeRestart("muffleWarning") })
  c(u = val, warned = warned)
}))
op()
plot(steps, res[, "u"] / analytic, log = "x", type = "b", pch = ifelse(res[, "warned"] == 1, 4, 19),
     col = ifelse(res[, "warned"] == 1, rust, teal), xlab = "Finite-difference step",
     ylab = "Reported u divided by analytic u", main = "f(x) = sin(1000 x): step size and the warning")
abline(h = 1, lty = 2, col = grey)
legend("center", c("analytic value", "no warning", "convergence warning"), lty = c(2, NA, NA),
       pch = c(NA, 19, 4), col = c(grey, teal, rust), bty = "n")
```

![](methods-gallery_files/figure-html/step-1.png)

## 9. Time integration

Volume is the integral of a flow series. A shared flow error grows with
the volume. An independent one averages out. Both are computed without a
dense covariance.

``` r

t15 <- 0:95
flow <- 2 + 6 * exp(-((t15 - 40) / 14)^2)
shared <- uq_shared_source(uq_quantity(flow, u = 0, id = "q_s"), "rating", u = 0.3)
indep  <- uq_quantity(flow, u = 0.3, id = "q_i")
cumu <- function(q) sapply(seq(2, 96, by = 2), function(j)
  uq_standard(uq_weighted_sum(q, c(rep(900, j), rep(0, 96 - j)))))
j <- seq(2, 96, by = 2); vol <- cumsum(flow * 900)[j]
op()
plot(j, cumu(shared), type = "l", lwd = 2, col = rust, ylim = c(0, max(cumu(shared))),
     xlab = "15-minute steps", ylab = "Standard uncertainty of cumulative volume",
     main = "Same u = 0.3 per step: shared against independent")
lines(j, cumu(indep), lwd = 2, col = teal)
legend("topleft", c("one shared source", "independent each step"), col = c(rust, teal), lwd = 2, bty = "n")
```

![](methods-gallery_files/figure-html/integrate-1.png)

[`uq_integrate()`](https://jonpayneea.github.io/reach.uq/reference/uq_integrate.md)
does the full-series integral directly.

``` r

c(shared = uq_standard(uq_integrate(shared, dt = 900)),
  independent = uq_standard(uq_integrate(indep, dt = 900)))
#>      shared independent 
#>   25920.000    2645.449
```

## 10. Water balance

Each term of a balance contributes by its own variance. The ranking says
where to spend effort.

``` r

P  <- uq_quantity(100, u = 5, id = "P");  Q <- uq_quantity(60, u = 3, id = "Q")
ET <- uq_quantity(30, u = 4, id = "ET");  dS <- uq_quantity(5, u = 2, id = "dS")
wb <- uq_water_balance(P, Q, ET, dS)
cmp <- uq_components(wb)
op()
bp <- barplot(cmp$share * 100, names.arg = cmp$source, col = teal, ylim = c(0, 60),
              ylab = "Share of variance (%)",
              main = sprintf("Residual %.0f, u = %.1f", wb@estimate, uq_standard(wb)))
text(bp, cmp$share * 100 + 3, sprintf("%.0f%%", cmp$share * 100))
```

![](methods-gallery_files/figure-html/wbal-1.png)

## 11. Correlated errors in time or space

A kernel sets how quickly the correlation falls with distance. The
Gaussian kernel gives smoother realisations than the exponential.
Marginal variances stay exact in both.

``` r

pos <- seq(0, 30, length.out = 150)
k_exp <- uq_correlated(rep(0, 150), u = 1, positions = pos, kernel = "exponential", range = 5, id = "e")
k_gau <- uq_correlated(rep(0, 150), u = 1, positions = pos, kernel = "gaussian", range = 5, id = "g")
par(mfrow = c(2, 2), mar = c(4, 4, 2.4, 1), cex = 0.8)
for (k in list(list(k_exp, "Exponential"), list(k_gau, "Gaussian"))) {
  S <- uq_covariance(k[[1]])
  image(pos, pos, S, col = hcl.colors(20, "Teal", rev = TRUE), xlab = "Position", ylab = "Position",
        main = paste(k[[2]], "covariance"))
}
for (k in list(list(k_exp, "Exponential"), list(k_gau, "Gaussian"))) {
  M <- uq_sample(k[[1]], n = 5, seed = 4)
  matplot(pos, t(M), type = "l", lty = 1, lwd = 1.3, col = tint(teal, 0.7), xlab = "Position",
          ylab = "Error", main = paste(k[[2]], "realisations"))
}
```

![](methods-gallery_files/figure-html/kernels-1.png)

``` r

range(uq_standard(k_exp))
#> [1] 1 1
```

## 12. Covariance validation

An invalid covariance is reported and never repaired. A correlation
above 1 in magnitude shows up as a negative eigenvalue.

``` r

good <- matrix(c(1, 0.5, 0.5, 1), 2)
bad  <- matrix(c(1, 2, 2, 1), 2)
uq_cov_validate(good, action = "report")$valid
#> [1] TRUE
v <- uq_cov_validate(bad, action = "report"); v$issues
#> [1] "not positive semidefinite (smallest eigenvalue -1)"
op()
ev <- cbind(good = eigen(good)$values, bad = eigen(bad)$values)
barplot(t(ev), beside = TRUE, col = c(teal, rust), names.arg = c("first", "second"),
        ylab = "Eigenvalue", main = "A valid and an invalid covariance")
abline(h = 0)
legend("topright", c("valid", "not positive semidefinite"), fill = c(teal, rust), bty = "n")
```

![](methods-gallery_files/figure-html/cov-1.png)

## 13. Monte Carlo and its convergence

Each source draws from its own stream. The running estimates settle at a
rate the package reports as a standard error.

``` r

h <- uq_quantity(2, u = 0.01, id = "h")
r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 20000, seed = 42)
s <- r@samples[, 1]
n <- seq(200, length(s), by = 200)
run_sd <- sapply(n, function(k) sd(s[seq_len(k)]))
op()
plot(n, run_sd, type = "l", lwd = 2, col = teal, ylim = c(0.36, 0.42), xlab = "Number of draws",
     ylab = "Running standard deviation", main = "Monte Carlo: the sd settles near 0.4")
abline(h = 40 * 0.01, lty = 2, col = grey)
legend("bottomright", c("running sd", "first-order value 0.4"), col = c(teal, grey), lty = c(1, 2), lwd = c(2, 1), bty = "n")
```

![](methods-gallery_files/figure-html/mc-1.png)

``` r

uq_convergence(r)[, c("n_valid", "mean", "sd", "se_mean", "se_sd")]
#>   n_valid     mean        sd     se_mean       se_sd
#> 1   20000 40.00245 0.4004419 0.002831552 0.002002259
```

## 14. Non-Gaussian input: an empirical quantity

A bimodal input keeps its shape through sampling. A mean and a standard
deviation would hide the two modes.

``` r

set.seed(5)
obs <- c(rnorm(300, -2, 0.5), rnorm(300, 2, 0.5))
e <- uq_empirical(obs)
d <- uq_sample(e, n = 5000, seed = 1)[, 1]
op()
hist(obs, breaks = 40, freq = FALSE, col = tint(grey, 0.5), border = NA,
     xlab = "Value", main = "Empirical quantity: observations and draws")
lines(density(d), lwd = 2, col = teal)
legend("top", c("observations", "draws from the empirical quantity"), fill = c(tint(grey, 0.5), NA),
       border = NA, lty = c(NA, 1), col = c(NA, teal), lwd = c(NA, 2), bty = "n")
```

![](methods-gallery_files/figure-html/empirical-1.png)

## 15. Bootstrap: the resampling unit matters

For autocorrelated data an independent bootstrap understates the
uncertainty of the mean. A moving-block bootstrap keeps the dependence.
The type must be stated.

``` r

set.seed(8)
x <- as.numeric(arima.sim(list(ar = 0.8), n = 300))
b_iid <- uq_bootstrap(x, mean, type = "iid", B = 1500, seed = 1)
b_blk <- uq_bootstrap(x, mean, type = "moving_block", block_length = 25, B = 1500, seed = 1)
c(iid = b_iid@sd, moving_block = b_blk@sd)
#>          iid moving_block 
#>   0.07422464   0.19834093
op()
rg <- range(c(b_iid@samples, b_blk@samples))
hist(b_blk@samples[, 1], breaks = 40, xlim = rg, freq = FALSE, col = tint(rust, 0.45), border = NA,
     xlab = "Bootstrap mean", main = "AR(1) series: spread of the bootstrap mean")
hist(b_iid@samples[, 1], breaks = 40, freq = FALSE, col = tint(teal, 0.45), border = NA, add = TRUE)
legend("topright", c(sprintf("moving block (sd %.3f)", b_blk@sd), sprintf("independent (sd %.3f)", b_iid@sd)),
       fill = c(tint(rust, 0.45), tint(teal, 0.45)), border = NA, bty = "n")
```

![](methods-gallery_files/figure-html/boot-1.png)

## 16. Log-residual rating statistics

For gaugings against a rating, the standard error of the estimate is
taken on the log scale. F is a multiplicative factor. CV is a different
quantity.

``` r

set.seed(3)
rated  <- exp(seq(log(2), log(200), length.out = 40))
gauged <- rated * exp(rnorm(40, sd = 0.08))
st <- uq_log_residual_statistics(gauged, rated, n_params = 2)
c(s_e = st$sd_log, F = st$factor, CV = st$cv)
#>        s_e          F         CV 
#> 0.06767431 1.07001675 0.06775186
par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), cex = 0.85)
plot(rated, gauged, log = "xy", pch = 19, col = teal, xlab = "Rated discharge", ylab = "Gauged discharge",
     main = "Gaugings and the F band")
abline(0, 1, col = grey)
xx <- sort(rated); lines(xx, xx * st$factor, lty = 2, col = rust); lines(xx, xx / st$factor, lty = 2, col = rust)
hist(st$residuals, breaks = 12, col = tint(teal, 0.5), border = NA, xlab = "Log residual",
     main = sprintf("s_e = %.3f, divisor %d", st$sd_log, st$divisor))
```

![](methods-gallery_files/figure-html/residuals-1.png)

## 17. Rainfall measurement

Per-step uncertainty combines a resolution term with a relative
calibration term. Undercatch correction raises the estimate and adds its
own uncertainty. The calibration and undercatch values here are
**assumed for illustration**.

``` r

depth <- seq(0, 6, length.out = 80)
g <- uq_rainfall(depth, id = "g", resolution = 0.2, calibration_rel = 0.05)
corr <- uq_rainfall_undercatch(uq_quantity(depth, u = 0, id = "pobs"), c = 0.08, u_c = 0.02)
par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), cex = 0.85)
plot(depth, uq_standard(g), type = "l", lwd = 2, col = teal, xlab = "Observed depth (mm)",
     ylab = "Standard uncertainty (mm)", main = "Resolution plus 5% calibration")
abline(h = uq_resolution(0.2), lty = 2, col = grey)
plot(depth, corr@estimate, type = "l", lwd = 2, col = rust, xlab = "Observed depth (mm)",
     ylab = "Corrected depth (mm)", main = "Undercatch 8%, u(c) = 0.02")
abline(0, 1, col = grey)
polygon(c(depth, rev(depth)), c(corr@estimate - 2 * uq_standard(corr), rev(corr@estimate + 2 * uq_standard(corr))),
        col = tint(rust), border = NA)
```

![](methods-gallery_files/figure-html/rain-1.png)

The resolution term is applied independently at every step. For an
accumulation over many steps of a tipping bucket that overstates the
uncertainty. See `validation/rain_gauge_example.md` in the repository.

## 18. Intervals keep their meaning

The same quantity can carry different intervals. Each says what it is,
and coverage is not claimed unless you state it.

``` r

h <- uq_quantity(2, u = 0.01, id = "h")
fn <- function(h) 10 * h^2
r <- uq_monte_carlo(h, fn, n = 8000, seed = 1)
iv <- list(
  "expanded, k = 2 (first order)" = uq_expanded(uq_propagate(h, fn), k = 2),
  "90% quantile (Monte Carlo)"    = uq_bounds(r, level = 0.9),
  "log interval, F band"          = uq_log_interval(40, s = 0.01, k = 2, kind = "residual_variability"))
tab <- data.frame(interval = names(iv), lower = sapply(iv, function(i) i@lower),
                  upper = sapply(iv, function(i) i@upper), type = sapply(iv, function(i) i@type))
tab
#>                                                    interval    lower    upper
#> expanded, k = 2 (first order) expanded, k = 2 (first order) 39.20000 40.80000
#> 90% quantile (Monte Carlo)       90% quantile (Monte Carlo) 39.35476 40.65581
#> log interval, F band                   log interval, F band 39.20795 40.80805
#>                                               type
#> expanded, k = 2 (first order) expanded_uncertainty
#> 90% quantile (Monte Carlo)                quantile
#> log interval, F band          expanded_uncertainty
op(); par(mar = c(4.2, 12, 2.6, 1))
plot(NA, xlim = range(c(tab$lower, tab$upper)), ylim = c(0.5, 3.5), yaxt = "n", xlab = "Discharge", ylab = "",
     main = "Three intervals for one quantity")
axis(2, at = 3:1, labels = tab$interval, las = 1, cex.axis = 0.8)
segments(tab$lower, 3:1, tab$upper, 3:1, lwd = 6, col = tint(teal, 0.6))
abline(v = 40, lty = 2, col = grey)
```

![](methods-gallery_files/figure-html/intervals-1.png)

## 19. Not plotted

These functions return tables or manage objects, so there is nothing to
draw.

| Function | What it does |
|----|----|
| [`uq_provenance()`](https://jonpayneea.github.io/reach.uq/reference/uq_provenance.md), [`uq_to_tables()`](https://jonpayneea.github.io/reach.uq/reference/uq_to_tables.md), [`uq_from_tables()`](https://jonpayneea.github.io/reach.uq/reference/uq_to_tables.md) | Record and round-trip a quantity as normalised tables |
| [`uq_subset()`](https://jonpayneea.github.io/reach.uq/reference/uq_subset.md), [`uq_combine()`](https://jonpayneea.github.io/reach.uq/reference/uq_combine.md), [`uq_convert()`](https://jonpayneea.github.io/reach.uq/reference/uq_convert.md) | Select, join and rescale quantities with sources intact |
| [`uq_validate()`](https://jonpayneea.github.io/reach.uq/reference/uq_validate.md) | Check an object’s internal consistency |
| [`uq_read_profile()`](https://jonpayneea.github.io/reach.uq/reference/uq_read_profile.md) | Read an instrument profile from YAML |
| [`uq_lognormal_params()`](https://jonpayneea.github.io/reach.uq/reference/uq_lognormal_params.md) | Convert between lognormal parameterisations |
| [`uq_standardised()`](https://jonpayneea.github.io/reach.uq/reference/uq_water_balance.md) | Divide by the standard uncertainty |

``` r

q <- uq_shared_source(uq_quantity(c(1, 2), u = 0.01, id = "h"), "zero", 0.02)
uq_to_tables(q)$observations
#>   element index estimate bias units
#> 1       1    NA        1    0  <NA>
#> 2       2    NA        2    0  <NA>
uq_lognormal_params(median = 10, cv = 0.3)[c("meanlog", "sdlog", "mean")]
#> $meanlog
#> [1] 2.302585
#> 
#> $sdlog
#> [1] 0.2935604
#> 
#> $mean
#> [1] 10.44031
```

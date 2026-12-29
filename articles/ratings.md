# Ratings with real data

> **In plain English.** A rating curve turns a water level into a flow.
> It is fitted to a handful of paired measurements of level and flow, so
> it carries two kinds of doubt. The first is the spread of the points
> about the curve, from random scatter or from a curve of the wrong
> shape. The second is that the fitted curve itself could have come out
> a little differently with different measurements. The second kind is
> small where you have data and grows where you do not, typically at the
> highest flows. The two fitted numbers of a power law also move
> together: if one is a little high, the other is a little low. Ignoring
> that link gives the wrong band. This page fits a curve to real data
> from the River Avon at Bathford and shows each of these effects.

## What the data are, and what they are not

The data are the level and flow series at Bathford for January 2024,
downloaded through `reach.io`. The flows were not gauged by hand. They
were computed by the Environment Agency from the level using its own
rating. So a refit here measures how well a simple power law reproduces
that curve. It does **not** measure the error of a real gauging. Treat
the exercise as a demonstration of the method on realistic numbers.

Every 12th hour stands in for a gauging.

``` r

bf <- read.csv(system.file("extdata", "bathford_flow_level_2024-01.csv", package = "reach.uq"),
               stringsAsFactors = FALSE)
bf$dateTime <- as.POSIXct(bf$dateTime, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
g <- bf[seq(1, nrow(bf), by = 48), ]
c(gaugings = nrow(g), level_min = min(g$level_m), level_max = max(g$level_m))
#>  gaugings level_min level_max 
#>    62.000     0.991     4.233
```

## 1. Fit the curve

A power law, \\Q = a\\h^b\\, is linear on logarithmic axes.

``` r

fit <- lm(log(flow_m3s) ~ log(level_m), data = g)
rated <- exp(fitted(fit))
rs <- uq_log_residual_statistics(g$flow_m3s, rated, n_params = 2)
rs
#> <uq_log_residuals> n = 62 (0 missing, 0 non-positive removed)
#>   mean log bias: 2.865e-17   s_e: 0.1322 (divisor 60, centred on fitted)
#>   F = exp(s_e): 1.141   CV = sqrt(exp(s_e^2) - 1): 0.1328
```

The residual standard deviation uses \\n - 2\\ as divisor, because two
parameters were fitted. Dividing by \\n\\ would understate the spread.

A spread of about 13 per cent looks like scatter. It is not. Plot the
residuals against level and they follow a curve.

``` r

r1 <- cor(rs$residuals[-1], rs$residuals[-rs$n])
o <- order(g$level_m)
par(mar = c(4.2, 4.6, 2.6, 1), cex = 0.9)
plot(g$level_m[o], 100 * rs$residuals[o], type = "b", pch = 19, col = tint(rust, 0.7), xlab = "Level (m)",
     ylab = "Residual (% of flow, log scale)", main = "Not scatter: the wrong shape of curve")
abline(h = 0, lty = 3, col = grey)
```

![](ratings_files/figure-html/residuals-1.png)

``` r

r1
#> [1] 0.9010578
```

One power law runs too high at low levels, too low in the middle and too
high again at the top. Successive residuals in time have a correlation
of 0.9, where independent scatter would give about zero. This is
**structural** error. A better form, such as a piecewise curve, would
remove most of it. More data would not.

That matters for everything below. The parameter covariance from
[`lm()`](https://rdrr.io/r/stats/lm.html) assumes independent residuals,
so the 95% curve bands on this page are **too narrow** as a statement
about the river. They show how the method behaves. They are not an
uncertainty to quote for Bathford.

## 2. Two bands, two meanings

The first band describes where a *new* gauging might fall. It uses the
spread of the residuals alone. The second describes where the *curve
itself* might lie, given the two-parameter fit. The two answer different
questions and must not be swapped.

``` r

V <- vcov(fit)
par_q <- uq_quantity(unname(coef(fit)), covariance = V, id = "rating_par")
S <- uq_sample(par_q, n = 4000, seed = 11)
hg <- seq(min(g$level_m), max(g$level_m), length.out = 80)
curve_draws <- apply(S, 1, function(p) exp(p[1] + p[2] * log(hg)))
curve_hat <- exp(coef(fit)[1] + coef(fit)[2] * log(hg))
cq <- t(apply(curve_draws, 1, quantile, c(0.025, 0.975)))
fac <- rs$factor
par(mar = c(4.2, 4.4, 2.6, 1), cex = 0.9)
plot(g$level_m, g$flow_m3s, pch = 19, col = tint("black", 0.6), xlab = "Level (m)",
     ylab = expression("Flow ("*m^3*"/s)"), main = "Residual spread and curve uncertainty",
     ylim = c(0, max(curve_hat * fac^2)))
polygon(c(hg, rev(hg)), c(curve_hat / fac^2, rev(curve_hat * fac^2)), col = tint(gold, 0.3), border = NA)
polygon(c(hg, rev(hg)), c(cq[, 1], rev(cq[, 2])), col = tint(rust, 0.6), border = NA)
lines(hg, curve_hat, lwd = 2, col = teal)
points(g$level_m, g$flow_m3s, pch = 19, col = tint("black", 0.6))
legend("topleft", c("fitted curve", "curve uncertainty (95%)", "residual spread (2 s)", "gaugings"),
       col = c(teal, tint(rust, 0.6), tint(gold, 0.3), "black"), lwd = c(2, 8, 8, NA), pch = c(NA, NA, NA, 19), bty = "n")
```

![](ratings_files/figure-html/bands-1.png)

On this scale the curve band is hard to see. The next figure shows it as
a fraction of the flow.

``` r

rel_curve <- (cq[, 2] - cq[, 1]) / 2 / curve_hat
par(mar = c(4.2, 4.6, 2.6, 1), cex = 0.9)
plot(hg, 100 * rep(2 * rs$sd_log, length(hg)), type = "l", lwd = 2.5, col = gold, ylim = c(0, 100 * max(2 * rs$sd_log, rel_curve) * 1.4),
     xlab = "Level (m)", ylab = "Half-width (% of flow)", main = "Which doubt matters, and where")
lines(hg, 100 * rel_curve, lwd = 2.5, col = rust)
abline(v = mean(g$level_m), lty = 3, col = grey)
text(mean(g$level_m), 0, "mean level", adj = c(-0.1, -0.5), cex = 0.75, col = grey)
legend("topright", c("residual spread (about 2 s)", "curve uncertainty (95%)"), col = c(gold, rust), lwd = 2.5, bty = "n")
```

![](ratings_files/figure-html/relative-1.png)

The curve band is narrowest near the mean level, where the data are
densest, and opens at both ends. That is the shape any fitted line has.
Extrapolating beyond the highest gauging widens it faster still.

## 3. The two parameters move together

The intercept and exponent of a log-log fit are strongly negatively
correlated. A draw that raises one lowers the other, and the curves
pivot about the data.

``` r

cor_ab <- cor(S[, 1], S[, 2])
set.seed(12)
Sind <- cbind(rnorm(nrow(S), coef(fit)[1], sqrt(V[1, 1])), rnorm(nrow(S), coef(fit)[2], sqrt(V[2, 2])))
par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), cex = 0.85)
rg <- list(x = range(S[, 1], Sind[, 1]), y = range(S[, 2], Sind[, 2]))
plot(S[, 1], S[, 2], pch = 16, cex = 0.4, col = tint(teal, 0.3), xlim = rg$x, ylim = rg$y,
     xlab = "log a", ylab = "b", main = sprintf("With the covariance (r = %.2f)", cor_ab))
plot(Sind[, 1], Sind[, 2], pch = 16, cex = 0.4, col = tint(rust, 0.3), xlim = rg$x, ylim = rg$y,
     xlab = "log a", ylab = "b", main = "Treated as independent")
```

![](ratings_files/figure-html/pairs-1.png)

The practical cost of ignoring the link is the next figure. Draws from
the independent version give a curve band that is too wide across most
of the range. The two agree at the lowest levels, near 1 m, where \\\log
h\\ is zero and the exponent has no effect. The gap then opens to about
three percentage points by 2 m and stays near that to the top.

``` r

ind_draws <- apply(Sind, 1, function(p) exp(p[1] + p[2] * log(hg)))
iq <- t(apply(ind_draws, 1, quantile, c(0.025, 0.975)))
rel_ind <- (iq[, 2] - iq[, 1]) / 2 / curve_hat
par(mar = c(4.2, 4.6, 2.6, 1), cex = 0.9)
plot(hg, 100 * rel_ind, type = "l", lwd = 2.5, col = rust, ylim = c(0, 100 * max(rel_ind) * 1.1),
     xlab = "Level (m)", ylab = "Curve half-width (% of flow)", main = "What ignoring the correlation costs")
lines(hg, 100 * rel_curve, lwd = 2.5, col = teal)
legend("top", c("parameters independent (wrong)", "with covariance"), col = c(rust, teal), lwd = 2.5, bty = "n")
```

![](ratings_files/figure-html/compare-1.png)

## 4. Why it matters for volumes

Two floods computed from one rating share its parameter error. A ratio
of their volumes then benefits from cancellation. Two floods from
separately fitted ratings do not. The plot compares the ratio’s spread
under both assumptions, using the two halves of the month as the two
events.

``` r

e1 <- bf$level_m[bf$dateTime <  as.POSIXct("2024-01-16", tz = "UTC")]
e2 <- bf$level_m[bf$dateTime >= as.POSIXct("2024-01-16", tz = "UTC")]
vol <- function(P, h) sum(exp(P[1] + P[2] * log(h)) * 900) / 1e6
ratio_shared <- apply(S, 1, function(p) vol(p, e1) / vol(p, e2))
set.seed(13)
ratio_sep <- sapply(seq_len(nrow(S)), function(i) vol(S[i, ], e1) / vol(S[sample(nrow(S), 1), ], e2))
est <- vol(coef(fit), e1) / vol(coef(fit), e2)
dens <- function(x) density(x, from = est * 0.85, to = est * 1.15)
d1 <- dens(ratio_shared); d2 <- dens(ratio_sep)
par(mar = c(4.2, 4.4, 2.6, 1), cex = 0.9)
plot(d1, type = "n", ylim = c(0, max(d1$y, d2$y)), xlab = "Volume ratio, first half to second half", main = "Shared against separate rating error")
polygon(d2, col = tint(rust, 0.3), border = rust, lwd = 2)
polygon(d1, col = tint(teal, 0.35), border = teal, lwd = 2)
abline(v = est, lty = 3)
legend("topright", c("same rating (shared)", "two ratings (separate)"), fill = c(tint(teal, 0.35), tint(rust, 0.3)), border = NA, bty = "n")
```

![](ratings_files/figure-html/volumes-1.png)

``` r

c(shared = sd(ratio_shared), separate = sd(ratio_sep))
#>     shared   separate 
#> 0.08871111 0.09759759
```

The shared case is narrower. The separate case ignores that both floods
passed through one gauge and one curve, so it overstates the uncertainty
of the comparison. Exactly how far depends on the levels in each event.
The point is the direction, and that the package records the shared
source rather than leaving the analyst to remember it.

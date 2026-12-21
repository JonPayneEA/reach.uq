# Flow uncertainty

> **In plain English.** Nobody measures a river’s flow every 15 minutes.
> The flow is worked out from the water level using a rating curve, and
> the curve is built from occasional manual flow measurements. So the
> errors in a flow record come mostly from the curve, and the same curve
> is used for every reading. That makes the errors in different readings
> move together. When you add flow up to get a volume, errors that move
> together do not cancel. Errors that are independent from one reading
> to the next mostly do. This page shows how much that single assumption
> changes the answer, using a real month of flow.

The data are one month of real 15-minute flow at Bathford on the River
Avon, downloaded through `reach.io`. The relative flow uncertainty used
below is an **assumption for illustration** and is not a figure for this
gauge. Where the article says “shared” it means the same error applies
to every reading, as a rating error does.

``` r

bf <- read.csv(system.file("extdata", "bathford_flow_level_2024-01.csv", package = "reach.uq"),
               stringsAsFactors = FALSE)
bf$dateTime <- as.POSIXct(bf$dateTime, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
table(bf$flow_quality)
#> 
#>      Good Unchecked 
#>      1576      1400
c(min = min(bf$flow_m3s), max = max(bf$flow_m3s))
#>     min     max 
#>  15.617 268.602
```

About half of the flow readings carry the quality flag Unchecked. The
uncertainty below describes measurement error only. It says nothing
about whether unchecked values are right.

``` r

cu <- 0.05                                     # ASSUMED relative standard uncertainty of a flow reading
make_flow <- function(lambda, cu = 0.05) {
  # lambda is the share of the variance that is common to every reading, such as a rating error
  uq_from_budget(
    uq_budget(
      uq_component("rating", standard_uncertainty = cu * sqrt(lambda), scaling = "relative",
                   dependence_group = "rating"),
      uq_component("random", standard_uncertainty = cu * sqrt(1 - lambda), scaling = "relative")),
    bf$flow_m3s, id = "Bathford", units = "m3/s")
}
q <- make_flow(1)
```

## 1. The record with its uncertainty

A relative uncertainty of 5 per cent is a band that grows with the flow.
At the peak it is wide in absolute terms. The gold stripes mark the
unchecked stretches.

``` r

u <- uq_standard(q); t <- bf$dateTime; y <- q@estimate
op()
plot(t, y, type = "n", ylim = c(0, max(y + 2 * u)), xlab = "", ylab = expression(Flow~(m^3/s)),
     main = "Bathford flow, with 2u under an assumed 5%")
unc <- bf$flow_quality != "Good"
runs <- rle(unc); e <- cumsum(runs$lengths); s <- e - runs$lengths + 1
for (k in which(runs$values)) rect(t[s[k]], -5, t[e[k]], max(y + 2 * u) * 1.1, col = tint(gold, 0.18), border = NA)
polygon(c(t, rev(t)), c(y - 2 * u, rev(y + 2 * u)), col = tint(rust, 0.4), border = NA)
lines(t, y, lwd = 1.6, col = teal)
i <- which.max(y)
points(t[i], y[i], pch = 19, col = rust)
text(t[i], y[i] + 2 * u[i], sprintf("peak %.0f, 2u = %.0f", y[i], 2 * u[i]), pos = 4, cex = 0.8)
legend("topright", c("flow", "plus or minus 2u", "flagged Unchecked"), col = c(teal, tint(rust, 0.4), tint(gold, 0.4)),
       lwd = c(2, 8, 8), bty = "n", cex = 0.85)
```

![](flow_files/figure-html/hydro-1.png)

## 2. The volume depends on what you assume about dependence

Add up the month to get a volume. The uncertainty of the volume depends
on how much of each reading’s error is shared. At one extreme every
error is shared, as with a rating error. At the other every error is
independent. Real records sit between.

``` r

vol <- function(lambda, cu) {
  v <- uq_integrate(make_flow(lambda, cu), dt = 900)
  c(volume = v@estimate / 1e6, u = uq_standard(v) / 1e6)        # million cubic metres
}
vol(1, 0.05)["volume"]
#>  volume 
#> 162.972
lam <- seq(0, 1, length.out = 11)
cus <- c(0.02, 0.05, 0.10)
res <- sapply(cus, function(cu) sapply(lam, function(l) vol(l, cu)["u"]))
op()
plot(lam, res[, 1], type = "n", ylim = c(0, max(res)), xlab = "Share of each reading's error that is common to all readings",
     ylab = expression("Standard uncertainty of the monthly volume ("*Mm^3*")"),
     main = "The dependence you assume moves the answer")
cols <- c(teal, rust, gold)
for (k in 1:3) lines(lam, res[, k], lwd = 2.5, col = cols[k])
abline(v = c(0, 1), lty = 3, col = grey)
text(0.02, max(res) * 0.04, "all independent", adj = 0, cex = 0.8); text(0.98, max(res) * 0.04, "all shared", adj = 1, cex = 0.8)
legend("center", sprintf("%d%% per reading", cus * 100), col = cols, lwd = 2.5, bty = "n", title = "assumed")
```

![](flow_files/figure-html/volume-1.png)

``` r

c(independent = vol(0, 0.05)[["u"]], shared = vol(1, 0.05)[["u"]])
#> independent      shared 
#>   0.2027617   8.1486015
```

With 5 per cent, a fully shared error gives a volume uncertainty about
40 times a fully independent one. That is less than `sqrt(2976)`, which
is about 55, the factor for equal readings. The large flows dominate the
volume, so fewer readings carry the weight and less of the independent
error averages away.

## 3. Watching the volume build up

Cumulative volume against time makes the same point as a picture. The
wide band is the shared case. The thin band is the independent case.

``` r

n <- length(q@estimate); idx <- round(seq(48, n, length.out = 60))
cum_u <- function(lambda) {
  qq <- make_flow(lambda)
  sapply(idx, function(j) uq_standard(uq_weighted_sum(qq, c(rep(900, j), rep(0, n - j)))) / 1e6)
}
us <- cum_u(1); ui <- cum_u(0)
cv <- cumsum(bf$flow_m3s * 900)[idx] / 1e6
tt <- bf$dateTime[idx]
par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), cex = 0.85)
plot(tt, cv, type = "n", ylim = range(c(cv - 2 * us, cv + 2 * us)), xlab = "",
     ylab = expression("Cumulative volume ("*Mm^3*")"), main = "Shared error: the band")
polygon(c(tt, rev(tt)), c(cv - 2 * us, rev(cv + 2 * us)), col = tint(rust, 0.4), border = NA)
lines(tt, cv, lwd = 2, col = "black")
plot(tt, 2 * us, type = "n", ylim = c(0, max(2 * us)), xlab = "", ylab = expression("Half-width of the band, 2u ("*Mm^3*")"),
     main = "Half-width of each band")
polygon(c(tt, rev(tt)), c(2 * us, rev(2 * ui)), col = tint(gold, 0.45), border = NA)
lines(tt, 2 * us, lwd = 2.5, col = rust); lines(tt, 2 * ui, lwd = 2.5, col = teal)
legend("topleft", c("fully shared", "fully independent"), col = c(rust, teal), lwd = 2.5, bty = "n")
```

![](flow_files/figure-html/cumulative-1.png)

The left panel is the shared case. The independent band is too thin to
see on that scale, so the right panel compares the half-widths of the
two directly.

## 4. Comparing two floods

Often the question is not the size of one volume but how two compare. If
one rating error applies to both floods, it cancels in the ratio. The
package knows this because both volumes carry the same source.

``` r

i1 <- which.max(bf$flow_m3s)
far <- abs(seq_along(bf$flow_m3s) - i1) > 96 * 4
i2 <- which(far)[which.max(bf$flow_m3s[far])]
win <- function(i) as.numeric(abs(seq_len(n) - i) <= 96 * 2) * 900
ratio_u <- function(lambda) {
  qq <- make_flow(lambda)
  v1 <- uq_weighted_sum(qq, win(i1)); v2 <- uq_weighted_sum(qq, win(i2))
  r <- uq_ratio(v2, v1)
  c(est = r@estimate, u = uq_standard(r))
}
r_sh <- ratio_u(1); r_in <- ratio_u(0)
rbind(shared = r_sh, independent = r_in)
#>                   est            u
#> shared      0.5313358 3.469447e-18
#> independent 0.5313358 2.268308e-03
```

``` r

op(); par(mar = c(4.2, 9, 2.6, 2))
m <- rbind(`shared error` = r_sh, `independent error` = r_in)
plot(NA, xlim = m[1, "est"] * c(0.9, 1.1), ylim = c(0.5, 2.5), yaxt = "n",
     xlab = "Volume of the second flood divided by the first", ylab = "", main = "Comparing two floods: shared error cancels")
axis(2, 1:2, rownames(m), las = 1, tick = FALSE)
cl <- c(rust, teal)
segments(m[, "est"] - 2 * m[, "u"], 1:2, m[, "est"] + 2 * m[, "u"], 1:2, lwd = 7, col = tint(cl, 0.6))
points(m[, "est"], 1:2, pch = 19, cex = 1.3, col = cl)
abline(v = m[1, "est"], lty = 3, col = grey)
```

![](flow_files/figure-html/events-plot-1.png)

Under the shared assumption the ratio has no uncertainty at all. That is
an extreme result with a plain cause. The assumed shared error is one
constant multiplier on every reading, and a constant multiplier cancels
completely in a ratio. A real rating error is not constant. It changes
with stage, so the large and small parts of a flood are affected
differently and the cancellation is only partial.
[`vignette("ratings")`](https://jonpayneea.github.io/reach.uq/articles/ratings.md)
shows that case with a fitted rating. The independent assumption gives a
small but non-zero uncertainty, because each flood is the sum of many
readings.

## 5. What this does not cover

A flow reading has more doubt than a single relative percentage. The
rating curve may be extrapolated at the top end, where flood flows are
rarely gauged. The curve may drift with the channel. The package does
not invent these. They need evidence about the rating, and
[`vignette("ratings")`](https://jonpayneea.github.io/reach.uq/articles/ratings.md)
shows how a rating’s parameters carry uncertainty.

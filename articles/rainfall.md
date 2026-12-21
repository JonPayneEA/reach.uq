# Rainfall uncertainty

> **In plain English.** A rain gauge does not measure rain exactly.
> Three things limit it. The gauge reads in steps, so a 0.2 mm reading
> could really be anything near that. Its calibration may be a few per
> cent out, and that error is the same on every reading from that gauge.
> Wind can also blow rain past it, so it can catch less than falls. This
> page shows how each of those carries into a single 15-minute reading,
> into a monthly total, and into an average over several gauges. The
> main lesson is that the shared calibration error does not average away
> over time, and that what you assume about it decides the answer.

The data are one month of real 15-minute rainfall from three Environment
Agency gauges near Bristol, downloaded through `reach.io`. The 5 per
cent calibration uncertainty used below is an **assumption for
illustration**. It is not a measurement of these gauges. Replace it with
evidence before using any number.

``` r

rg <- read.csv(system.file("extdata", "rain_gauges_2024-01.csv", package = "reach.uq"),
               stringsAsFactors = FALSE)
rg$dateTime <- as.POSIXct(rg$dateTime, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
w <- reshape(rg[, c("dateTime", "gauge", "rain_mm")], idvar = "dateTime", timevar = "gauge", direction = "wide")
names(w) <- sub("rain_mm\\.", "", names(w)); w <- w[order(w$dateTime), ]
gauges <- c("Paulton", "Barrow Gurney", "Keynsham")
ok <- complete.cases(w[, gauges])
c(steps = nrow(w), usable_in_all_three = sum(ok))
#>               steps usable_in_all_three 
#>                2976                2949
```

## 1. What the data look like first

Before any uncertainty, check the data. Two things stand out. One gauge
is flagged Suspect for every step of the month. Another has 27 missing
steps. A missing value is not zero, and the package keeps it that way.

``` r

q <- reshape(rg[, c("dateTime", "gauge", "quality")], idvar = "dateTime", timevar = "gauge", direction = "wide")
q <- q[order(q$dateTime), ]; names(q) <- sub("quality\\.", "", names(q))
code <- sapply(gauges, function(g) match(q[[g]], c("Good", "Suspect", "Missing")))
par(mar = c(5, 8, 2.4, 1), cex = 0.85)
image(q$dateTime, 1:3, code, col = c(teal, gold, rust), breaks = c(0.5, 1.5, 2.5, 3.5), yaxt = "n",
      xlab = "", ylab = "", main = "Quality flag of every 15-minute step", xaxt = "n")
axis(2, 1:3, gauges, las = 1, tick = FALSE)
axis.POSIXct(1, q$dateTime, format = "%d %b")
legend("bottom", c("Good", "Suspect", "Missing"), fill = c(teal, gold, rust), bty = "n", horiz = TRUE, cex = 0.85, inset = c(0, -0.5), xpd = TRUE)
```

![](rainfall_files/figure-html/quality-1.png)

## 2. One reading: where its uncertainty comes from

For a single 15-minute reading, two terms combine. The resolution term
is fixed. The calibration term grows with the depth. Below a certain
depth the resolution dominates. Above it the calibration dominates.

``` r

d <- 0.2; cal <- 0.05
depth <- seq(0, 4, length.out = 200)
u_res <- uq_resolution(d); u_cal <- cal * depth; u_tot <- sqrt(u_res^2 + u_cal^2)
cross <- u_res / cal
cross
#> [1] 1.154701
op()
plot(depth, u_tot, type = "n", ylim = c(0, max(u_tot)), xlab = "Rainfall in the 15 minutes (mm)",
     ylab = "Standard uncertainty (mm)", main = "What limits one reading")
polygon(c(depth, rev(depth)), c(rep(0, 200), rev(rep(u_res, 200))), col = tint(gold, 0.5), border = NA)
polygon(c(depth, rev(depth)), c(rep(u_res, 200), rev(pmax(u_res, u_tot))), col = tint(rust, 0.45), border = NA)
lines(depth, u_tot, lwd = 2.5, col = "black"); abline(h = u_res, lty = 2, col = grey)
abline(v = cross, lty = 3, col = grey)
text(cross, max(u_tot) * 0.15, sprintf("equal at %.1f mm", cross), pos = 4, cex = 0.85)
legend("topleft", c("resolution (0.2 mm steps)", "added by 5% calibration", "combined"),
       fill = c(tint(gold, 0.5), tint(rust, 0.45), NA), border = NA, lty = c(NA, NA, 1), lwd = c(NA, NA, 2.5), bty = "n")
```

![](rainfall_files/figure-html/decompose-1.png)

## 3. The wettest hours, with their uncertainty

The bars are the readings. The vertical lines are plus and minus two
standard uncertainties. Dry steps still carry the resolution term, so
the lines do not shrink to nothing.

``` r

g <- uq_rainfall(w$Paulton[ok], id = "Paulton", resolution = 0.2, calibration_rel = cal,
                 calibration_id = "cal_Paulton")
tm <- w$dateTime[ok]; i <- which.max(g@estimate); win <- (i - 24):(i + 24)
u <- uq_standard(g)[win]; y <- g@estimate[win]
op()
plot(tm[win], y, type = "h", lwd = 5, col = tint(grey, 0.6), xlab = "", ylab = "Rainfall (mm per 15 minutes)",
     ylim = c(0, max(y + 2 * u) * 1.05), main = "Paulton: the wettest 12 hours")
segments(tm[win], pmax(0, y - 2 * u), tm[win], y + 2 * u, col = teal, lwd = 2)
points(tm[win], y, pch = 19, cex = 0.5, col = teal)
legend("topright", c("reading", "reading plus or minus 2u"), col = c(grey, teal), lwd = c(5, 2), bty = "n")
```

![](rainfall_files/figure-html/storm-1.png)

## 4. A monthly total: the assumption is the answer

Adding up a month of readings does not average out the calibration
error, because it is the same error on every reading. So the total’s
uncertainty is almost entirely the calibration you assumed. The
resolution part of a total is taken as one tip, for the reason given in
section 6. Compare three assumed values.

``` r

scen <- c(0.02, 0.05, 0.10)
tot <- do.call(rbind, lapply(gauges, function(gname) {
  do.call(rbind, lapply(scen, function(cl) {
    q <- uq_rainfall(w[[gname]][ok], id = gname, calibration_rel = cl, calibration_id = paste0("cal_", gname))
    t <- uq_weighted_sum(q, rep(1, length(q@estimate)))
    # resolution of a tipping-bucket total is bounded by about one tip (section 6)
    if (gname != "Keynsham") t <- uq_sum(t, uq_quantity(0, u = uq_resolution(0.2), id = paste0("tip_", gname)))
    data.frame(gauge = gname, cal = cl, total = t@estimate, u = uq_standard(t))
  }))
}))
tot
#>           gauge  cal  total        u
#> 1       Paulton 0.02 97.800 1.956852
#> 2       Paulton 0.05 97.800 4.890341
#> 3       Paulton 0.10 97.800 9.780170
#> 4 Barrow Gurney 0.02 83.400 1.668999
#> 5 Barrow Gurney 0.05 83.400 4.170400
#> 6 Barrow Gurney 0.10 83.400 8.340200
#> 7      Keynsham 0.02 98.938 1.978760
#> 8      Keynsham 0.05 98.938 4.946900
#> 9      Keynsham 0.10 98.938 9.893800
op()
xs <- rep(1:3, each = 3) + rep(c(-0.22, 0, 0.22), 3)
plot(xs, tot$total, pch = ifelse(tot$gauge == "Barrow Gurney", 1, 19), cex = 1.2,
     col = rep(c(teal, rust, gold), 3)[1:9], xaxt = "n", xlim = c(0.5, 3.5),
     ylim = range(c(tot$total - 2 * tot$u, tot$total + 2 * tot$u)),
     xlab = "", ylab = "Monthly total (mm)", main = "Total with 2u under three assumed calibrations")
segments(xs, tot$total - 2 * tot$u, xs, tot$total + 2 * tot$u, lwd = 3, col = rep(c(teal, rust, gold), 3)[1:9])
axis(1, 1:3, paste0(gauges, ifelse(gauges == "Barrow Gurney", "\n(Suspect)", "")), tick = FALSE, padj = 0.6)
legend("topleft", sprintf("calibration %d%%", scen * 100), col = c(teal, rust, gold), lwd = 3, bty = "n", cex = 0.85)
```

![](rainfall_files/figure-html/totals-1.png)

The hollow marker is the gauge flagged Suspect for the whole month. Its
numbers are shown and are not endorsed. Keynsham has no resolution term
because its smallest non-zero reading is not a whole tip size, so its
resolution is not assessed.

## 5. Averaging gauges: independent or shared?

An average over three gauges helps only if their errors are independent.
If one cause is common to all three, such as one calibration method,
averaging gains nothing. The package tracks this by source name.

``` r

areal_u <- function(cl, shared) {
  qs <- lapply(gauges, function(gname) uq_rainfall(w[[gname]][ok], id = gname, calibration_rel = cl,
        calibration_id = if (shared) "cal_all" else paste0("cal_", gname)))
  uq_standard(uq_weighted_sum(uq_combine(qs), rep(1 / 3, 3 * sum(ok))))
}
cl <- seq(0.01, 0.10, length.out = 10)
ui <- sapply(cl, areal_u, shared = FALSE); us <- sapply(cl, areal_u, shared = TRUE)
op()
plot(cl * 100, us, type = "n", ylim = c(0, max(us)), xlab = "Assumed calibration uncertainty (%)",
     ylab = "Standard uncertainty of the 3-gauge mean total (mm)", main = "Averaging helps only if the errors are independent")
polygon(c(cl * 100, rev(cl * 100)), c(ui, rev(us)), col = tint(gold, 0.5), border = NA)
lines(cl * 100, us, lwd = 2.5, col = rust); lines(cl * 100, ui, lwd = 2.5, col = teal)
text(8, mean(c(ui[8], us[8])), "what sharing the\nsource costs", cex = 0.85)
legend("topleft", c("one calibration source shared by all three", "independent calibration per gauge"),
       col = c(rust, teal), lwd = 2.5, bty = "n")
```

![](rainfall_files/figure-html/areal-1.png)

``` r

c(independent = ui[5], shared = us[5], ratio = us[5] / ui[5])
#> independent      shared       ratio 
#>    2.703348    4.668967    1.727105
```

Three gauges with independent errors cut the uncertainty by about a
factor of `sqrt(3)`. Shared errors cut it by none.

## 6. A known weakness: resolution over a whole month

The package applies the resolution term as independent noise at every
step, including dry ones. For a tipping bucket, the error in a total is
bounded by about one tip, because the tips are counted, not guessed. So
the package overstates the resolution part of a monthly total.

``` r

p <- uq_rainfall(w$Paulton[ok], id = "P", resolution = 0.2)          # resolution term only
u_pkg <- uq_standard(uq_weighted_sum(p, rep(1, length(p@estimate))))
u_tip <- uq_resolution(0.2)
vals <- c(`package, per step` = u_pkg, `one-tip bound` = u_tip)
op(); par(mar = c(4.2, 9, 2.6, 3))
bp <- barplot(rev(vals), horiz = TRUE, las = 1, col = c(teal, rust), xlim = c(0, u_pkg * 1.25),
              xlab = "Resolution part of the monthly total, standard uncertainty (mm)",
              main = "Paulton: the same term, two models")
text(rev(vals), bp, sprintf("%.2f mm", rev(vals)), pos = 4)
```

![](rainfall_files/figure-html/caveat-1.png)

The honest figure for a tipping bucket is the smaller one, and sections
4 and 5 use it. Per-step uncertainty in section 2 is unaffected. The
limitation is recorded in `documentation/scientific_limitations.md`.

# Level uncertainty

> **In plain English.** A level logger reports how high the water is
> above a fixed reference point called the datum. Three things limit it.
> The sensor has an accuracy, and that error differs from one reading to
> the next. It reads in small steps, which adds a little more. The datum
> itself may be a few millimetres out, and if so it is out by the same
> amount on every reading. That last error is the awkward one. It does
> not average away, and it moves the whole record up or down together.
> It does, however, cancel when you subtract one reading from another.
> So a *rise* in level is known much better than the level itself. This
> page shows that with real data.

The data are one month of real 15-minute level at Bathford on the River
Avon, downloaded through `reach.io`. The instrument profile below is
**illustrative**. The accuracy, resolution and datum values are
assumptions chosen to show the method. They are not an assessment of
this gauge. Replace them with evidence.

``` r

bf <- read.csv(system.file("extdata", "bathford_flow_level_2024-01.csv", package = "reach.uq"),
               stringsAsFactors = FALSE)
bf$dateTime <- as.POSIXct(bf$dateTime, format = "%Y-%m-%dT%H:%M:%SZ", tz = "UTC")
c(steps = nrow(bf), min_m = min(bf$level_m), max_m = max(bf$level_m))
#>    steps    min_m    max_m 
#> 2976.000    0.988    4.237
```

## 1. The assumed instrument

``` r

datum_u <- 0.010                       # assumed shared datum uncertainty, m
make_profile <- function(datum) uq_instrument_profile("illustrative_logger", "0.1", "pressure transducer",
  components = list(
    uq_component("accuracy",   standard_uncertainty = 0.003),
    uq_component("resolution", standard_uncertainty = uq_resolution(0.001)),
    uq_component("datum",      standard_uncertainty = datum, dependence_group = "zero")),
  status = "illustrative")
h <- uq_stage(bf$level_m, make_profile(datum_u), id = "bathford", units = "m")
uq_components(h, element = 1)
#>                                source     variance     standard        share
#> 1                       bathford/zero 1.000000e-04 0.0100000000 0.9167303285
#> 2   bathford/accuracy (element-level) 9.000000e-06 0.0030000000 0.0825057296
#> 3 bathford/resolution (element-level) 8.333333e-08 0.0002886751 0.0007639419
```

Which cause matters most?

``` r

cmp <- uq_components(h, element = 1)
lab <- sub("bathford/", "", sub(" \\(element-level\\)", "", cmp$source))
lab[lab == "zero"] <- "datum (shared)"
op(); par(mar = c(4.2, 10, 2.6, 4))
bp <- barplot(rev(cmp$share * 100), horiz = TRUE, names.arg = rev(lab), las = 1,
              col = rev(c(rust, teal, teal)[seq_len(nrow(cmp))]), xlim = c(0, 125),
              xlab = "Share of the variance of one reading (%)", main = "Where one reading's doubt comes from")
text(rev(cmp$share * 100), bp, sprintf("u = %.4f m", rev(cmp$standard)), pos = 4, cex = 0.85)
```

![](level_files/figure-html/share-1.png)

The shared datum is the largest single cause. It is also the one that
behaves differently from the others.

## 2. The whole record moves together

The datum error is not scatter on each reading. It is one offset for the
whole record. It is easiest to see by looking at a short stretch of the
record at two different times.

``` r

i <- which.max(bf$level_m); U <- 2 * datum_u
panel <- function(idx, title) {
  t <- bf$dateTime[idx]; y <- bf$level_m[idx]; mid <- mean(range(y))
  plot(t, y, type = "n", ylim = mid + c(-0.07, 0.07), xlab = "", ylab = "Level (m)", main = title)
  polygon(c(t, rev(t)), c(y - U, rev(y + U)), col = tint(rust, 0.3), border = NA)
  lines(t, y + U, lty = 2, col = rust); lines(t, y - U, lty = 2, col = rust)
  lines(t, y, lwd = 2.5, col = teal)
}
par(mfrow = c(1, 2), mar = c(4.2, 4.4, 2.6, 1), cex = 0.85)
panel((i - 96 * 2):(i - 96 * 2 + 36), "Quiet period")
panel((i - 4):(i + 4), "At the flood peak (crest)")
```

![](level_files/figure-html/shift-1.png)

Both panels have the same vertical span of 14 cm. The band is the same
width in each, because it is the same single offset applied to every
reading. The dashed lines are the record shifted up and down by two
datum uncertainties.

## 3. A level against a rise

Now compare two questions about the same peak. How high was the peak?
How much did the water rise from the quiet level before it? The package
subtracts the two readings. Their shared datum cancels exactly.

``` r

base <- (i - 96 * 3) - 1 + which.min(bf$level_m[(i - 96 * 3):(i - 1)])    # quietest step in the 3 days before
pair <- uq_subset(h, c(i, base))
rise <- uq_weighted_sum(pair, c(1, -1))
level_peak <- uq_subset(h, i)
c(peak_level = bf$level_m[i], rise = rise@estimate,
  u_level = uq_standard(level_peak), u_rise = uq_standard(rise))
#>  peak_level        rise     u_level      u_rise 
#> 4.237000000 1.499000000 0.010444297 0.004262237
uq_components(rise)
#>                     source     variance     standard       share
#> 1   bathford/accuracy::359 9.000000e-06 0.0030000000 0.495412844
#> 2   bathford/accuracy::431 9.000000e-06 0.0030000000 0.495412844
#> 3 bathford/resolution::359 8.333333e-08 0.0002886751 0.004587156
#> 4 bathford/resolution::431 8.333333e-08 0.0002886751 0.004587156
```

``` r

cl <- uq_components(level_peak, element = 1); cr <- uq_components(rise, element = 1)
datum_l <- sum(cl$standard[grepl("zero", cl$source)]); other_l <- sqrt(sum(cl$standard[!grepl("zero", cl$source)]^2))
datum_r <- sum(cr$standard[grepl("zero", cr$source)]); other_r <- sqrt(sum(cr$standard[!grepl("zero", cr$source)]^2))
m <- rbind(`peak level` = c(datum_l, other_l), `rise to the peak` = c(datum_r, other_r))
op(); par(mar = c(4.2, 9, 2.6, 4))
bp <- barplot(t(m), horiz = TRUE, las = 1, col = c(rust, teal), xlim = c(0, max(rowSums(m)) * 1.5),
              xlab = "Standard uncertainty (m), shown by source", main = "The datum cancels in a rise")
text(rowSums(m), bp, sprintf("u = %.4f m", c(uq_standard(level_peak), uq_standard(rise))), pos = 4, cex = 0.85)
legend("topright", c("shared datum", "accuracy and resolution"), fill = c(rust, teal), bty = "n")
```

![](level_files/figure-html/rise-plot-1.png)

The rise has a smaller uncertainty than the level. The reduction is
large only because the datum dominates the level.

## 4. How much does the datum assumption matter?

The datum value here is assumed. See how the two answers respond to it.

``` r

dv <- seq(0, 0.03, length.out = 13)
res <- t(sapply(dv, function(d) {
  hh <- uq_stage(bf$level_m[c(i, base)], make_profile(d), id = "s", units = "m")
  c(level = uq_standard(uq_subset(hh, 1)), rise = uq_standard(uq_weighted_sum(hh, c(1, -1))))
}))
op()
plot(dv * 100, res[, "level"] * 100, type = "n", ylim = c(0, max(res) * 100),
     xlab = "Assumed datum uncertainty (cm)", ylab = "Standard uncertainty (cm)",
     main = "Absolute level depends on the datum. A rise does not")
polygon(c(dv * 100, rev(dv * 100)), c(res[, "level"] * 100, rev(res[, "rise"] * 100)), col = tint(rust, 0.3), border = NA)
lines(dv * 100, res[, "level"] * 100, lwd = 2.5, col = rust); lines(dv * 100, res[, "rise"] * 100, lwd = 2.5, col = teal)
legend("topleft", c("level at the peak", "rise to the peak"), col = c(rust, teal), lwd = 2.5, bty = "n")
```

![](level_files/figure-html/sens-1.png)

The flat line is the point. If a question depends only on changes in
level, such as how fast a river rose, the datum uncertainty drops out.
If it depends on the absolute level, such as whether the water passed a
threshold, it does not.

## 5. A caution

The cancellation holds while the datum is unchanged between the two
readings. If the sensor was moved or re-levelled in between, the datum
is no longer the same source, and the two readings should carry
different source names. The package cannot know that. You must say so.

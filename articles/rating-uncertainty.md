# Stage, rating and discharge uncertainty

> **In plain English.** A flow record is only as good as the curve that
> turns level into flow. This page shows the pattern for passing any
> such curve to the package, so that doubt about the level and doubt
> about the curve both reach the flow. It uses invented numbers. For a
> real month of data, see
> [`vignette("ratings")`](https://jonpayneea.github.io/reach.uq/articles/ratings.md).

The rating relationship belongs to `reach.rate`. Here a closure stands
in for it. The pattern is the same for any domain function: pass it to
[`uq_propagate()`](https://jonpayneea.github.io/reach.uq/reference/uq_propagate.md).

All uncertainty values below are **invented for illustration**. They are
not evidence about any gauge or instrument.

## Stage with a shared datum

A stage budget has an independent instrument term and a datum error that
every timestep shares.

``` r

profile <- uq_instrument_profile(
  "illustration", "0.1", "pressure_transducer",
  components = list(
    uq_component("accuracy", standard_uncertainty = 0.002),
    uq_component("datum", standard_uncertainty = 0.005, dependence_group = "zero")),
  status = "illustrative")

stage <- c(0.8, 1.4, 2.2, 3.0, 1.1)
h <- uq_stage(stage, profile, id = "gauge_A", units = "m")
round(uq_covariance(h), 6)
#>         [,1]    [,2]    [,3]    [,4]    [,5]
#> [1,] 2.9e-05 2.5e-05 2.5e-05 2.5e-05 2.5e-05
#> [2,] 2.5e-05 2.9e-05 2.5e-05 2.5e-05 2.5e-05
#> [3,] 2.5e-05 2.5e-05 2.9e-05 2.5e-05 2.5e-05
#> [4,] 2.5e-05 2.5e-05 2.5e-05 2.9e-05 2.5e-05
#> [5,] 2.5e-05 2.5e-05 2.5e-05 2.5e-05 2.9e-05
```

The off-diagonal is \\u\_\delta^2 = 0.005^2\\ for every pair of
timesteps.

## Through a rating

A power-law rating \\Q = C (h - a)^b\\ with uncertain parameters. Each
parameter is a scalar source. It is the same random variable at every
timestep.

``` r

C <- uq_quantity(10, u = 0.2, id = "C")
a <- uq_quantity(0.1, u = 0.005, id = "a")
b <- uq_quantity(1.6, u = 0.03, id = "b")

rating <- function(h, C, a, b) C * (h - a)^b
jacobian <- function(h, C, a, b) {
  d <- h - a
  list(C * b * d^(b - 1), d^b, -C * b * d^(b - 1), C * d^b * log(d))
}

Q <- uq_propagate(list(h = h, C = C, a = a, b = b), rating, jacobian = jacobian,
                  id = "Q_A", units = "m3/s")
uq_summary(Q)[, c("estimate", "standard", "relative")]
#>    estimate  standard   relative
#> 1  5.651411 0.1595078 0.02822442
#> 2 15.216311 0.3548208 0.02331845
#> 3 32.775617 0.9977852 0.03044291
#> 4 54.933440 2.0821771 0.03790364
#> 5 10.000000 0.2320000 0.02320000
```

The output still names the sources that produced it, so the attribution
is exact.

``` r

uq_components(Q)
#>                             source    variance   standard       share
#> 4                                b 0.725798116 0.85193786 0.655501903
#> 2                                C 0.356431875 0.59701916 0.321910139
#> 1                     gauge_A/zero 0.011578841 0.10760502 0.010457388
#> 3                                a 0.011578841 0.10760502 0.010457388
#> 5 gauge_A/accuracy (element-level) 0.001852615 0.04304201 0.001673182
```

## Why source identity matters for a flood response

A flood response is the peak minus the baseline. Both discharges share
the datum and the rating parameters, so most of their uncertainty
cancels.

``` r

peak <- uq_subset(Q, 4)
base <- uq_subset(Q, 1)
response <- uq_difference(peak, base)
c(peak = uq_standard(peak), baseline = uq_standard(base),
  response = uq_standard(response))
#>      peak  baseline  response 
#> 2.0821771 0.1595078 2.0701703
```

Treating the two as independent would give 2.088. The difference is the
cost of ignoring shared sources.

## Event volume

``` r

V <- uq_integrate(Q, dt = 900, units = "m3")
c(volume = V@estimate, standard = uq_standard(V))
#>    volume  standard 
#> 106719.10   3198.78
```

## Rating residual statistics

Gauged against rated discharge, on the log scale. The factor \\F =
\exp(s_e)\\ and the coefficient of variation are different quantities.

``` r

set.seed(3)
rated <- c(2, 4, 8, 16, 32, 64)
gauged <- rated * exp(rnorm(6, sd = 0.06))
res <- uq_log_residual_statistics(gauged, rated)
res
#> <uq_log_residuals> n = 6 (0 missing, 0 non-positive removed)
#>   mean log bias: -0.01922   s_e: 0.03629 (divisor 5, centred on mean)
#>   F = exp(s_e): 1.037   CV = sqrt(exp(s_e^2) - 1): 0.0363
uq_log_interval(rated[3], res$sd_log, k = 2, kind = "residual_variability")
#> <uq_interval> expanded_uncertainty  n = 1  [units not set]
#>   lower: 7.44
#>   upper: 8.6022
#>   level: not asserted   k: 2
#>   basis: Q * exp(+/- k s), k = 2; log-scale residual_variability; coverage not asserted
```

An interval for scatter about the rating is not an interval for the
rating itself. `kind` is required for that reason.

## Where first order is not enough

Near a segment boundary or a discontinuity, a derivative sees nothing of
the step. Monte Carlo propagation does.

``` r

step_rating <- function(h) ifelse(h < 2, 10 * h, 10 * h + 4)
hb <- uq_quantity(2.001, u = 0.01, id = "h_boundary")
c(first_order = uq_standard(uq_propagate(hb, step_rating)),
  monte_carlo = uq_monte_carlo(hb, step_rating, n = 20000, seed = 1)@sd)
#> first_order monte_carlo 
#>     0.10000     2.07312
```

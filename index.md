# reach.uq

Uncertainty quantification for the flode ecosystem.

The domain packages define physical and statistical relationships.
`reach.uq` represents uncertainty and propagates it through those
relationships. Application packages interpret the result.

**Status: development, version 0.0.0.9000.** Phases 0 and 1 of the
specification are complete. The equation-based parts of Phases 2, 4 and
6 are implemented from the JCGM equations. No UKCEH source code has been
supplied, so no UKCEH method is implemented or claimed to be reproduced.
See `documentation/`.

## The idea

A `uq_quantity` is a reference estimate plus loadings on named,
independent sources. Two quantities that use the same source name share
a random variable, so dependence survives every later calculation:

``` r

library(reach.uq)

x <- uq_quantity(10, u = 2, id = "x")
uq_standard(uq_difference(x, x))      # 0: the same source cancels

# A gauge-zero error shared by every timestep
h <- uq_quantity(c(1.2, 1.5, 2.1), u = 0.002, id = "stage")
h <- uq_shared_source(h, "gauge_zero", u = 0.005)

# Through a rating, supplied as a closure by the domain package
C <- uq_quantity(10, u = 0.2, id = "C")
Q <- uq_propagate(list(h = h, C = C), function(h, C) C * h^1.6)
uq_components(Q)                      # which source contributes what
```

Covariance is stored as `LL' + diag(a^2)`, never densely. A ten-year
15-minute record (about 350,000 steps) integrates in seconds and a few
hundred megabytes.

## Examples

Each figure below is computed by the package. The scripts are in
`inst/examples/`.

### Real rain gauge data through reach.io

One month (January 2024) of 15-minute rainfall for three Environment
Agency gauges near Bristol, downloaded with
`reach.io::download_hydrology()`.

![Paulton gauge: the wettest 12 hours with 2u bars, and the month’s
accumulation with its 2u band](reference/figures/rain-gauge.png)

Paulton gauge: the wettest 12 hours with 2u bars, and the month’s
accumulation with its 2u band

| Gauge | Monthly total (mm) | Standard uncertainty (mm) | Note |
|----|---:|---:|----|
| Paulton | 97.8 | 5.0 | Good, 0.2 mm tip size |
| Barrow Gurney | 83.4 | 4.2 | Flagged Suspect for every step |
| Keynsham | 98.9 | 4.9 | 27 steps missing, resolution not assessed |

The 5 per cent calibration uncertainty is an **assumption** for
illustration. It is not a measurement of these gauges, and it dominates
every total. Naming the calibration source as shared across the three
gauges raises the uncertainty of their mean from 2.7 mm to 4.7 mm.

The example also exposed a limitation.
[`uq_rainfall()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall.md)
treats the resolution term as independent noise at every step with rain.
For a tipping bucket that overstates the accumulated resolution
uncertainty. See `validation/rain_gauge_example.md` and limitation 15 in
`documentation/scientific_limitations.md`.

### Shared error against independent noise

Summing n readings of u = 1 gives u = sqrt(n) when the error is
independent and u = n when one systematic source is shared.

![Standard uncertainty of a sum against the number of readings, for
shared and independent
error](reference/figures/shared-vs-independent.png)

Standard uncertainty of a sum against the number of readings, for shared
and independent error

### First order against Monte Carlo

A first-order result is only as good as the linearisation. At a step in
a rating, the derivative sees almost none of the discontinuity. Monte
Carlo does.

![Monte Carlo draws split across a rating step, with the narrow
first-order band](reference/figures/first-order-vs-monte-carlo.png)

Monte Carlo draws split across a rating step, with the narrow
first-order band

### Correlated error through time

[`uq_correlated()`](https://jonpayneea.github.io/reach.uq/reference/uq_correlated.md)
builds temporal or spatial dependence from a kernel while keeping
marginal variances exact.

![Six realisations of exponentially correlated
error](reference/figures/correlated-errors.png)

Six realisations of exponentially correlated error

For the equations behind each of these, see the user guide:
[`vignette("user-guide")`](https://jonpayneea.github.io/reach.uq/articles/user-guide.md).
[`vignette("methods-gallery")`](https://jonpayneea.github.io/reach.uq/articles/methods-gallery.md)
has one worked example with a figure for each method. The real-data
articles cover
[`vignette("rainfall")`](https://jonpayneea.github.io/reach.uq/articles/rainfall.md),
[`vignette("level")`](https://jonpayneea.github.io/reach.uq/articles/level.md),
[`vignette("flow")`](https://jonpayneea.github.io/reach.uq/articles/flow.md)
and
[`vignette("ratings")`](https://jonpayneea.github.io/reach.uq/articles/ratings.md).

## What it provides

- Uncertain quantities, components, budgets and intervals with explicit
  semantics.
- Type A, Type B and resolution evaluation. No default distribution is
  assumed.
- Covariance validation that rejects invalid matrices and repairs
  nothing.
- Weighted sums, time integration, sum, difference, product, ratio and
  water balance.
- First-order propagation with analytical, supplied or numerical
  Jacobians.
- Monte Carlo propagation with per-source random streams, batching and
  recorded seeds.
- Bootstrap with an explicit resampling unit.
- Stage, rainfall and undercatch measurement models.
- Log-residual rating statistics, with the divisor stated.

## Boundaries

`reach.uq` imports only `S7`, `cli`, `stats` and `utils`. It does not
import `reach.rate`, `reach.hydro` or `reach.io`. Domain functions
arrive as closures.

## Installation

``` r

# install.packages("remotes")
remotes::install_github("JonPayneEA/reach.uq")
```

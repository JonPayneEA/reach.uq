# reach.uq

Uncertainty quantification for the flode ecosystem.

The domain packages define physical and statistical relationships. `reach.uq`
represents uncertainty and propagates it through those relationships.
Application packages interpret the result.

**Status: development, version 0.0.0.9000.** Phases 0 and 1 of the specification
are complete. The equation-based parts of Phases 2, 4 and 6 are implemented from
the JCGM equations. No UKCEH source code has been supplied, so no UKCEH method
is implemented or claimed to be reproduced. See `documentation/`.

## The idea

A `uq_quantity` is a reference estimate plus loadings on named, independent
sources. Two quantities that use the same source name share a random variable, so
dependence survives every later calculation:

```r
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

Covariance is stored as `LL' + diag(a^2)`, never densely. A ten-year 15-minute
record (about 350,000 steps) integrates in seconds and a few hundred megabytes.

## What it provides

- Uncertain quantities, components, budgets and intervals with explicit semantics.
- Type A, Type B and resolution evaluation. No default distribution is assumed.
- Covariance validation that rejects invalid matrices and repairs nothing.
- Weighted sums, time integration, sum, difference, product, ratio and water balance.
- First-order propagation with analytical, supplied or numerical Jacobians.
- Monte Carlo propagation with per-source random streams, batching and recorded seeds.
- Bootstrap with an explicit resampling unit.
- Stage, rainfall and undercatch measurement models.
- Log-residual rating statistics, with the divisor stated.

## Boundaries

`reach.uq` imports only `S7`, `cli`, `stats` and `utils`. It does not
import `reach.rate`, `reach.hydro` or `reach.io`. Domain functions arrive as
closures.

## Installation

```r
# install.packages("remotes")
remotes::install_github("JonPayneEA/reach.uq")
```

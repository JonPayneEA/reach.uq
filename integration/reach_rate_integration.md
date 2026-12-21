# reach.rate integration

**Status: the resampling engine of `rating_uncertainty()` now runs in reach.uq. The rest is specification only.**

On branch `claude/wonderful-gates-ro7zhz` of reach.rate, `rating_uncertainty()` calls `uq_refit_bands()` for the draws, the shared gauging-error factor and the quantile bands, and `uq_range_variants()` for the structural range. The refit stays in reach.rate and is passed in as a function. With a fixed seed the bands are identical to the previous release (one group and three groups checked), and reach.rate's full suite passes (4204 expectations, 0 failed, 1 skipped). reach.rate now imports reach.uq. The `FlodeUncertainty` class, the evidence checks and the structure variants stay in reach.rate, because they need its rating classes. The parameter-covariance question below (G-05, G-06) is still open.

## What reach.rate already has

`rating_uncertainty()` returns a `FlodeUncertainty` with sampling, gauging, structure and combined bands. Gaugings sharing a `group_by` value share an error. `rating_bootstrap()` and `rating_sensitivity()` exist. `weir_equations.R` combines coefficient and head uncertainty in quadrature.

## What reach.uq needs

Either a parameter covariance matrix for a fitted rating, or a matrix of coherent parameter draws, plus a function that evaluates the rating at given stage and parameters. With those, `uq_propagate` and `uq_monte_carlo` give discharge uncertainty that keeps the rating's shared source across events.

## Open questions (read before any change)

1. Does `FlodeRating` expose the covariance? (G-05)
2. Does `FlodeUncertainty` keep draws, or only bands? (G-06)
3. The specification's `rating_predict_uq()` does not exist. Propose a name only after question 1. (G-13)

## Consequence of change

reach.rate has no reach.utils dependency and 49 test files and Windows CI. An added `Suggests` line is low risk. A new exported function needs tests, documentation and a NEWS entry.

## Evidence

The reach.uq test `test-segmented-rating.R` uses a closure in place of reach.rate. The reach.rate-present test was skipped.

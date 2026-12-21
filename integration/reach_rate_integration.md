# reach.rate integration

**Status: specification only. Nothing in reach.rate was changed.**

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

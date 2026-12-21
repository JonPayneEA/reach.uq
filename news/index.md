# Changelog

## reach.uq 0.0.0.9000

First development version.

- Core classes: `uq_quantity`, `uq_component`, `uq_budget`,
  `uq_interval`, `uq_result`.
- Source-tracked uncertainty: shared sources keep their identity through
  arithmetic, propagation, subsetting and sampling.
- Covariance validation, `D R D` construction, low-rank kernel
  dependence with a recorded truncation.
- Weighted sums, integration, arithmetic, water balance, first-order and
  Monte Carlo propagation, bootstrap, convergence diagnostics.
- Stage, rainfall and undercatch measurement models, instrument profiles
  with no default values.
- Log-residual rating statistics from the JCGM equations. Not a
  reproduction of UKCEH code.

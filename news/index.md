# Changelog

## reach.uq 0.0.0.9000

### Changes

- A component and a budget print what they hold, not their raw
  structure. A source not yet assessed says so.
- The seeded random streams come from
  [`reach.utils::with_seed()`](https://rdrr.io/pkg/reach.utils/man/with_seed.html),
  which began as this package’s own helper. Results are unchanged.
  reach.utils is now an `Imports` dependency.

### Corrections, 29 December 2026

Results that used these need recomputing.

- **A simulated rain total from
  [`uq_rainfall()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall.md)
  with a `resolution` came out far too high.** Every dry step carried
  the resolution term, and the bound at zero turned that error into
  rain: 5 mm in 100 steps came out as 9.4 mm. The term is now on the
  steps with rain alone, and the limitations say that rain too light to
  register is not assessed. First-order uncertainties of totals fall
  too: the month at Paulton goes from 5.8 to 5.0 mm.
- [`uq_weighted_sum()`](https://jonpayneea.github.io/reach.uq/reference/uq_weighted_sum.md)
  with `na.rm` and `require_unit_sum` scales the weights of the gauges
  present up to one. With one of two gauges missing it halved the
  catchment’s rain. Without `require_unit_sum` it is still a plain sum.
- [`uq_integrate()`](https://jonpayneea.github.io/reach.uq/reference/uq_integrate.md)
  counted a gap in its `window` as if it held data. The last element of
  a window now lasts until the next reading in the series, not for as
  long as the interval before it.

### Corrections, December 2026

These gave wrong uncertainties without a warning. Results that used them
need recomputing.

- A `covariance` or `correlation` with small variances (standard
  uncertainties of about 1e-4 or less, in the units used) lost some or
  all of its uncertainty. Validation also passed invalid matrices with
  small entries. Neither depends on units now.
- `x - x[i]`, and any ratio of a series to one of its own elements,
  counted the shared element twice as independent. It now cancels.
- [`uq_combine()`](https://jonpayneea.github.io/reach.uq/reference/uq_combine.md)
  renumbered elements, so a joined series did not cancel against the
  original.
- Some pairs of source names, such as `Aa` and `BB`, shared random draws
  in Monte Carlo. **Draws for a given seed have changed.** A chance
  collision is now an error (`uq_error_stream`).
- [`uq_rainfall()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall.md)
  with nothing assessed reported zero uncertainty. It is now refused.

Also corrected:

- One missing element no longer voids a Monte Carlo run: that element
  stays `NA`.
- [`uq_integrate()`](https://jonpayneea.github.io/reach.uq/reference/uq_integrate.md)
  converts `Date` and `difftime` to seconds.
- Tables carry limitations and empirical draws.
- A source named like its quantity is a separate variable in sampling.
- `bounds` apply to uniform, triangular and lognormal quantities as well
  as normal ones.
- `uq_refit_bands(seed = )` leaves the caller’s random state alone.

### First version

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

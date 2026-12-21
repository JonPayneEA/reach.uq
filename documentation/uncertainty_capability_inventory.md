# Uncertainty capability inventory

For each uncertainty capability: where it already lives, and whether reach.uq reuses it, supplies a different layer, or leaves it alone. The rule is not to duplicate.

| Capability | Existing location | Evidence | reach.uq action |
|---|---|---|---|
| Rating-curve sampling, gauging and structure bands | reach.rate `rating_uncertainty()`, `FlodeUncertainty` | R source read | **Reuse.** reach.uq does not refit ratings. It consumes the draws or parameter covariance reach.rate supplies. |
| Rating bootstrap | reach.rate `rating_bootstrap()`, `bootstrap_to_table()` | Export list | **Reuse.** Not inspected in detail. |
| Weir and flume discharge with GUM propagation | reach.rate `weir_equations.R` | R source read | **Leave.** Its quadrature combination assumes independence of coefficient and head error. reach.uq can wrap the closures if shared head error matters. |
| Rating sensitivity | reach.rate `rating_sensitivity()`, `FlodeSensitivity` | Export list | **Leave.** |
| Rating support and extrapolation flags | reach.rate `rating_support()`, `flag_extrapolated_limbs()` | Export list | **Leave.** Specification section 18 gives ownership to reach.rate. |
| Rainfall and PE input perturbation | reach.hydro `input_uncertainty()` | Header read | **Leave.** It applies factors to a model run. reach.uq supplies a source-tracked rainfall error model it could call. |
| Bayesian parameter bands | reach.hydro `calibrate_bayes()`, `posterior_band()` | Export list | **Leave.** Predictive and parameter uncertainty are out of scope for the initial release. |
| Morris and Sobol screening | reach.hydro `pdm_sensitivity()` | Source read | **Leave.** Do not reimplement. Specification section 29 forbids it where libraries exist. |
| Water balance and double mass | reach.hydro `water_balance()`, `double_mass_plot()` (reach.io) | Export list | **Supply.** `uq_water_balance()` and `uq_integrate()` give the uncertainty of the same quantities. |
| QMED, pooling, growth curves | reach.hydro `qmed_*`, `pooling_*`, `pooled_growth_curve` | Export list | **Leave.** reach.uq supplies `uq_sample()` and `uq_bootstrap()` for the resampling loop. reach.hydro runs the fit. |
| Ensemble scoring | reach.hydro `crps_ensemble()`, `brier_score()` | Export list | **Leave.** |
| Generic statistics (sd, quantile, bootstrap) | base R `stats` | | **Reuse.** reach.uq calls base R. No reimplementation of distributions. |
| Datetime, config, logging, assertions | reach.utils | Export list | **Not yet reused.** See gap G-04. |

## Capability no existing package has

| Capability | reach.uq |
|---|---|
| A quantity that remembers which sources its uncertainty came from | `uq_quantity` with named sources |
| Cancellation of a shared source in a difference | exact, by name |
| Shared rating parameters across separate flood events | by source identity |
| Matrix-free covariance for 350,000 steps | loadings plus diagonal |
| Coherent realisations with the same draws for the same source in separate calls | per-source seeded streams |
| Interval objects that carry their interpretation | `uq_interval` |
| Covariance validation that refuses repair | `uq_cov_validate()` |

## Not checked

reach.rate `rating_bootstrap()`, `rating_support()` and `FlodeRating` were not read beyond their headers and export entries. Whether `FlodeRating` exposes a parameter covariance matrix is unknown.

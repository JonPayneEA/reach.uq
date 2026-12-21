# Mathematical specification

This document states what reach.uq computes. Each section names the function that implements it and the test that checks it. Equations come from the supplied specification and from standard uncertainty practice. No equation comes from UKCEH code, which was not available.

## 1. Representation

A quantity of length n is

    x_i = est_i + sum_k L[i,k] z_k + a_i e_(g,i)

- `est` is the best estimate.
- `z_k` are independent standard normal sources, each with a name. The same name always means the same random variable.
- `L` holds the loadings on named sources.
- `a_i e_(g,i)` is an independent part for element i, owned by an id `g`. The `e` are independent standard normal.

Covariance is `L L' + diag(a^2)`. It is never stored as an n by n matrix. Marginal variance is `sum_k L[i,k]^2 + a_i^2`.

Consequences:

1. Two quantities that carry the same source name are correlated, and the correlation survives every later operation.
2. A length-1 quantity has no independent part. Its uncertainty becomes a loadings column named by its id.
3. A missing estimate gives a missing variance. It is never read as zero.
4. A source id ending in `::<digits>` is reserved for element-level expansion.

Implemented in `R/classes_quantity.R`. Tested in `test-sources.R`.

## 2. Linear maps

For a matrix W (m by n), `y = W x` has

    est_y = W est
    L_y   = W L
    independent part expanded into columns <id>::<i>, then mapped by W

`uq_weighted_sum`, `uq_sum`, `uq_difference`, `uq_integrate` and `uq_subset` are linear maps. A difference of two quantities that share a source cancels that source exactly.

Reference case: x1 = 10 with u = 3, x2 = 20 with u = 4, independent. Sum has u = 5. With a shared source of correlation +1, the difference has u = 1. With correlation -1, the sum has u = 1. (Spec cases A, B, C, D.)

## 3. Products and ratios

First-order propagation about the estimate:

    Var(a b)  ~ b^2 Var(a) + a^2 Var(b) + 2 a b Cov(a, b)
    Var(a/b)  ~ (1/b)^2 Var(a) + (a/b^2)^2 Var(b) - 2 a/b^3 Cov(a, b)

`uq_ratio` warns with class `uq_warning_denominator` when the denominator lies within `denominator_k` standard uncertainties of zero, because the linearisation is then unsafe. An exactly zero denominator is an error. Tested in `test-propagation.R`.

## 4. Non-linear propagation

For `y = f(x)` with Jacobian J at the estimate:

    est_y = f(est)
    L_y   = J L
    independent part: J scales the element-level amplitudes

`uq_propagate` supports elementwise and general modes. The Jacobian is analytical, supplied, or numerical. Numerical schemes are central, forward or backward. The step is relative to the estimate with an absolute floor. At a stated physical bound the step is one-sided. If halving the step changes the derivative by more than the tolerance, `uq_warning_convergence` is raised. A non-finite value raises `uq_warning_invalid_evaluation` and gives `NA`. The result is Gaussian-linearised. It is not a distribution.

Reference case E: f(x) = x^2 at x = 2 with u = 0.1 gives u = 0.4, by analytical and numerical Jacobian. Tested in `test-reference-cases.R` and `test-propagation.R`.

## 5. Integration over time

For rate series q (units per second) and an interval dt_j, the rectangular rule is `V = sum_j q_j dt_j`. The trapezoid rule uses `(q_j + q_{j+1}) dt_j / 2`. Both are linear maps, so shared sources add coherently: a fully shared relative error of 5 per cent in q gives a 5 per cent error in V, with no averaging out. An independent error averages as the square root of the count. `uq_integrate` accepts a window and a time vector, and handles 350,000 steps in 2.5 s. See `validation/benchmark_results.md`.

Not implemented: events defined by thresholds on the same series (peak timing, event boundaries). Their uncertainty is non-linear. Use `uq_monte_carlo`.

## 6. Correlated errors

`uq_correlated` takes a kernel (exponential or Gaussian), a length scale and positions, and builds

    Sigma = u^2 R,   R_ij = exp(-d_ij / ell)   or   exp(-d_ij^2 / (2 ell^2))

Eigen-decompose R. Keep the leading components up to a stated retained variance fraction. Add the discarded variance on the diagonal as an independent part so that marginal variances remain exact. The truncation is recorded on the object. Dense eigendecomposition limits n to `max_n` (default 5000). Beyond that the function refuses. Tested in `test-covariance.R`.

`uq_cov_validate` checks symmetry, finite entries, non-negative diagonal and positive semi-definiteness, and reports failures. The tests run on the matrix scaled to a unit diagonal, so they do not depend on units. It never repairs a matrix.

## 7. Monte Carlo

Each source draws from its own stream, keyed by `hash(seed, source name, batch)`. Consequences:

- The same source gives the same draws in separate calls with the same seed.
- Adding an unrelated source does not change existing sources' draws.
- A vector draw and a subset draw agree for the same elements.
- The caller's RNG state is restored on exit.
- Two different names that hash to one stream are refused (`uq_error_stream`).

Marginals use a Gaussian copula. A score z maps through `Phi(z)` to a uniform and then through the inverse CDF of the stated marginal: normal, lognormal, uniform, triangular or empirical. Physical bounds truncate the parametric marginals by inverse CDF. They are never clipped. The copula fixes the rank structure, not the Pearson correlation of the transformed variables. That distinction is a limit. See `scientific_limitations.md`.

Moments are accumulated in batches with Welford and Chan updates. A realisation with a non-finite output is counted and excluded. The number excluded is reported. `uq_convergence` reports the Monte Carlo standard error of the mean and of the standard deviation.

## 8. Type A and Type B evaluation

Type A: `u = s / sqrt(n)` for the mean of n readings, with `s` the sample standard deviation (divisor n - 1). If the readings are autocorrelated, `uq_type_a` warns, because n overstates the information.

Type B, from a stated distribution and half-width a:

| Distribution | Standard uncertainty |
|---|---|
| Rectangular | a / sqrt(3) |
| Triangular | a / sqrt(6) |
| Normal, stated coverage factor k | a / k |

The distribution must be stated. There is no default. `uq_resolution` treats a reading resolution `d` as rectangular with half-width `d/2`.

## 9. Log residual statistics

For paired observed and fitted values, discard pairs with a missing or non-positive member, then count n. Residuals `r_i = ln(obs_i) - ln(fit_i)`.

    s_e = sqrt( sum (r_i - r_bar)^2 / (n - 1) )        when n_params = 0
    s_e = sqrt( sum r_i^2 / (n - p) )                   when n_params = p > 0

    F  = exp(s_e)                 multiplicative factor
    CV = sqrt( exp(s_e^2) - 1 )   coefficient of variation of a lognormal

F and CV are different quantities and are never interchanged. `uq_see`, `uq_fse` and `uq_smr` are named accessors over the same statistics. `uq_log_interval` requires the caller to state whether the interval is for the mean response or a new observation. Tested in `test-statistics.R`.

## 10. Rainfall and stage

`uq_stage` builds a stage uncertainty from named components (instrument, datum, resolution and others), with element-level independent noise tied to a `gauge_id` so that two gauges never share noise by accident. `uq_rainfall_undercatch` applies a stated multiplicative factor with its own uncertainty. Neither function supplies values. Every component's magnitude comes from the caller or from a profile the caller reads. The profile shipped in `inst/measurement_profiles/` is illustrative and contains no invented values.

## 11. Intervals

`uq_interval` carries a type and a nominal coverage. Types: expanded_uncertainty, confidence, prediction, credible, tolerance, quantile, scenario_range, physical_bounds. Coverage is `NA` unless the caller claims it. A Gaussian expanded interval is `est +/- k u`, and k is a stated input.

## 12. Not specified here

Anything that needs UKCEH equations. See `ukceh_method_inventory.md`.

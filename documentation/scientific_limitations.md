# Scientific limitations

State these before anyone relies on a reach.uq number.

## Of the method

1. **Linearisation.** `uq_propagate` and the arithmetic functions are first order about the estimate. They are poor near zero denominators, near kinks, and for large relative uncertainty. Use `uq_monte_carlo` there. The package warns for denominators and non-convergent derivatives. It cannot warn for every case.
2. **Gaussian assumption.** Sources are standard normal. A Type B rectangular source enters as its standard deviation only. Tails of the true distribution are not represented in first-order results.
3. **Copula.** Monte Carlo marginals use a Gaussian copula. The correlation between transformed variables differs from the correlation between scores. For strongly skewed marginals the difference matters.
4. **Truncation.** `uq_correlated` keeps leading eigencomponents and puts the rest on the diagonal. Marginal variances are exact. Long-range covariance in the discarded part is lost. The truncation is recorded on the object.
5. **Dense limit.** Correlated fields above 5000 elements are refused.
6. **Residual statistics.** `uq_see`, `uq_fse` and `uq_smr` assume log residuals are homoscedastic and roughly normal. Heteroscedasticity across the rating range is not tested.
7. **Autocorrelation.** Type A uncertainty assumes independent readings. The package warns on detected autocorrelation. It does not correct for it.
8. **Event metrics.** Peak timing, event boundaries and thresholds are non-linear and not covered by first-order tools.

## Of what was verified

9. **Analytical cases only.** The tests check reference cases A to H and closed forms. They do not check agreement with measured data or with UKCEH tools. The resampling moved from reach.rate gives identical seeded output there.
10. **No integration with reach.rate or reach.hydro.** The tests in this package use closures. reach.rate calls `uq_refit_bands()`, and reach.hydro holds one unconnected prototype. The reach.rate integration test is skipped because the package is not installed here.
11. **Locale.** `R CMD check` ran in a container without an `en_US.UTF-8` locale. See `validation/mathematical_test_results.md`.
12. **No Windows run.** Not tested.

## Of the inputs

13. **No magnitudes supplied.** The package ships no instrument, datum, resolution or undercatch values. The example profile is illustrative. Every magnitude is the user's responsibility.
14. **No standards compliance.** No claim is made against ISO 748, ISO 4373, ISO 1438 or the GUM. The equations are standard in form. The standards texts were not available to check.
15. **Rainfall resolution is independent from step to step.** `uq_rainfall()` puts the resolution term on every step with rain, as independent noise. For a tipping bucket the quantisation error of an accumulation is bounded by about one tip, so the package overstates the resolution part of a long total (0.83 mm against 0.058 mm for a month at one gauge). Dry steps carry no resolution term: rain too light to register is recorded as not assessed. See `validation/rain_gauge_example.md`. A cumulative-bound model is not implemented.

## Not implemented

Parametric bootstrap, Morris and Sobol sensitivity, radar rainfall and PE uncertainty, discrete and truncated empirical distributions beyond partial support, UKCEH methods, flode integration, and any adapter into reach.rate, reach.io or reach.hydro.

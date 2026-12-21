# Package index

## Quantities, components and intervals

- [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  : Construct an uncertain quantity
- [`uq_shared_source()`](https://jonpayneea.github.io/reach.uq/reference/uq_shared_source.md)
  : Add a shared uncertainty source to a quantity
- [`uq_subset()`](https://jonpayneea.github.io/reach.uq/reference/uq_subset.md)
  : Select elements of an uncertain series
- [`uq_combine()`](https://jonpayneea.github.io/reach.uq/reference/uq_combine.md)
  : Join quantities into one joint vector
- [`uq_convert()`](https://jonpayneea.github.io/reach.uq/reference/uq_convert.md)
  : Convert units or shift a quantity by constants
- [`uq_component()`](https://jonpayneea.github.io/reach.uq/reference/uq_component.md)
  : An individual uncertainty component
- [`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md)
  : A collection of uncertainty components
- [`uq_from_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_from_budget.md)
  : Turn an uncertainty budget into a quantity
- [`uq_interval()`](https://jonpayneea.github.io/reach.uq/reference/uq_interval.md)
  : An interval that keeps its meaning
- [`uq_empirical()`](https://jonpayneea.github.io/reach.uq/reference/uq_empirical.md)
  : A scalar quantity from a set of draws

## Evaluation of standard uncertainty

- [`uq_type_a()`](https://jonpayneea.github.io/reach.uq/reference/uq_type_a.md)
  : Type A evaluation from repeated observations
- [`uq_type_b()`](https://jonpayneea.github.io/reach.uq/reference/uq_type_b.md)
  : Type B standard uncertainty from an interval half-width
- [`uq_resolution()`](https://jonpayneea.github.io/reach.uq/reference/uq_resolution.md)
  : Standard uncertainty from instrument resolution
- [`uq_lognormal_params()`](https://jonpayneea.github.io/reach.uq/reference/uq_lognormal_params.md)
  : Lognormal parameters, with the central tendency stated

## Covariance and dependence

- [`uq_cov_validate()`](https://jonpayneea.github.io/reach.uq/reference/uq_cov_validate.md)
  : Validate a covariance or correlation matrix
- [`uq_cov_from_cor()`](https://jonpayneea.github.io/reach.uq/reference/uq_cov_from_cor.md)
  : Build a covariance matrix from standard uncertainties and
  correlation
- [`uq_covariance()`](https://jonpayneea.github.io/reach.uq/reference/uq_covariance.md)
  : Dense covariance between uncertain quantities
- [`uq_correlated()`](https://jonpayneea.github.io/reach.uq/reference/uq_correlated.md)
  : Temporal or spatial dependence in low-rank form
- [`uq_correlate()`](https://jonpayneea.github.io/reach.uq/reference/uq_correlate.md)
  : Impose a correlation between two quantities

## Results

- [`uq_result`](https://jonpayneea.github.io/reach.uq/reference/uq_result.md)
  [`uq_result-class`](https://jonpayneea.github.io/reach.uq/reference/uq_result.md)
  : The result of a stochastic propagation

## Propagation

- [`uq_propagate()`](https://jonpayneea.github.io/reach.uq/reference/uq_propagate.md)
  : Propagate uncertainty through a function
- [`uq_sum()`](https://jonpayneea.github.io/reach.uq/reference/uq_arithmetic.md)
  [`uq_difference()`](https://jonpayneea.github.io/reach.uq/reference/uq_arithmetic.md)
  [`uq_product()`](https://jonpayneea.github.io/reach.uq/reference/uq_arithmetic.md)
  [`uq_ratio()`](https://jonpayneea.github.io/reach.uq/reference/uq_arithmetic.md)
  : Sum, difference, product and ratio of uncertain quantities
- [`uq_weighted_sum()`](https://jonpayneea.github.io/reach.uq/reference/uq_weighted_sum.md)
  : Weighted sum of uncertain elements
- [`uq_integrate()`](https://jonpayneea.github.io/reach.uq/reference/uq_integrate.md)
  : Integrate an uncertain series over time
- [`uq_water_balance()`](https://jonpayneea.github.io/reach.uq/reference/uq_water_balance.md)
  [`uq_standardised()`](https://jonpayneea.github.io/reach.uq/reference/uq_water_balance.md)
  : Water-balance residual and its standardised diagnostic

## Stochastic methods

- [`uq_sample()`](https://jonpayneea.github.io/reach.uq/reference/uq_sample.md)
  : Draw coherent realisations of uncertain quantities
- [`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md)
  : Monte Carlo propagation of uncertainty
- [`uq_convergence()`](https://jonpayneea.github.io/reach.uq/reference/uq_convergence.md)
  : Monte Carlo sampling error
- [`uq_bootstrap()`](https://jonpayneea.github.io/reach.uq/reference/uq_bootstrap.md)
  : Bootstrap uncertainty of a statistic
- [`uq_refit_bands()`](https://jonpayneea.github.io/reach.uq/reference/uq_refit_bands.md)
  : Bands for a refitted curve, by resampling and shared error
- [`uq_range_variants()`](https://jonpayneea.github.io/reach.uq/reference/uq_range_variants.md)
  : The range of a set of alternative curves

## Measurement models

- [`uq_stage()`](https://jonpayneea.github.io/reach.uq/reference/uq_stage.md)
  : Stage measurement uncertainty
- [`uq_rainfall()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall.md)
  : Rainfall measurement uncertainty
- [`uq_rainfall_undercatch()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall_undercatch.md)
  : Undercatch correction with uncertainty
- [`uq_instrument_profile()`](https://jonpayneea.github.io/reach.uq/reference/uq_instrument_profile.md)
  : Instrument uncertainty profile
- [`uq_read_profile()`](https://jonpayneea.github.io/reach.uq/reference/uq_read_profile.md)
  : Read an instrument profile from YAML

## Rating residual statistics

- [`uq_log_residual_statistics()`](https://jonpayneea.github.io/reach.uq/reference/uq_log_residual_statistics.md)
  : Logarithmic residual statistics for a rating
- [`uq_see()`](https://jonpayneea.github.io/reach.uq/reference/uq_see.md)
  [`uq_fse()`](https://jonpayneea.github.io/reach.uq/reference/uq_see.md)
  [`uq_smr()`](https://jonpayneea.github.io/reach.uq/reference/uq_see.md)
  : Standard error of the log residuals, factor and mean-relationship
  error
- [`uq_log_interval()`](https://jonpayneea.github.io/reach.uq/reference/uq_log_interval.md)
  : Multiplicative interval from a log-scale uncertainty

## Summaries, provenance and validation

- [`uq_standard()`](https://jonpayneea.github.io/reach.uq/reference/uq_standard.md)
  : Standard uncertainty
- [`uq_expanded()`](https://jonpayneea.github.io/reach.uq/reference/uq_expanded.md)
  : Expanded uncertainty interval
- [`uq_bounds()`](https://jonpayneea.github.io/reach.uq/reference/uq_bounds.md)
  : Interval from a propagation result or quantity
- [`uq_components()`](https://jonpayneea.github.io/reach.uq/reference/uq_components.md)
  : Uncertainty contributions by source
- [`uq_summary()`](https://jonpayneea.github.io/reach.uq/reference/uq_summary.md)
  : Summarise a quantity or result
- [`uq_provenance()`](https://jonpayneea.github.io/reach.uq/reference/uq_provenance.md)
  : Provenance of a quantity or result
- [`uq_to_tables()`](https://jonpayneea.github.io/reach.uq/reference/uq_to_tables.md)
  [`uq_from_tables()`](https://jonpayneea.github.io/reach.uq/reference/uq_to_tables.md)
  : Normalised persistence representation
- [`uq_validate()`](https://jonpayneea.github.io/reach.uq/reference/uq_validate.md)
  : Validate an uncertain quantity

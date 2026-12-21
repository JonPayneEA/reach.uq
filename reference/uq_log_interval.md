# Multiplicative interval from a log-scale uncertainty

\$\$Q_L = \hat{Q}\exp(-k s), \qquad Q_U = \hat{Q}\exp(k s)\$\$ The
interval is symmetric on the log scale and asymmetric in discharge. What
it means depends on what \\s\\ is and how the central estimate was
defined, so `kind` is required and recorded in the interval's basis. An
interval for scatter about a rating is not an interval for the rating
itself.

## Usage

``` r
uq_log_interval(
  estimate,
  s,
  k = 2,
  coverage = NULL,
  kind = c("residual_variability", "mean_relationship")
)
```

## Arguments

- estimate:

  Central discharge.

- s:

  Log-scale standard deviation.

- k:

  Coverage factor. Ignored when `coverage` is given.

- coverage:

  Optional coverage probability.

- kind:

  `"residual_variability"` or `"mean_relationship"`.

## Value

A `uq_interval` of type `"expanded_uncertainty"`.

## Details

No coverage probability is asserted unless `coverage` is given. Then \\k
= \Phi^{-1}((1+p)/2)\\ under a normal model for the log residuals.

## Examples

``` r
uq_log_interval(100, 0.1, k = 2, kind = "residual_variability")
#> <uq_interval> expanded_uncertainty  n = 1  [units not set]
#>   lower: 81.873
#>   upper: 122.14
#>   level: not asserted   k: 2
#>   basis: Q * exp(+/- k s), k = 2; log-scale residual_variability; coverage not asserted
```

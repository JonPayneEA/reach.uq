# Logarithmic residual statistics for a rating

For positive gauged and rated discharges \$\$e_i = \log Q\_{gauged,i} -
\log Q\_{rated,i}, \qquad \bar{e} = \frac{1}{n}\sum_i e_i\$\$ With no
fitted parameters (`n_params = 0`) the residual standard deviation is
centred on the sample mean and divided by \\n - 1\\: \$\$s_e =
\sqrt{\sum_i (e_i - \bar{e})^2 / (n-1)}\$\$ When the rating was fitted
to these gaugings (`n_params = p > 0`), the residuals are taken about
the fitted relationship and the divisor is the residual degrees of
freedom: \$\$s_e = \sqrt{\sum_i e_i^2 / (n - p)}\$\$ These are not
interchangeable. The divisor used is returned.

## Usage

``` r
uq_log_residual_statistics(gauged, rated, n_params = 0L)
```

## Arguments

- gauged, rated:

  Paired discharges, same length.

- n_params:

  Number of parameters fitted to these gaugings, `0` if none.

## Value

A list of class `uq_log_residuals`: `n`, `n_missing`, `n_nonpositive`,
`mean_log_bias`, `sd_log` (\\s_e\\), `df`, `divisor`, `centre` (`"mean"`
or `"fitted"`), `factor` (\\F\\), `cv`, `residuals`, `method_id`.

## Details

Pairs with a missing or non-positive discharge cannot enter a logarithm
and are removed **before** counting, so \\n\\ is the number of pairs
actually used. The counts removed are returned.

For a multiplicative lognormal error model, two different quantities are
derived and must not be confused: \$\$F = \exp(s_e)\\
\text{(multiplicative factor)}, \qquad CV = \sqrt{\exp(s_e^2) - 1}\$\$

## See also

[`uq_see()`](https://jonpayneea.github.io/reach.uq/reference/uq_see.md),
[`uq_fse()`](https://jonpayneea.github.io/reach.uq/reference/uq_see.md),
[`uq_log_interval()`](https://jonpayneea.github.io/reach.uq/reference/uq_log_interval.md)

## Examples

``` r
set.seed(1)
rated <- c(2, 5, 10, 20, 40)
gauged <- rated * exp(rnorm(5, sd = 0.05))
uq_log_residual_statistics(gauged, rated)$sd_log
#> [1] 0.04805197
```

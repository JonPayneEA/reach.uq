# Standard error of the log residuals, factor and mean-relationship error

Thin accessors over
[`uq_log_residual_statistics()`](https://jonpayneea.github.io/reach.uq/reference/uq_log_residual_statistics.md)
with the vocabulary of the rating-assessment literature. Their method
identifiers state that they are independent formulations from the JCGM
equations. Equivalence with any particular UKCEH or Environment Agency
implementation has **not** been verified.

## Usage

``` r
uq_see(gauged, rated, n_params = 0L)

uq_fse(gauged, rated, n_params = 0L)

uq_smr(gradient, covariance)
```

## Arguments

- gauged, rated, n_params:

  As
  [`uq_log_residual_statistics()`](https://jonpayneea.github.io/reach.uq/reference/uq_log_residual_statistics.md).

- gradient:

  Matrix of \\\partial \log Q/\partial \theta\\, one row per stage.

- covariance:

  Parameter covariance matrix (validated).

## Value

Numeric. `uq_smr()` returns one value per row of `gradient`.

## Details

- `uq_see()`: \\s_e\\, the standard deviation of the log residuals.

- `uq_fse()`: \\F = \exp(s_e)\\, a multiplicative factor on discharge.

- `uq_smr()`: the standard error of the *mean* log relationship at each
  stage, \$\$SE\_{\log \hat{Q}} = \sqrt{\mathrm{diag}(G\\
  \Sigma\_\theta\\ G^T)}\$\$ where \\G\_{ij} = \partial \log
  Q_i/\partial \theta_j\\ and \\\Sigma\_\theta\\ is the parameter
  covariance. It describes uncertainty in the fitted curve, not scatter
  of gaugings about it. Do not add it to \\s_e\\ without deciding which
  quantity the interval is for.

## Examples

``` r
G <- cbind(c(1, 1), c(0.5, 1.2))
uq_smr(G, diag(c(0.01, 0.0004)))
#> [1] 0.1004988 0.1028397
```

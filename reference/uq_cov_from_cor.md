# Build a covariance matrix from standard uncertainties and correlation

\$\$\Sigma = D R D\$\$ with \\D\\ the diagonal matrix of standard
uncertainties and \\R\\ a correlation matrix. The result is validated
with
[`uq_cov_validate()`](https://jonpayneea.github.io/reach.uq/reference/uq_cov_validate.md).

## Usage

``` r
uq_cov_from_cor(sd, cor, tol = 1e-08)
```

## Arguments

- sd:

  Standard uncertainties.

- cor:

  Correlation matrix, or one number for equicorrelation.

- tol:

  Validation tolerance.

## Value

A covariance matrix in squared units of `sd`.

## Examples

``` r
uq_cov_from_cor(c(2, 3), 0.5)
#>      [,1] [,2]
#> [1,]    4    3
#> [2,]    3    9
```

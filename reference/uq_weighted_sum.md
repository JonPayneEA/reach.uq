# Weighted sum of uncertain elements

For fixed weights \\w\\: \$\$Z = \sum_i w_i X_i, \qquad u_Z^2 = w^T
\Sigma\\ w\$\$ The quadratic form is evaluated from the loadings,
\\w^T\Sigma w = \\L^T w\\^2 + \sum_i w_i^2 d_i\\, without forming
\\\Sigma\\. A shared systematic error does not average out (\\N^2
u\_\delta^2\\ for \\N\\ equal weights of one) and independent errors do
(\\N u^2\\).

## Usage

``` r
uq_weighted_sum(
  x,
  w,
  id = NULL,
  units = NULL,
  na.rm = FALSE,
  require_unit_sum = FALSE,
  tol = 1e-08
)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  of length `n`.

- w:

  Weights: a vector of length `n` (one output) or an `m x n` matrix.

- id:

  Identifier of the result.

- units:

  Units of the result. Defaults to the units of `x`.

- na.rm:

  Drop missing elements from the sum. The number dropped is recorded in
  the result's limitations. The default, `FALSE`, returns `NA`. With
  `require_unit_sum` the remaining weights are scaled up to sum to one,
  so an areal average stays an average; without it the missing elements
  add nothing to the sum, as if they were zero.

- require_unit_sum:

  Require the weights of each output to sum to one (for an areal
  average).

- tol:

  Tolerance for the unit-sum check.

## Value

A `uq_quantity` of length one or `m`.

## Details

A matrix `w` (one row per output) returns several outputs at once with
their joint covariance intact, for example a peak and a baseline taken
from one series. Weights are fixed. If weights are uncertain, treat them
as extra uncertain inputs and use
[`uq_propagate()`](https://jonpayneea.github.io/reach.uq/reference/uq_propagate.md).

## Examples

``` r
# Catchment rainfall from two gauges with independent errors: u = sqrt(2).
g <- uq_combine(uq_quantity(10, u = 2, id = "g1"), uq_quantity(12, u = 2, id = "g2"))
uq_standard(uq_weighted_sum(g, c(0.5, 0.5), require_unit_sum = TRUE))
#> [1] 1.414214
```

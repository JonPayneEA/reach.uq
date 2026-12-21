# Uncertainty contributions by source

Splits the variance of each element among the named sources. Sources are
independent standard-normal variables by construction, so contributions
add exactly with no cross terms: \\\mathrm{Var}(x_i) = \sum_k
L\_{ik}^2 + \sum a_i^2\\. (Where the inputs were defined with a
covariance matrix, that matrix is factorised into sources
`"<id>:corr<k>"` and the cross terms are inside those factors.) For
[`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md)
objects, returns the component table.

## Usage

``` r
uq_components(x, element = NULL)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  or
  [`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md).

- element:

  Element to report, or `NULL` for the mean variance across elements.

## Value

A data frame with `source`, `variance`, `standard`, `share`.

## Details

A source identifier is the key to attribution after propagation: an
output of
[`uq_propagate()`](https://jonpayneea.github.io/reach.uq/reference/uq_propagate.md)
still names the stage, rating and datum sources that produced it.

## Examples

``` r
h <- uq_shared_source(uq_quantity(c(1, 2), u = 0.01, id = "h"), "zero", 0.02)
uq_components(h)
#>              source variance standard share
#> 1              zero    4e-04     0.02   0.8
#> 2 h (element-level)    1e-04     0.01   0.2
```

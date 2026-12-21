# Standard uncertainty

\$\$u(X) = \sqrt{\mathrm{Var}(X)}\$\$ in the units of the quantity.
Missing estimates give `NA`. For a
[`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md)
of a scalar measurand, the combined standard uncertainty with coherent
addition inside dependence groups. Relative components need an
`estimate`.

## Usage

``` r
uq_standard(x, estimate = 1)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md),
  a `uq_result` (see
  [`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md))
  or a
  [`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md).

- estimate:

  For a budget, the estimate used to scale relative components.

## Value

Numeric.

## Examples

``` r
uq_standard(uq_quantity(c(10, 20), u = c(2, 3)))
#> [1] 2 3
```

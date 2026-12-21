# Water-balance residual and its standardised diagnostic

For equivalent catchment-depth quantities \$\$B = P - Q - ET - \Delta S,
\qquad u_B^2 = c^T \Sigma\\ c,\\ c = (1, -1, -1, -1)^T\$\$
`uq_water_balance()` forms \\B\\ with dependence between the terms
intact, for example shared rainfall error entering both \\P\\ and a
rainfall-derived \\ET\\. `uq_standardised()` returns \$\$z = B/u_B\$\$
as a descriptive diagnostic only. It is not normally distributed in
general and is not a formal test. Catchment exchanges, transfers and
unresolved storage change are not represented unless the caller includes
them as terms.

## Usage

``` r
uq_water_balance(P, Q, ET, dS, id = NULL)

uq_standardised(x)
```

## Arguments

- P, Q, ET, dS:

  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  terms in the same depth units.

- id:

  Identifier of the result.

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

## Value

`uq_water_balance()` returns a `uq_quantity`. `uq_standardised()`
returns a numeric vector, `NA` where the standard uncertainty is zero.

## Examples

``` r
P <- uq_quantity(900, u = 30, units = "mm", id = "P")
Q <- uq_quantity(500, u = 25, units = "mm", id = "Q")
ET <- uq_quantity(380, u = 40, units = "mm", id = "ET")
dS <- uq_quantity(0, u = 20, units = "mm", id = "dS")
B <- uq_water_balance(P, Q, ET, dS)
uq_standardised(B)
#> [1] 0.3368608
```

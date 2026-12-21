# Impose a correlation between two quantities

Returns a copy of `y` whose elementwise correlation with `x` is `rho`,
with the same estimate and the same standard uncertainty. The correlated
part of \\y\\ is the share \\\rho\\ u_y/u_x\\ of \\x\\'s sources, so the
dependence is carried by named sources and survives later arithmetic:
\$\$y' = \hat{y} + \rho \frac{u_y}{u_x}(x - \hat{x}) +
u_y\sqrt{1-\rho^2}\\e\$\$ `y`'s own uncertainty structure is replaced,
except for its standard uncertainty. Use this only when a correlation is
known from evidence. Do not assign arbitrary coefficients.

## Usage

``` r
uq_correlate(x, y, rho)
```

## Arguments

- x:

  The reference
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- y:

  The
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  to correlate with it. Same length as `x`.

- rho:

  Correlation in \\\[-1, 1\]\\: one number or one per element.

## Value

A `uq_quantity` with the identifier of `y` plus a `~` suffix.

## Examples

``` r
x <- uq_quantity(10, u = 2, id = "x")
y <- uq_correlate(x, uq_quantity(20, u = 3, id = "y"), rho = 1)
uq_standard(uq_sum(x, y))   # 5, perfectly correlated
#> [1] 5
```

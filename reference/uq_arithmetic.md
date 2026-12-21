# Sum, difference, product and ratio of uncertain quantities

Because quantities carry named sources, the covariance term is not an
extra argument. It is already present wherever the operands share a
source.

## Usage

``` r
uq_sum(..., id = NULL)

uq_difference(x, y, id = NULL)

uq_product(x, y, id = NULL)

uq_ratio(x, y, id = NULL, denominator_k = 3)
```

## Arguments

- ...:

  For `uq_sum()`, two or more
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  objects.

- id:

  Identifier of the result.

- x, y:

  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  operands.

- denominator_k:

  Warn when `abs(y) <= denominator_k * u(y)`.

## Value

A `uq_quantity`.

## Details

\$\$Z = X + Y:\\ u_Z^2 = u_X^2 + u_Y^2 + 2\\\mathrm{Cov}(X, Y)\$\$ \$\$Z
= X - Y:\\ u_Z^2 = u_X^2 + u_Y^2 - 2\\\mathrm{Cov}(X, Y)\$\$ \$\$Z =
XY:\\ u_Z^2 \approx Y^2 u_X^2 + X^2 u_Y^2 + 2XY\\\mathrm{Cov}(X, Y)\$\$
\$\$Z = X/Y:\\ u_Z^2 \approx \frac{u_X^2}{Y^2} + \frac{X^2 u_Y^2}{Y^4} -
\frac{2X}{Y^3}\mathrm{Cov}(X, Y)\$\$

Sum and difference are exact for the linear model. Product and ratio are
first-order approximations, poor when the relative uncertainty of an
operand is large. For the ratio, `uq_ratio()` warns when the denominator
lies within `denominator_k` standard uncertainties of zero, where the
first-order approximation fails and the ratio distribution has heavy
tails. Use Monte Carlo propagation
([`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md))
there.

Operands must have equal length, or one of them length one. Units must
agree for sum and difference. The units of a product or ratio are
composed from the operand units as text.

## Examples

``` r
x <- uq_quantity(10, u = 2, id = "x")
y <- uq_quantity(20, u = 3, id = "y")
uq_standard(uq_sum(x, y))        # sqrt(13)
#> [1] 3.605551
uq_standard(uq_difference(x, x)) # 0: the same source cancels
#> [1] 0
```

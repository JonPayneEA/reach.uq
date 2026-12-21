# Dense covariance between uncertain quantities

Builds the dense covariance (or correlation) matrix of `x`, or the
cross-covariance between `x` and `y`. Dense matrices do not scale: a
ten-year 15-minute record has about 350,000 timesteps and a dense double
covariance needs about 980 GB. This function refuses sizes above
`max_n`. For long series use
[`uq_weighted_sum()`](https://jonpayneea.github.io/reach.uq/reference/uq_weighted_sum.md),
[`uq_integrate()`](https://jonpayneea.github.io/reach.uq/reference/uq_integrate.md)
or
[`uq_propagate()`](https://jonpayneea.github.io/reach.uq/reference/uq_propagate.md),
which work from the loadings and never form the matrix.

## Usage

``` r
uq_covariance(
  x,
  y = NULL,
  scale = c("covariance", "correlation"),
  max_n = 5000L
)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- y:

  An optional second
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- scale:

  `"covariance"` or `"correlation"` (needs `y = NULL`).

- max_n:

  Largest `length(x) * length(y)` accepted, as a square size.

## Value

A matrix.

## Details

Covariance arises only through shared sources, which is why
cross-covariance between independent quantities is exactly zero and
between quantities built on one source is the product of their loadings.

## Examples

``` r
x <- uq_quantity(c(1, 2), u = c(1, 2), id = "x")
x <- uq_shared_source(x, "bias", 0.5)
uq_covariance(x)
#>      [,1] [,2]
#> [1,] 1.25 0.25
#> [2,] 0.25 4.25
uq_covariance(x, scale = "correlation")
#>           [,1]      [,2]
#> [1,] 1.0000000 0.1084652
#> [2,] 0.1084652 1.0000000
```

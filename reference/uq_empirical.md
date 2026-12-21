# A scalar quantity from a set of draws

Wraps an empirical sample as a scalar
[`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
with an empirical marginal: the estimate is the sample mean and the
standard uncertainty is the sample standard deviation. Sampling reads
the empirical quantile function (linear interpolation, type 7).

## Usage

``` r
uq_empirical(samples, id = NULL, units = NA_character_)
```

## Arguments

- samples:

  Numeric draws.

- id, units:

  As
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

## Value

A scalar `uq_quantity` with `distribution = "empirical"`.

## Examples

``` r
q <- uq_empirical(c(9.8, 10, 10.1, 10.4, 9.7, 10.2), id = "e")
uq_standard(q)
#> [1] 0.2581989
```

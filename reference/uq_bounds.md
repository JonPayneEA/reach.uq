# Interval from a propagation result or quantity

For a `uq_result` with kept samples, the central quantile interval
\\\[q\_{(1-p)/2},\\ q\_{(1+p)/2}\]\\ of the realisations, a `"quantile"`
interval. A conventional central 90% interval uses the 0.05 and 0.95
quantiles. It is not called a confidence interval: whether it is one
depends on what the sampling represents. For a `uq_quantity` this is
[`uq_expanded()`](https://jonpayneea.github.io/reach.uq/reference/uq_expanded.md)
with a coverage claim under a Gaussian model.

## Usage

``` r
uq_bounds(x, level = 0.9, type = "quantile")
```

## Arguments

- x:

  A `uq_result` (with samples) or a
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- level:

  Central probability.

- type:

  For a result, the label to give the interval. Defaults to
  `"quantile"`. Choose another only if its interpretation is justified.

## Value

A `uq_interval`.

## Examples

``` r
h <- uq_quantity(2, u = 0.01, id = "h")
r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 2000, seed = 1)
uq_bounds(r, level = 0.9)
#> <uq_interval> quantile  n = 1  [units not set]
#>   lower: 39.346
#>   upper: 40.662
#>   level: 0.9   k: -
#>   basis: central quantile interval of 2000 realisations (type 7 quantiles); interpretation not asserted beyond the sampling model
```

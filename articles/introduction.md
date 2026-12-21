# Introduction to reach.uq

## What this package does

The domain packages define physical and statistical relationships.
`reach.uq` represents uncertainty and propagates it through those
relationships. Application packages interpret the result.

The design rests on one idea. An uncertain quantity is a reference
estimate plus loadings on **named, independent sources**:

\\x_i = \hat{x}\_i + \sum_k L\_{ik} z_k + a_i e_i\\

Two quantities that use the same source name share the same random
variable. The covariance is \\LL^T + \mathrm{diag}(a^2)\\ and is never
stored densely.

## A quantity

`u` is required. Write `u = 0` to say a quantity is exact. Omitting it
is an error, because missing evidence is not zero uncertainty.

``` r

x <- uq_quantity(10, u = 2, id = "x")
y <- uq_quantity(20, u = 3, id = "y")
uq_standard(uq_sum(x, y))        # sqrt(13)
#> [1] 3.605551
```

## Shared sources keep their identity

Subtracting a quantity from itself gives exactly zero, because the same
source cancels. A distinct quantity with the same standard uncertainty
does not.

``` r

uq_standard(uq_difference(x, x))
#> [1] 0
uq_standard(uq_difference(x, uq_quantity(10, u = 2, id = "x_other")))
#> [1] 2.828427
```

A known correlation between two quantities is imposed explicitly.
Perfect positive correlation gives the textbook results.

``` r

y1 <- uq_correlate(x, y, rho = 1)
c(sum = uq_standard(uq_sum(x, y1)), difference = uq_standard(uq_difference(x, y1)))
#>        sum difference 
#>          5          1
```

## Persistent error against independent noise

One hundred independent measurements of standard uncertainty 1 sum to an
uncertainty of 10. One shared systematic error of 1 sums to 100. Both
are computed without an \\n \times n\\ matrix.

``` r

independent <- uq_quantity(rep(1, 100), u = 1, id = "noise")
systematic  <- uq_shared_source(uq_quantity(rep(1, 100), u = 0, id = "none"), "bias", u = 1)
c(independent = uq_standard(uq_weighted_sum(independent, rep(1, 100))),
  systematic  = uq_standard(uq_weighted_sum(systematic,  rep(1, 100))))
#> independent  systematic 
#>          10         100
```

## Intervals keep their meaning

An expanded uncertainty interval is labelled with its coverage factor.
No coverage probability is claimed unless you state one and its
assumption.

``` r

uq_expanded(uq_quantity(10, u = 0.5, id = "z"), k = 2)
#> <uq_interval> expanded_uncertainty  n = 1  [units not set]
#>   lower: 9
#>   upper: 11
#>   level: not asserted   k: 2
#>   basis: k * u with k = 2; coverage not asserted
```

## Monte Carlo

Monte Carlo propagation draws each source once from a stream keyed by
the source name, so a shared source gives the same draws in every call
that uses the same seed. The result records its seed, generator and
invalid-realisation count.

``` r

h <- uq_quantity(2, u = 0.01, id = "h")
r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 5000, seed = 42)
r
#> <uq_result> mc008  method: monte_carlo  outputs: 1
#>   realisations: 5000 requested, 5000 valid, 0 invalid
#>   mean: 39.996
#>   sd:   0.39648
#>   seed: 42  batch size: 1000  samples kept: yes
uq_bounds(r, level = 0.9)
#> <uq_interval> quantile  n = 1  [units not set]
#>   lower: 39.339
#>   upper: 40.652
#>   level: 0.9   k: -
#>   basis: central quantile interval of 5000 realisations (type 7 quantiles); interpretation not asserted beyond the sampling model
```

See
[`vignette("rating-uncertainty")`](https://jonpaynea.github.io/reach.uq/articles/rating-uncertainty.md)
for stage through a rating curve, and
[`vignette("flode-integration")`](https://jonpaynea.github.io/reach.uq/articles/flode-integration.md)
for how the domain packages should call this package.

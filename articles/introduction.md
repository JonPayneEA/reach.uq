# Introduction to reach.uq

> **In plain English.** `reach.uq` is a small toolkit for carrying doubt
> through calculations. Other packages decide what the physics is. This
> one says how uncertain the answer is. Start here for the idea, then
> follow the links to the guide and the worked examples.

The domain packages define physical and statistical relationships.
`reach.uq` represents uncertainty and propagates it through those
relationships. Application packages interpret the result.

An uncertain quantity is an estimate plus loadings on **named,
independent sources**. Two quantities that use the same source name
share a random variable, so dependence survives every later calculation.

``` r

x <- uq_quantity(10, u = 2, id = "x")
uq_standard(uq_difference(x, x))    # 0: the same source cancels
#> [1] 0
uq_standard(uq_sum(x, uq_quantity(20, u = 3, id = "y")))   # sqrt(13)
#> [1] 3.605551
```

`u` is required. Write `u = 0` for an exact quantity. Omitting it is an
error, because missing evidence is not zero uncertainty.

## Where to go next

- [`vignette("user-guide")`](https://jonpayneea.github.io/reach.uq/articles/user-guide.md)
  is the full guide: each function with its equation and code that runs
  when the guide is built.
- [`vignette("rating-uncertainty")`](https://jonpayneea.github.io/reach.uq/articles/rating-uncertainty.md)
  takes stage through a rating curve, supplied as a closure.
- [`vignette("flode-integration")`](https://jonpayneea.github.io/reach.uq/articles/flode-integration.md)
  is a design note on how the domain packages should call this package.
  The integration it describes is not yet verified.

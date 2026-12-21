# Draw coherent realisations of uncertain quantities

Draws \\M\\ joint realisations. Every source is drawn once, from a
random stream seeded by the base seed, the source identifier and the
batch number, so quantities that share a source receive the same draws.
Two calls with the same `seed` and the same source identifiers give the
same shared draws even when the quantities differ: that is how a
rating-parameter error stays common to every flood event and every
downstream model.

## Usage

``` r
uq_sample(x, n = 1000L, seed = NULL, batch = 1L, bias_correct = FALSE)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpaynea.github.io/reach.uq/reference/uq_quantity.md)
  or a list of them.

- n:

  Number of realisations.

- seed:

  Integer seed. If `NULL`, one is drawn and recorded in the attribute
  `"seed"`.

- batch:

  Batch number. Different batches give independent draws.

- bias_correct:

  Centre realisations on `estimate - bias` instead of `estimate`.

## Value

For one quantity, an `n` by `length(x)` matrix. For a list, a list of
such matrices. The attribute `"seed"` records the seed used.

## Details

A realisation is built on the Gaussian scale and mapped to each
quantity's marginal distribution by its quantile function (a Gaussian
copula): \$\$x = Q\big(\Phi(s)\big),\quad s = (g - \hat{x})/u\$\$ with
the stated mean and standard deviation. A normal quantity with finite
`bounds` is truncated by inverse-CDF transformation, not clipped.
Correlation between non-normal quantities is the Gaussian-scale
correlation and differs slightly from the correlation of the transformed
values.

Memory is `M * n` doubles per quantity. Use `batch` and
[`uq_monte_carlo()`](https://jonpaynea.github.io/reach.uq/reference/uq_monte_carlo.md)
for long series.

## Examples

``` r
h <- uq_quantity(c(1, 1, 1), u = 0.1, id = "h")
h <- uq_shared_source(h, "zero", 0.2)
s <- uq_sample(h, 5000, seed = 1)
round(cor(s)[1, 2], 1)   # shared source: correlated realisations
#> [1] 0.8
```

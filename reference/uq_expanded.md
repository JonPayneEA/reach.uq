# Expanded uncertainty interval

\$\$U = k\\u, \qquad \[\hat{x} - U,\\ \hat{x} + U\]\$\$ The coverage
factor \\k\\ is not a probability. `k = 2` does not give an exact 95%
interval: coverage depends on the distribution and on the reliability of
\\u\\. By default the interval is labelled with `k` and **no coverage is
asserted**. If you give `coverage`, then \\k = \Phi^{-1}((1+p)/2)\\ and
the basis states the Gaussian assumption. Physical bounds are never
applied silently: if the interval crosses them the basis says so.

## Usage

``` r
uq_expanded(x, k = 2, coverage = NULL)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- k:

  Coverage factor.

- coverage:

  Optional coverage probability, under a Gaussian model.

## Value

A `uq_interval` of type `"expanded_uncertainty"`.

## Examples

``` r
uq_expanded(uq_quantity(10, u = 0.5, id = "x"), k = 2)
#> <uq_interval> expanded_uncertainty  n = 1  [units not set]
#>   lower: 9
#>   upper: 11
#>   level: not asserted   k: 2
#>   basis: k * u with k = 2; coverage not asserted
```

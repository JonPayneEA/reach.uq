# The range of a set of alternative curves

Alternative reasonable choices (another objective, a limb fewer, a moved
breakpoint) give alternative curves. They have no probability, so the
result is a range, never an interval. At each point it gives the lowest
and highest curve, taken together with `base`, and which variant
produced each. Where the extreme is `base` itself, the label is
`base_label`.

## Usage

``` r
uq_range_variants(curves, base, base_label = "the rating itself")
```

## Arguments

- curves:

  A named list of numeric vectors, all the length of `base`.

- base:

  The curve being assessed.

- base_label:

  Label used where `base` is the extreme.

## Value

A data frame with `min`, `max`, `variant_min` and `variant_max`, one row
per element of `base`. `NULL` if `curves` is empty.

## See also

[`uq_refit_bands()`](https://jonpayneea.github.io/reach.uq/reference/uq_refit_bands.md)

## Examples

``` r
base <- c(1, 2, 3)
uq_range_variants(list(low = base * 0.9, high = base * c(1, 1.2, 1.1)), base)
#>   min max variant_min       variant_max
#> 1 0.9 1.0         low the rating itself
#> 2 1.8 2.4         low              high
#> 3 2.7 3.3         low              high
```

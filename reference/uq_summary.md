# Summarise a quantity or result

One row per element. Relative standard uncertainty \\u_r = u/\|E(X)\|\\
is undefined at or near zero, so it is `NA` where
`abs(estimate) <= zero_tol` and the reason is stated in the `note`
column.

## Usage

``` r
uq_summary(x, zero_tol = 1e-08, probs = c(0.05, 0.5, 0.95))
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  or `uq_result`.

- zero_tol:

  Estimates with smaller magnitude have no relative uncertainty.

- probs:

  For a result, the quantile probabilities to include.

## Value

A data frame.

## Examples

``` r
uq_summary(uq_quantity(c(0, 5), u = c(0.1, 0.5), id = "x"))
#>   id element index estimate standard relative units
#> 1  x       1    NA        0      0.1       NA  <NA>
#> 2  x       2    NA        5      0.5      0.1  <NA>
#>                                       note
#> 1 relative uncertainty undefined near zero
#> 2                                         
```

# Validate an uncertain quantity

Runs structural checks (finite loadings, unique source names, consistent
lengths) and scientific checks (a lognormal quantity is positive,
estimates lie within their physical bounds). It does not repair
anything.

## Usage

``` r
uq_validate(x)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

## Value

A data frame with `check`, `passed`, `detail`. `attr(, "valid")` is
`TRUE` when every check passed.

## Examples

``` r
uq_validate(uq_quantity(c(1, 2), u = 0.1, id = "x"))
#>                                                                 check passed
#> 1                              loadings finite where estimate present   TRUE
#> 2                independent amplitudes finite where estimate present   TRUE
#> 3                 source names unique across shared and element-level   TRUE
#> 4                                    estimates within physical bounds   TRUE
#> 5                                        lognormal estimates positive   TRUE
#> 6 standard uncertainty non-negative and finite where estimate present   TRUE
#>               detail
#> 1                   
#> 2                   
#> 3                   
#> 4 bounds [-Inf, Inf]
#> 5                   
#> 6                   
```

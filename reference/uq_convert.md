# Convert units or shift a quantity by constants

Applies \\y = a x + b\\. Uncertainty scales by \\\|a\|\\; the offset
\\b\\ changes the estimate only. Use it for unit conversion (`factor`
only) and for datum changes.

## Usage

``` r
uq_convert(x, factor = 1, offset = 0, units = x@units)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- factor:

  Multiplicative factor \\a\\, applied to the estimate and the
  uncertainty.

- offset:

  Additive constant \\b\\.

- units:

  Units of the result.

## Value

A `uq_quantity`.

## Examples

``` r
h_mm <- uq_quantity(1500, u = 2, units = "mm", id = "h")
uq_standard(uq_convert(h_mm, 0.001, units = "m"))
#> [1] 0.002
```

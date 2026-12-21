# Provenance of a quantity or result

Returns what is needed to audit an uncertainty estimate: identifier,
method and version, inputs, the table of sources, the random-number
record (for a result), limitations and any supporting evidence recorded
at construction. It contains no timestamps, so identical calculations
give identical records.

## Usage

``` r
uq_provenance(x)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  or `uq_result`.

## Value

A list.

## Examples

``` r
uq_provenance(uq_quantity(1, u = 0.1, id = "x"))$sources
#>   source   kind
#> 1      x shared
```

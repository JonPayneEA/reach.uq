# Standard uncertainty from instrument resolution

For resolution (quantisation increment) \\d\\, with rounding to the
nearest increment and a rectangular quantisation error on \\\[-d/2,
d/2\]\\: \$\$u = d/\sqrt{12}\$\$ Do not add this to an accuracy figure
that already includes resolution.

## Usage

``` r
uq_resolution(d)
```

## Arguments

- d:

  Resolution increment.

## Value

Standard uncertainty.

## Examples

``` r
uq_resolution(0.001)
#> [1] 0.0002886751
```

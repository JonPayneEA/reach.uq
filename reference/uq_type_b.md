# Type B standard uncertainty from an interval half-width

Converts a bounding half-width \\a\\ to a standard uncertainty under an
explicit distributional assumption: \$\$u = a/\sqrt{3}\\
\text{(rectangular)},\quad u = a/\sqrt{6}\\ \text{(triangular)},\quad u
= a/k\\ \text{(normal, expanded with coverage factor } k)\$\$ An
instrument accuracy limit is not a standard deviation, and the choice of
distribution must be justified by the evidence. There is no default
distribution for that reason.

## Usage

``` r
uq_type_b(
  half_width,
  distribution = c("rectangular", "triangular", "normal"),
  k = NULL
)
```

## Arguments

- half_width:

  The half-width \\a\\ of the interval.

- distribution:

  `"rectangular"`, `"triangular"` or `"normal"`.

- k:

  Coverage factor, required for `"normal"`.

## Value

Standard uncertainty, in the units of `half_width`.

## Examples

``` r
uq_type_b(0.005, "rectangular")
#> [1] 0.002886751
uq_type_b(0.01, "normal", k = 2)
#> [1] 0.005
```

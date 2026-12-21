# An interval that keeps its meaning

A generic pair of lower and upper values is not enough: an expanded
uncertainty interval, a confidence interval, a prediction interval, a
credible interval, a tolerance interval, a quantile interval, a scenario
range and a set of physical bounds answer different questions. A
`uq_interval` records which one it is, the coverage level (`NA` when no
coverage is claimed), the coverage factor and the basis for the claim.

## Usage

``` r
uq_interval(
  lower,
  upper,
  type,
  level = NA_real_,
  k = NA_real_,
  basis = NA_character_,
  method_id = NA_character_,
  id = NA_character_,
  units = NA_character_
)
```

## Arguments

- lower, upper:

  Interval limits, one pair per element.

- type:

  One of `"expanded_uncertainty"`, `"confidence"`, `"prediction"`,
  `"credible"`, `"tolerance"`, `"quantile"`, `"scenario_range"`,
  `"physical_bounds"`.

- level:

  Coverage probability in (0, 1), or `NA` when none is asserted.

- k:

  Coverage factor, where one was used.

- basis:

  Text stating what the interval rests on.

- method_id:

  Method that produced it.

- id:

  Identifier of the quantity it describes.

- units:

  Units of the limits.

## Value

A `uq_interval`.

## See also

[`uq_expanded()`](https://jonpayneea.github.io/reach.uq/reference/uq_expanded.md),
[`uq_bounds()`](https://jonpayneea.github.io/reach.uq/reference/uq_bounds.md)

## Examples

``` r
uq_interval(9, 11, type = "expanded_uncertainty", k = 2,
            basis = "k * u; coverage not asserted")
#> <uq_interval> expanded_uncertainty  n = 1  [units not set]
#>   lower: 9
#>   upper: 11
#>   level: not asserted   k: 2
#>   basis: k * u; coverage not asserted
```

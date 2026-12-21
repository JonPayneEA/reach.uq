# A collection of uncertainty components

A budget lists the identified sources of uncertainty in one measurement.
A duplicate `component_id` is an error: it is the usual way for the same
source to be counted twice.

## Usage

``` r
uq_budget(..., id = NULL)
```

## Arguments

- ...:

  [`uq_component()`](https://jonpayneea.github.io/reach.uq/reference/uq_component.md)
  objects, or one list of them.

- id:

  Budget identifier.

## Value

A `uq_budget`.

## Details

For a scalar measurand the combined standard uncertainty is \$\$u^2 =
\sum\_{g}\Big(\sum\_{i \in g} c_i u_i\Big)^2 + \sum\_{j\\
\mathrm{independent}} (c_j u_j)^2\$\$ where \\g\\ runs over dependence
groups. Components in one group add coherently. Use
[`uq_from_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_from_budget.md)
to turn a budget into a
[`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
for a vector of estimates.

## Examples

``` r
b <- uq_budget(
  uq_component("accuracy", standard_uncertainty = 0.002),
  uq_component("datum", standard_uncertainty = 0.003, dependence_group = "zero")
)
uq_standard(b)
#> [1] 0.003605551
```

# Select elements of an uncertain series

Subsetting keeps every source, including the element-level ones, so two
elements taken from one series stay correctly correlated and an element
subtracted from itself gives zero. Element-level independent parts
become named sources (`"<id>::<position>"`), which needs an `m x m`
block for `m` selected elements. For large windows use
[`uq_weighted_sum()`](https://jonpayneea.github.io/reach.uq/reference/uq_weighted_sum.md)
or
[`uq_integrate()`](https://jonpayneea.github.io/reach.uq/reference/uq_integrate.md)
with zero weights outside the window instead.

## Usage

``` r
uq_subset(x, i, id = NULL, max_elements = 5000L)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- i:

  Integer, logical or negative index.

- id:

  Identifier of the result.

- max_elements:

  Largest selection allowed.

## Value

A `uq_quantity`.

## Examples

``` r
q <- uq_quantity(c(5, 9, 6), u = 1, id = "series")
rise <- uq_difference(uq_subset(q, 2), uq_subset(q, 1))
uq_standard(rise)
#> [1] 1.414214
```

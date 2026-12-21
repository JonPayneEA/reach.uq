# Join quantities into one joint vector

Concatenates quantities so they can be propagated together. Shared
sources are aligned by name, so dependence between the inputs is
preserved. Every element keeps its identity: an element of the joint
vector is the same random variable as the element it came from, so the
two cancel when subtracted, and a quantity that appears twice is
perfectly correlated with itself.

## Usage

``` r
uq_combine(..., id = NULL)
```

## Arguments

- ...:

  Quantities, optionally named.

- id:

  Identifier of the joint quantity.

## Value

A `uq_quantity` whose elements are those of the inputs in order.

## Examples

``` r
a <- uq_quantity(1, u = 0.1, id = "a")
b <- uq_quantity(2, u = 0.2, id = "b")
uq_standard(uq_combine(a, b))
#> [1] 0.1 0.2
```

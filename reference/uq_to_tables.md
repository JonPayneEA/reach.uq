# Normalised persistence representation

Splits a quantity into plain tables suitable for Parquet, Arrow or CSV,
with shared source definitions stored once, apart from the observation
records. An arbitrary S7 object is not reliably persisted without an
explicit schema, so this is the schema:

## Usage

``` r
uq_to_tables(x)

uq_from_tables(tables)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- tables:

  A list from `uq_to_tables()`.

## Value

`uq_to_tables()` a list of data frames. `uq_from_tables()` a
`uq_quantity`.

## Details

- `observations`: `element`, `index`, `estimate`, `bias`, `units`.

- `sources`: one row per source: `source`, `kind`.

- `loadings`: long, sparse: `element`, `source`, `value` (non-zero
  only).

- `independent`: long: `element`, `source`, `amplitude`.

- `limitations`: `limitation`, one row each.

- `marginal`: `value`, the sorted draws of an empirical quantity.

- `meta`: quantity-level fields.

`uq_from_tables()` rebuilds the estimate, the uncertainty, every source,
the marginal distribution and the limitations. The free-form provenance
list and the budget components have no table: store
[`uq_provenance()`](https://jonpayneea.github.io/reach.uq/reference/uq_provenance.md)
beside these if you need them. The original observation records of the
data store are never modified.

## Examples

``` r
x <- uq_shared_source(uq_quantity(c(1, 2), u = 0.1, id = "x"), "zero", 0.2)
tb <- uq_to_tables(x)
all.equal(uq_standard(uq_from_tables(tb)), uq_standard(x))
#> [1] TRUE
```

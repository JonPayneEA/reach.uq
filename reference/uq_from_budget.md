# Turn an uncertainty budget into a quantity

Builds a
[`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
from a
[`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md)
and a vector of estimates. Each component contributes the amplitude
\\c\\u\\, multiplied by \\\|\hat{x}\|\\ for a relative component:

## Usage

``` r
uq_from_budget(
  budget,
  estimate,
  id = NULL,
  units = NA_character_,
  periods = NULL,
  allow_unassessed = FALSE,
  bounds = c(-Inf, Inf),
  distribution = "normal",
  index = NULL,
  share_id = NULL
)
```

## Arguments

- budget:

  A
  [`uq_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_budget.md).

- estimate:

  Numeric estimates.

- id:

  Quantity identifier.

- units:

  Units.

- periods:

  Optional vector, one per element. Shared components get a separate
  draw per period (for example one datum error per applicability
  period).

- allow_unassessed:

  Record unassessed components as limitations instead of stopping.

- bounds, distribution, index:

  As
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- share_id:

  Scope of the shared sources. Defaults to `id`.

## Value

A `uq_quantity` that retains the components in `@components`.

## Details

- an independent component (no `dependence_group`) becomes an
  element-level independent part, named `"<id>/<component_id>"`;

- a component with a `dependence_group` becomes one shared source named
  `"<share_id>/<group>"` (per period when `periods` is given), and
  components in one group add coherently.

Quantities with different `id`s and different `share_id`s share nothing
by accident. **Never give two different series the same `id`**: the id
names the element-level independent noise, which would then coincide by
position. To share a source between series, for example one gauge's
datum across two record segments, give them different `id`s and the same
`share_id`.

A component with no standard uncertainty is an error unless
`allow_unassessed = TRUE`, in which case it is recorded in the
quantity's `limitations` as not assessed. It is never counted as zero.

## Examples

``` r
b <- uq_budget(
  uq_component("resolution", standard_uncertainty = uq_resolution(0.001)),
  uq_component("datum", standard_uncertainty = 0.004, dependence_group = "zero")
)
h <- uq_from_budget(b, c(1.2, 1.5, 1.1), id = "stage", units = "m")
uq_standard(h)
#> [1] 0.004010403 0.004010403 0.004010403
```

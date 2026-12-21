# Instrument uncertainty profile

A profile names the uncertainty components an instrument type needs
assessed and how they depend on one another. It is a version-controlled
description of *what must be known*, not a store of defaults. **No
standard uncertainty is ever filled in for you.** A component with
`standard_uncertainty = NA` is reported as unassessed by
[`uq_stage()`](https://jonpayneea.github.io/reach.uq/reference/uq_stage.md)
and
[`uq_rainfall()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall.md).

## Usage

``` r
uq_instrument_profile(
  profile_id,
  profile_version,
  instrument_type,
  components,
  status = c("illustrative", "assessed", "approved"),
  applicability = list()
)
```

## Arguments

- profile_id, profile_version:

  Identifier and version.

- instrument_type:

  Free text, for example `"pressure_transducer"`.

- components:

  A list of
  [`uq_component()`](https://jonpayneea.github.io/reach.uq/reference/uq_component.md)
  objects.

- status:

  `"illustrative"`, `"assessed"` or `"approved"`.

- applicability:

  Named list: `quantity`, `units`, and any conditions.

## Value

A `uq_profile` (an S3 list).

## Examples

``` r
p <- uq_instrument_profile(
  "example_pressure_transducer", "0.1.0", "pressure_transducer",
  components = list(
    uq_component("instrument_accuracy"),
    uq_component("gauge_datum", dependence_group = "gauge_zero")))
p$status
#> [1] "illustrative"
```

# An individual uncertainty component

One identified source of uncertainty in a measurement, with the evidence
and the dependence it carries. A component contributes the signed
amplitude \\c\\u\\ to a quantity, where \\c\\ is the sensitivity
coefficient and \\u\\ the standard uncertainty. With
`scaling = "relative"` the amplitude is also multiplied by the absolute
reference estimate, element by element.

## Usage

``` r
uq_component(
  component_id,
  source_id = component_id,
  name = component_id,
  standard_uncertainty = NA_real_,
  estimate = NA_real_,
  distribution = "unspecified",
  bias = 0,
  sensitivity = 1,
  units = NA_character_,
  dependence_group = NA_character_,
  temporal_model = "none",
  spatial_model = "none",
  applicability = NA_character_,
  provenance = list(),
  method_id = NA_character_,
  method_version = NA_character_,
  scaling = c("absolute", "relative"),
  evidence_status = NULL
)
```

## Arguments

- component_id:

  Stable identifier, unique within a budget.

- source_id:

  Identifier of the underlying physical source, for reporting.

- name:

  Descriptive name.

- standard_uncertainty:

  Standard uncertainty in the quantity's units (or a relative fraction
  when `scaling = "relative"`). `NA` means not assessed.

- estimate:

  Component reference value, where one exists.

- distribution:

  Distributional assumption, as text. Informational: it records how
  `standard_uncertainty` was derived.

- bias:

  Estimated systematic error, in the quantity's units.

- sensitivity:

  Sensitivity coefficient \\\partial f/\partial x_i\\.

- units:

  Physical units.

- dependence_group:

  Latent-source identifier, or `NA` for independent.

- temporal_model, spatial_model:

  Text description of the dependence model.

- applicability:

  Conditions under which the component applies.

- provenance:

  A list of supporting evidence.

- method_id, method_version:

  Scientific method and its version.

- scaling:

  `"absolute"` or `"relative"`.

- evidence_status:

  `"assessed"`, `"assumed"` or `"required"`. Defaults to `"assessed"`
  when a standard uncertainty is given and `"required"` when not.

## Value

A `uq_component`.

## Details

**Dependence.** A component with `dependence_group = NA` is independent
from element to element. A component with a `dependence_group` is one
latent source shared by every element it is applied to. Two components
with the same `dependence_group` are the same source: their amplitudes
add coherently, not in quadrature.

**Missing evidence.** `standard_uncertainty = NA` marks a source that
has not been assessed. It is never read as zero.
[`uq_from_budget()`](https://jonpayneea.github.io/reach.uq/reference/uq_from_budget.md)
refuses an unassessed component unless the caller says to record it as a
limitation.

## Examples

``` r
uq_component("datum", standard_uncertainty = 0.003, dependence_group = "gauge_zero",
             units = "m")
#> <reach.uq::uq_component>
#>  @ component_id        : chr "datum"
#>  @ source_id           : chr "datum"
#>  @ name                : chr "datum"
#>  @ estimate            : num NA
#>  @ standard_uncertainty: num 0.003
#>  @ distribution        : chr "unspecified"
#>  @ bias                : num 0
#>  @ sensitivity         : num 1
#>  @ units               : chr "m"
#>  @ dependence_group    : chr "gauge_zero"
#>  @ temporal_model      : chr "none"
#>  @ spatial_model       : chr "none"
#>  @ applicability       : chr NA
#>  @ provenance          : list()
#>  @ method_id           : chr NA
#>  @ method_version      : chr NA
#>  @ scaling             : chr "absolute"
#>  @ evidence_status     : chr "assessed"
```

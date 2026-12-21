# Read an instrument profile from YAML

Reads the profile layout used in `inst/measurement_profiles/`. Needs the
`yaml` package. A `standard_uncertainty` that is absent, `null` or
`unspecified` reads as `NA` (not assessed).

## Usage

``` r
uq_read_profile(path)
```

## Arguments

- path:

  Path to a YAML file.

## Value

A `uq_profile`.

## Examples

``` r
f <- system.file("measurement_profiles", "example_pressure_transducer.yml", package = "reach.uq")
if (nzchar(f) && requireNamespace("yaml", quietly = TRUE)) uq_read_profile(f)
#> <uq_profile> example_pressure_transducer v0.1.0  [pressure_transducer]  status: illustrative
#>   - instrument_accuracy    u = NOT ASSESSED  independent
#>   - gauge_datum            u = NOT ASSESSED  shared: gauge_zero
```

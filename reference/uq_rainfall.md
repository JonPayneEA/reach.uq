# Rainfall measurement uncertainty

Builds an uncertain rainfall series from the components you can
evidence: \$\$P\_{obs,t} = (1 + b)\\P\_{true,t} + \epsilon_t\$\$ where
the shared multiplicative bias \\b\\ is `calibration_rel`, the
proportional independent error is `random_rel`, and the additive
independent error is the resolution term \\d/\sqrt{12}\\. Each is
optional, and each omitted component is **recorded as not assessed**,
not taken as zero. With nothing assessed at all the call is refused
(`uq_error_unassessed`): state a component as `0` if it is known to be
exact. Rainfall error is not assumed Gaussian, independent through time
or independent between gauges: the calibration bias is one source per
gauge, and the same `calibration_id` on two gauges makes them share it.

## Usage

``` r
uq_rainfall(
  rain,
  id = NULL,
  units = "mm",
  resolution = NULL,
  calibration_rel = NULL,
  random_rel = NULL,
  calibration_id = NULL,
  undercatch = NULL,
  index = NULL
)
```

## Arguments

- rain:

  Numeric rainfall observations.

- id:

  Gauge identifier.

- units:

  Units (default `"mm"`).

- resolution:

  Measuring increment \\d\\ (for example the tip size).

- calibration_rel:

  Relative standard uncertainty of a shared calibration bias (a
  fraction).

- random_rel:

  Relative standard uncertainty of independent error (a fraction).

- calibration_id:

  Source id of the shared calibration bias.

- undercatch:

  Optional list `list(c = , u = )`, applied with
  [`uq_rainfall_undercatch()`](https://jonpayneea.github.io/reach.uq/reference/uq_rainfall_undercatch.md).

- index:

  Optional time index.

## Value

A `uq_quantity`.

## Details

Rainfall is non-negative. The quantity has lower bound zero. Where the
realisation would otherwise be negative, sampling truncates the normal
distribution by inverse-CDF transformation. That changes the mean
slightly for small values, and that effect is a property of the bound.

## Examples

``` r
g <- uq_rainfall(c(0, 1.2, 3.4, 0.2), id = "gauge1", resolution = 0.2,
                 calibration_rel = 0.03, random_rel = 0.02,
                 undercatch = list(c = 0.06, u = 0.02))
g@limitations
#> [1] "first-order (Gaussian linearised) propagation"        
#> [2] "undercatch fraction assumed relative to true rainfall"
#> [3] "first-order propagation: poor for large u_c"          
```

# Stage measurement uncertainty

Builds an uncertain stage series from a profile. With independent
components \\u\_{instrument}, u\_{resolution}, u\_{drift}, u\_{other}\\
and a shared datum error \\\delta\\, \$\$h^\*\_t = h_t + \delta +
\epsilon_t, \qquad u_h^2 = u\_\delta^2 + u\_\epsilon^2, \qquad
\mathrm{Cov}(h^\*\_i, h^\*\_j) = u\_\delta^2\\ (i \ne j)\$\$ The datum
error is one source, shared by every timestep in a period (or every
timestep, with `periods = NULL`). It is preserved when stage is passed
through a rating, so two discharges from the same gauge carry the same
datum error and a peak-minus-baseline difference gets the right
cancellation.

## Usage

``` r
uq_stage(
  stage,
  profile,
  id = NULL,
  units = "m",
  periods = NULL,
  allow_unassessed = FALSE,
  index = NULL,
  gauge_id = NULL
)
```

## Arguments

- stage:

  Numeric stage observations.

- profile:

  A `uq_profile`
  ([`uq_instrument_profile()`](https://jonpayneea.github.io/reach.uq/reference/uq_instrument_profile.md),
  [`uq_read_profile()`](https://jonpayneea.github.io/reach.uq/reference/uq_read_profile.md)).

- id:

  Identifier of this series. Never reuse one `id` for two different
  series: it names the element-level noise.

- units:

  Units of stage.

- periods:

  Optional vector of datum periods, one per observation.

- allow_unassessed:

  Record unassessed components as limitations.

- index:

  Optional time index.

- gauge_id:

  Identifier of the gauge. Datum sources are named
  `"<gauge_id>/<group>"`, so two series with the same `gauge_id` share
  their datum error. Defaults to `id`.

## Value

A `uq_quantity`.

## Details

Components are those of the profile. Nothing is added. Avoid counting
accuracy and resolution twice if the published specification already
combines them: include one or the other. Components of the profile with
no standard uncertainty stop the call unless `allow_unassessed = TRUE`.

## Examples

``` r
p <- uq_instrument_profile("demo", "0.1", "transducer", components = list(
  uq_component("accuracy", standard_uncertainty = 0.002),
  uq_component("datum", standard_uncertainty = 0.005, dependence_group = "zero")))
h <- uq_stage(c(1.2, 1.5, 2.1), p, id = "gauge_A", units = "m")
round(uq_covariance(h), 6)
#>         [,1]    [,2]    [,3]
#> [1,] 2.9e-05 2.5e-05 2.5e-05
#> [2,] 2.5e-05 2.9e-05 2.5e-05
#> [3,] 2.5e-05 2.5e-05 2.9e-05
```

# Integrate an uncertain series over time

Event volume from discharge \\Q\\ is the weighted sum \$\$V = \sum_t w_t
Q_t, \qquad u_V^2 = w^T \Sigma_Q\\ w\$\$ with \\w_t = \Delta t_t\\ for
rectangular integration and, for trapezoidal integration over intervals
\\\Delta t_i\\ between samples, \\w_1 = \Delta t_1/2\\, \\w_t = (\Delta
t\_{t-1} + \Delta t_t)/2\\, \\w_n = \Delta t\_{n-1}/2\\. Discharge in
m3/s times seconds gives m3. The calculation is matrix-free, so a
ten-year 15-minute record is handled without forming its covariance.

## Usage

``` r
uq_integrate(
  x,
  dt = NULL,
  time = NULL,
  rule = c("rectangular", "trapezoid"),
  window = NULL,
  id = NULL,
  units = NULL
)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  series.

- dt:

  Time step in seconds (or a `difftime`): one number, or (rectangular)
  one per element, or (trapezoid) one per interval (`length(x) - 1`).
  Ignored if `time` is given.

- time:

  Optional times, one per element: `POSIXct`, `Date`, `difftime`, or
  numeric seconds. Dates and difftimes are converted to seconds.

- rule:

  `"rectangular"` or `"trapezoid"`.

- window:

  Optional integer or logical index of the elements to integrate. It may
  have gaps, which add nothing: the trapezoidal rule joins only
  neighbouring elements. Weights are zero outside it, and trapezoid end
  weights apply at its ends.

- id, units:

  Identifier and units of the result. The default units are those of `x`
  times seconds, as text.

## Value

A length-one `uq_quantity`.

## Details

Persistent (shared) errors accumulate linearly and independent errors as
a square root: that distinction is the point of tracking sources.

Event detection and the choice of window belong to the calling package.
Pass the window as `window`.

## Examples

``` r
Q <- uq_quantity(rep(5, 100), u = 0.5, units = "m3/s", id = "Q")
uq_standard(uq_integrate(Q, dt = 900, units = "m3"))
#> [1] 4500
```

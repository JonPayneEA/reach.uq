# Rain gauge example with real reach.io data

Run on 21 December 2026, and again on 29 December 2026 once dry steps no longer carried the resolution term. Data: one month (1 to 31 January 2024) of 15-minute rainfall for three Environment Agency gauges near Bristol, downloaded through `reach.io::download_hydrology()` from the Hydrology API. Script: `inst/examples/rain_gauge_reach_io.R`. Figure: `validation/rain_gauge_uncertainty.png`.

reach.io was loaded from a scratch copy with the `arrow` import removed, because arrow could not be built in this container. In-memory download does not use arrow. The reach.io repository was not modified.

## Data findings

| Gauge | Steps | Missing | Quality flag | Smallest non-zero reading |
|---|---:|---:|---|---:|
| Paulton | 2976 | 0 | Good | 0.2 mm |
| Barrow Gurney | 2976 | 0 | **Suspect, every step** | 0.2 mm |
| Keynsham | 2976 | 27 | Good | 0.005 mm |

- Paulton and Barrow Gurney show a 0.2 mm tip size. Keynsham does not, so its resolution is **not assessed**.
- Barrow Gurney is flagged Suspect for the whole month. Its numbers are shown and are not endorsed.
- Statistics use the 2949 steps where all three gauges have a value.

## Results

The 5 per cent calibration term is an **assumption**, not a measurement.

| Gauge | Total (mm) | u, package (mm) | u, calibration only (mm) |
|---|---:|---:|---:|
| Paulton | 97.80 | 4.96 | 4.89 |
| Barrow Gurney | 83.40 | 4.25 | 4.17 |
| Keynsham | 98.94 | 4.95 | 4.95 |

Mean of the three gauges: 93.38 mm.

| Areal mean total | u (mm) |
|---|---:|
| Independent calibration per gauge | 2.70 |
| One calibration source shared by all three | 4.67 |

Naming the calibration source as shared removes the averaging benefit. That is the point of tracking sources by name.

At the wettest step (Paulton, 4 January 2024 17:45, 2.2 mm) the standard uncertainty is 0.124 mm. A dry step has none: rain too light to register is recorded as not assessed.

## Finding: the resolution model still overstates totals, by less

`uq_rainfall()` applies the resolution term d/sqrt(12) as independent noise at every step with rain. For a tipping-bucket gauge the quantisation error of a cumulative total is bounded by about one tip, so it does not grow as the square root of the number of wet steps.

- For Paulton, with 206 wet steps, the package adds 0.83 mm of independent resolution uncertainty to the monthly total. A one-tip bound gives 0.058 mm.
- The package total is 4.96 mm. Calibration alone gives 4.89 mm.
- Monte Carlo gives a mean of 97.9 mm and a standard deviation of 4.98 mm, in line with the 97.8 mm recorded and the 4.96 mm above.

The first run put the term on the 2743 dry steps too. The bound at zero then turned the error of each dry step into rain, so a simulated total came out far too high, and its standard deviation (5.31 mm) disagreed with the first-order one (5.81 mm). The figure `rain_gauge_uncertainty.png` is from that run.

Per-step uncertainty is fair. Recorded as limitation 15 in `documentation/scientific_limitations.md`.

## What this does not show

- The calibration, undercatch and wind-effect uncertainty of these gauges. No evidence was supplied.
- Comparison with any UKCEH rainfall uncertainty tool.
- Any statement about the true catchment rainfall. Three point gauges are not an areal estimate.

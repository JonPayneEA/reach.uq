# Rain gauge example with real reach.io data

Run on 21 December 2026. Data: one month (1 to 31 January 2024) of 15-minute rainfall for three Environment Agency gauges near Bristol, downloaded through `reach.io::download_hydrology()` from the Hydrology API. Script: `inst/examples/rain_gauge_reach_io.R`. Figure: `validation/rain_gauge_uncertainty.png`.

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
| Paulton | 97.80 | 5.81 | 4.89 |
| Barrow Gurney | 83.40 | 5.22 | 4.17 |
| Keynsham | 98.94 | 4.95 | 4.95 |

Mean of the three gauges: 93.38 mm.

| Areal mean total | u (mm) |
|---|---:|
| Independent calibration per gauge | 2.70 |
| One calibration source shared by all three | 4.67 |

Naming the calibration source as shared removes the averaging benefit. That is the point of tracking sources by name.

At the wettest step (Paulton, 4 January 2024 17:45, 2.2 mm) the standard uncertainty is 0.124 mm. At a dry step it is 0.058 mm, the resolution term alone.

## Finding: the resolution model overstates totals

`uq_rainfall()` applies the resolution term d/sqrt(12) as independent noise at every step, dry steps included. For a tipping-bucket gauge that is wrong for accumulations. The quantisation error of a cumulative total is bounded by about one tip, so it does not grow as the square root of the step count.

- For Paulton the package adds 3.14 mm of independent resolution uncertainty to the monthly total. A one-tip bound gives 0.058 mm.
- The package total (5.81 mm) is therefore too high. Calibration alone gives 4.89 mm, and adding the one-tip bound gives 4.89 mm.
- Monte Carlo gives a standard deviation of 5.31 mm, not 5.81 mm. The difference comes from truncating the roughly 2700 dry steps at zero, which cuts their variance to about 36 per cent. The two methods disagree because the resolution model is wrong for this use, not because either calculation is faulty.

Per-step uncertainty is fair. Accumulated uncertainty is overstated. Recorded as limitation 15 in `documentation/scientific_limitations.md`.

## What this does not show

- The calibration, undercatch and wind-effect uncertainty of these gauges. No evidence was supplied.
- Comparison with any UKCEH rainfall uncertainty tool.
- Any statement about the true catchment rainfall. Three point gauges are not an areal estimate.

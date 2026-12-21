# Architecture review

Evidence date: 21 December 2026. Source: the repositories present on the development machine, read directly. Nothing here comes from memory of how the packages ought to look.

## 1. What exists

| Package | Version | Present | Notes |
|---|---|---|---|
| reach.utils | 0.1.0 | Yes | Datetime, config, logging, assertions, QC helpers. 57 exports. |
| reach.io | 0.1.3.9000 | Yes | Hydrometric ingestion to Bronze Parquet. 69 exports. Scope is input and output only. |
| reach.rate | 0.2.0 | Yes | Rating fitting, diagnostics and application. 89 exports. Already holds rating uncertainty. |
| reach.hydro | 0.77.0 | Yes | PDM, calibration, FEH, events. 348 exports, 165 R files. |
| flode | n/a | **No** | No repository. Package loading and re-export arrangements are unknown. |
| reach.meteo, reach.basin, reach.network | n/a | **No** | Not present. |
| reach.postproc | n/a | **No** | Named in reach.hydro `Suggests` (>= 0.13.0) and `Remotes`. Not inspectable. |
| reach.ensemble, reach.validate, reach.viz | n/a | **No** | `reach.io` documents QC as moving to `reach.validate` and plotting to `reach.viz`. No code. |
| reach.hydro.feh | n/a | **Does not exist** | The UKCEH mapping note in reach.hydro lists it. FEH code is in reach.hydro (`feh_*.R`). Not created, as instructed. |

Every statement about an absent package is a statement about absence of evidence. None of them describes its behaviour.

## 2. Conventions found

| Concern | Finding | Evidence |
|---|---|---|
| Object system | S7 throughout. Class generators are CamelCase with a `Flode` prefix (`FlodeRating`, `FlodeUncertainty`, `FlodeRainfall_15min`). | `reach.rate/R/flode_classes.R`, `reach.io/R/classes.R` |
| Generic handles | reach.rate registers methods on external generics through named handles, to avoid an S7 1.0.0 replacement-call problem. | `reach.rate/R/s7_external.R` |
| Function naming | snake_case, verb-first or noun-first, no package prefix (`fit_rating`, `apply_rating`, `read_bronze`). | all packages |
| Dependencies | Heavy imports are accepted (reach.rate imports ggplot2). Optional packages go in `Suggests`. reach.hydro calls reach.io and reach.postproc only when installed. | DESCRIPTION files, `reach_io_compat.R` |
| Native code | reach.rate: one C99 file with an ABI version. reach.hydro: cpp11 plus C. | `reach.rate/src`, `reach.hydro/src` |
| Tests | testthat edition 3 everywhere. 10 to 113 test files. | DESCRIPTION, `tests/testthat` |
| Documentation | roxygen2 with markdown, pkgdown, vignettes. Files begin with a header block (`Tool`, `Description`, `Tier`, `Inputs`, `Outputs`). | R sources |
| Errors | Mixed. reach.rate uses `stop(call. = FALSE)`. reach.utils uses `cli::cli_abort`. reach.hydro uses `checkmate`. | R sources |
| Logging | reach.utils `log_*` over cli. reach.rate imports `logger`. | `reach.utils/R/logging.R`, DESCRIPTION |
| Provenance | reach.io: a register CSV written by `write_provenance_record()`. reach.rate: `FlodeEvidence` and `rating_provenance()`. reach.hydro: `feh_provenance()`. Three schemes, none shared. | R sources |
| Configuration | YAML through reach.utils and, in reach.hydro, per-module settings files. | `reach.utils/R/config.R`, `reach.hydro/R/*_settings.R` |
| CI | GitHub Actions. reach.rate runs R CMD check on Windows and Ubuntu. reach.hydro runs tests only on one platform. | `.github/workflows` |

## 3. Overlap that matters for reach.uq

1. **reach.rate already quantifies rating uncertainty.** `rating_uncertainty()` resamples gaugings, perturbs them by stated gauging uncertainty, and reports `sampling`, `gauging`, `structure` and `combined` bands in a `FlodeUncertainty` object. Gaugings sharing a `group_by` value share an error. It records `Not assessed` notes rather than assuming zero.
2. **reach.rate already holds GUM-style structure uncertainty.** `weir_equations.R` combines discharge-coefficient and head uncertainty in quadrature for four structure types.
3. **reach.hydro already propagates input error by simulation.** `input_uncertainty()` perturbs rainfall and evaporation and runs storm-by-storm factors. `calibrate_bayes()` and `posterior_band()` give parameter bands. `pdm_sensitivity()` implements Morris and Sobol screening.
4. **reach.hydro calls reach.rate's uncertainty by injection.** `rain_rating.R` takes the reach.rate functions as an argument `rr`. This is the pattern reach.uq should follow in reverse.
5. **reach.io stores ratings** (`FlodeRatingCurve`, `FlodeRatingSet`) as well as reach.rate. That is a pre-existing duplication and not reach.uq's to resolve.

None of these tracks a source identity through a calculation. That is the gap reach.uq fills.

## 4. Decisions and their consequences

| Decision | Consequence |
|---|---|
| reach.uq imports no domain package. Domain functions arrive as closures. | Matches section 5.1 of the specification. reach.rate and reach.hydro may use reach.uq in `Suggests`. No cycle is possible. |
| Class generators are internal. Constructors are exported as `uq_*()` functions. | The specification names `uq_quantity()` and the like. A `Flode*` generator name would clash with nothing but would not match the specified API. The mismatch with ecosystem naming is recorded as gap G-01. |
| Uncertainty is held as loadings on named independent sources. | Dependence survives arithmetic and propagation. Memory scales with series length times the number of shared sources, not its square. |
| reach.uq does not import reach.utils. | reach.utils assertions raise unclassed errors and the package tests classed conditions. Nothing in reach.utils is needed yet. Recorded as gap G-04. |
| No new object for time series or fields. | A series is a `uq_quantity` with an `index`. The classes `uq_series`, `uq_field` and `uq_dependence` were not justified by a requirement. |
| Native code is not introduced. | Ten years at 15 minutes integrates in about two seconds in R. See `validation/benchmark_results.md`. |

## 5. What this review does not establish

- The behaviour of any absent package.
- How flode loads or re-exports packages.
- Whether reach.rate's rating objects expose parameter covariance in a form `uq_quantity(covariance = )` can take. `FlodeRating` was not read in full.
- Any UKCEH method. No UKCEH source file is on the machine.

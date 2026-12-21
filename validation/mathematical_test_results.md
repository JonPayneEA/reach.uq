# Test results

Run on R 4.3.3 with testthat 3.2.1, reach.uq 0.0.0.9000, `NOT_CRAN=true`.

| test file | tests | expectations | failed | errors | skipped | warnings |
|---|---:|---:|---:|---:|---:|---:|
| covariance | 7 | 27 | 0 | 0 | 0 | 0 |
| intervals-provenance | 9 | 43 | 0 | 0 | 0 | 0 |
| measurement | 16 | 51 | 0 | 0 | 0 | 0 |
| monte-carlo | 16 | 68 | 0 | 0 | 0 | 0 |
| propagation | 13 | 37 | 0 | 0 | 0 | 0 |
| reference-cases | 12 | 36 | 0 | 0 | 0 | 0 |
| refit | 7 | 24 | 0 | 0 | 0 | 0 |
| review-regressions | 12 | 77 | 0 | 0 | 0 | 0 |
| scale | 2 | 5 | 0 | 0 | 0 | 0 |
| segmented-rating | 5 | 8 | 0 | 0 | 1 | 0 |
| sources | 10 | 31 | 0 | 0 | 0 | 0 |
| statistics | 6 | 40 | 0 | 0 | 0 | 0 |
| **total** | 115 | 447 | 0 | 0 | 1 | 0 |

## Specification reference cases

Tests A to H of specification section 45.2 are in `test-reference-cases.R`. They pass with the values given in the specification, to numerical tolerance.

## Skipped tests

- `segmented-rating`: reach.rate is used when present

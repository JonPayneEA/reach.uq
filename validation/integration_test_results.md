# Integration test results

## What ran

`tests/testthat/test-segmented-rating.R` couples separate flood events through shared rating parameters. It uses a closure that stands in for a segmented rating. It tests four properties:

- first-order and Monte Carlo agree away from a segment boundary;
- near a boundary the first-order derivative misleads and Monte Carlo does not;
- shared rating parameters couple separate events;
- a ratio of two discharges from one rating carries far less uncertainty than a ratio from two ratings.

These passed in the recorded run (`validation/mathematical_test_results.md`).

## What did not run

`reach.rate` is not installed in this environment, so the test `reach.rate is used when present` was skipped. That test is also weak. It asserts only that `reach.rate::apply_rating` is a function. It does not call reach.rate with real parameters.

No test exercises reach.io, reach.hydro or any absent package.

## Status

Integration with the ecosystem is **not verified**. The closure-based tests show that reach.uq can carry a rating's uncertainty when handed a function and a covariance. They do not show that reach.rate exposes either in a usable form (gaps G-05 and G-06).

# UKCEH verification report

**Verification was not performed.** The UKCEH source code was not available, so there is nothing to verify and nothing to compare against.

## Items from the specification

| # | Item | Status |
|---|---|---|
| 1 to 12 | Twelve reported defects in the UKCEH scripts | Not reproduced. Code absent. |
| 13 | Equivalence of reach.uq outputs to UKCEH outputs on shared inputs | Not tested. No reference outputs. |
| 14 | Licence position | Not established (gap G-03). |

## What was verified instead

- Reference cases A to H from the supplied specification pass (`validation/mathematical_test_results.md`).
- The reach.uq implementation of each equation matches a hand calculation, or a closed form, as stated in the tests.

These show that reach.uq computes the supplied equations correctly. They do not show that UKCEH computes them the same way, or that either is scientifically right for a given gauge.

## Statement to carry forward

Do not describe any reach.uq function as a validated implementation of a UKCEH method. Describe it as an independent implementation of a stated equation, tested against analytical cases.

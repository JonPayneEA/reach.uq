# Flode integration plan

flode is absent, so this is a plan. No code was written against it.

## Principles

1. reach.uq stays free of ecosystem imports.
2. Domain packages list reach.uq in `Suggests` and call it behind `requireNamespace()`, the pattern reach.hydro already uses for reach.io.
3. Domain functions reach reach.uq as closures, and rating covariance as a matrix.
4. No existing package is modified until its integration specification is agreed. See `integration/`.

## Order of work

| Step | Package | Action | Blocked by |
|---|---|---|---|
| 1 | reach.rate | Establish whether `FlodeRating` exposes parameter covariance or draws. Write the adapter specification. | G-05, G-06 |
| 2 | reach.rate | Agree the name and contract of an adapter returning a `uq_quantity` (G-13). | Step 1 |
| 3 | reach.io | Decide whether `uq_provenance` maps onto the register. | G-08 |
| 4 | reach.hydro | Identify which of `input_uncertainty`, `calibrate_bayes` and the FEH functions should call reach.uq. | Owner decision |
| 5 | flode | Decide loading, re-export and version reporting. | G-09 |
| 6 | Absent packages | Specify once they exist. | G-10 |

## Naming

The ecosystem names classes `Flode*`. Decide before any release whether reach.uq keeps `uq_*` (gap G-01).

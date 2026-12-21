# Validate a covariance or correlation matrix

Checks that a matrix is finite, square, symmetric within tolerance and
positive semidefinite within tolerance. Optionally checks a unit
diagonal (a correlation matrix). **The matrix is never altered.** An
invalid matrix is rejected with a condition of class
`uq_error_covariance`. Any numerical adjustment a caller wants must be
made explicitly, and recorded by the caller.

## Usage

``` r
uq_cov_validate(
  S,
  tol = 1e-08,
  unit_diagonal = FALSE,
  action = c("error", "report")
)
```

## Arguments

- S:

  A numeric matrix.

- tol:

  Relative tolerance.

- unit_diagonal:

  Require a diagonal of one within `tol`, and entries in \\\[-1, 1\]\\.

- action:

  `"error"` to abort on failure, `"report"` to return the outcome
  without aborting.

## Value

Invisibly, a list with `valid`, `min_eigenvalue`, `max_asymmetry` and
`issues`.

## Details

Symmetry is tested as \\\max\|S - S^T\| \le tol \cdot \max(1,
\max\|S\|)\\. Positive semidefiniteness is tested on the smallest
eigenvalue of the symmetrised matrix: \\\lambda\_{min} \ge -tol \cdot
\max(1, \lambda\_{max})\\.

## Examples

``` r
uq_cov_validate(matrix(c(4, 6, 6, 9), 2))   # singular but valid
uq_cov_validate(matrix(c(1, 2, 2, 1), 2), action = "report")$valid
#> [1] FALSE
```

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

Invisibly, a list with `valid`, `min_eigenvalue` and `max_asymmetry`
(both of the matrix as supplied) and `issues`.

## Details

The tests do not depend on the units. Symmetry and positive
semidefiniteness are tested on the matrix scaled to a unit diagonal, \\R
= D^{-1} S D^{-1}\\ with \\D\\ the standard deviations: \\\max\|R -
R^T\| \le tol\\ and \\\lambda\_{min}(R) \ge -tol \cdot
\lambda\_{max}(R)\\. A negative variance, or a zero variance with a
non-zero covariance, is invalid.

## Examples

``` r
uq_cov_validate(matrix(c(4, 6, 6, 9), 2))   # singular but valid
uq_cov_validate(matrix(c(1, 2, 2, 1), 2), action = "report")$valid
#> [1] FALSE
```

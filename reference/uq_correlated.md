# Temporal or spatial dependence in low-rank form

Builds an uncertain quantity whose elements are correlated through a
distance kernel, in the structured form \$\$\Sigma \approx L L^T +
\mathrm{diag}(d)\$\$ The kernel is \$\$\rho(r) = \exp(-r/\ell)\\
\text{(exponential)}, \quad \rho(r) = \exp(-r^2/(2\ell^2))\\
\text{(gaussian)}\$\$ where \\r\\ is the distance between elements and
\\\ell\\ the range. The leading eigenvectors carry the dependence. The
diagonal remainder \\d\\ restores each element's variance exactly, so
**marginal uncertainties are exact and only long-range covariance is
approximated**. The approximation is recorded in
`provenance$factorisation` (rank, retained variance fraction and the
largest absolute covariance error). Nothing is adjusted silently.

## Usage

``` r
uq_correlated(
  estimate,
  u,
  positions,
  kernel = c("exponential", "gaussian"),
  range,
  retain = 0.999,
  rank = NULL,
  id = NULL,
  units = NA_character_,
  bounds = c(-Inf, Inf),
  distribution = "normal",
  max_n = 5000L
)
```

## Arguments

- estimate:

  Numeric reference estimates.

- u:

  Standard uncertainty (length one or one per element).

- positions:

  Element positions: a numeric vector (time, or distance along a line)
  or a matrix of coordinates, one row per element.

- kernel:

  `"exponential"` or `"gaussian"`.

- range:

  Correlation range \\\ell\\, in the units of `positions`.

- retain:

  Fraction of total variance to retain in the loadings. Ignored when
  `rank` is given.

- rank:

  Number of leading eigenvectors to keep.

- id, units, bounds, distribution:

  As
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- max_n:

  Largest number of elements accepted.

## Value

A `uq_quantity`.

## Details

The eigendecomposition is dense, so this constructor is limited to
`max_n` elements. For longer records, build the dependence per block (an
event, a hydrological year) and combine the blocks with
[`uq_combine()`](https://jonpayneea.github.io/reach.uq/reference/uq_combine.md),
or use a shared source for the persistent part with
[`uq_shared_source()`](https://jonpayneea.github.io/reach.uq/reference/uq_shared_source.md).

## Examples

``` r
t <- 1:50
x <- uq_correlated(rep(1, 50), u = 0.1, positions = t, range = 10, id = "wind")
x@provenance$factorisation$rank
#> [1] 50
```

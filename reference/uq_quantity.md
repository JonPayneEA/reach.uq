# Construct an uncertain quantity

A quantity is a reference estimate and an uncertainty model. `u` is
required: write `u = 0` to state that a quantity is exact. Omitting it
is an error, because missing evidence is not zero uncertainty.

## Usage

``` r
uq_quantity(
  estimate,
  u,
  id = NULL,
  units = NA_character_,
  correlation = NULL,
  covariance = NULL,
  distribution = c("normal", "lognormal", "uniform", "triangular"),
  bounds = c(-Inf, Inf),
  bias = 0,
  index = NULL,
  method_id = NA_character_,
  method_version = NA_character_,
  applicability = NA_character_,
  provenance = list(),
  limitations = character(),
  tol = 1e-08
)
```

## Arguments

- estimate:

  Numeric reference estimate (vector or scalar).

- u:

  Standard uncertainty: length one or one per element, non-negative. Not
  needed when `covariance` is given.

- id:

  Stable identifier. Generated for the session when `NULL`.

- units:

  Physical units, as text.

- correlation:

  A correlation matrix, or one number for equicorrelation between all
  elements.

- covariance:

  A covariance matrix in squared units. Replaces `u`.

- distribution:

  Marginal distribution used by
  [`uq_sample()`](https://jonpaynea.github.io/reach.uq/reference/uq_sample.md)
  and Monte Carlo propagation: `"normal"`, `"lognormal"`, `"uniform"` or
  `"triangular"`. The mean is `estimate` and the standard deviation is
  the standard uncertainty. Dependence between elements is imposed
  through a Gaussian copula.

- bounds:

  Physical bounds `c(lower, upper)`. For a normal quantity, sampling
  truncates the stated normal distribution by inverse-CDF
  transformation, not by clipping. The sample mean then differs a little
  from `estimate`. That effect is a property of the bounds, not an
  error.

- bias:

  Estimated systematic error, kept apart from the estimate.

- index:

  Optional time or space index, one per element.

- method_id, method_version:

  Method that produced the uncertainty.

- applicability:

  Conditions under which the model applies.

- provenance:

  A list of supporting evidence.

- limitations:

  Known limitations, as text.

- tol:

  Tolerance for covariance validation.

## Value

A `uq_quantity`.

## Details

With only `u`, the elements are independent and each carries standard
uncertainty `u`. Give `correlation` or `covariance` to describe
dependence between elements. Add a source shared with other quantities
with
[`uq_shared_source()`](https://jonpaynea.github.io/reach.uq/reference/uq_shared_source.md).

**Identity.** Quantities that share a source identifier share the
underlying random variable. The `id` of a quantity names its own
independent part. Give explicit, stable `id`s to anything that must keep
its identity across sessions or be matched in another package.

**Covariance validation.** A supplied `correlation` or `covariance` must
be finite, symmetric within `tol`, positive semidefinite within `tol`,
and (for correlation) have a unit diagonal. An invalid matrix is
rejected. Nothing is repaired silently. A valid singular matrix, such as
perfect correlation, is accepted and factorised exactly to its numerical
rank.

**Missing values.** An `NA` estimate gives `NA` standard uncertainty and
propagates as `NA`. It never becomes zero.

## See also

[`uq_shared_source()`](https://jonpaynea.github.io/reach.uq/reference/uq_shared_source.md),
[`uq_from_budget()`](https://jonpaynea.github.io/reach.uq/reference/uq_from_budget.md),
[`uq_standard()`](https://jonpaynea.github.io/reach.uq/reference/uq_standard.md)

## Examples

``` r
x <- uq_quantity(c(10, 20), u = c(2, 3), id = "x")
uq_standard(x)
#> [1] 2 3
# Perfectly correlated elements: the uncertainty of a sum is the sum of the u.
y <- uq_quantity(c(10, 20), u = c(2, 3), correlation = 1, id = "y")
uq_standard(uq_weighted_sum(y, c(1, 1)))
#> [1] 5
```

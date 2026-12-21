# Monte Carlo propagation of uncertainty

Draws \\M\\ coherent realisations of the inputs, evaluates \\y^{(j)} =
f(x^{(j)})\\ and summarises: \$\$\hat{\mu}\_Y = \frac{1}{M}\sum_j
y^{(j)},\qquad \hat{s}\_Y^2 = \frac{1}{M-1}\sum_j (y^{(j)} -
\hat{\mu}\_Y)^2\$\$ Mean and variance are accumulated in a streaming
fashion across batches, so they need no stored samples. Quantile
intervals need the samples (`keep = TRUE`).

## Usage

``` r
uq_monte_carlo(
  x,
  fn,
  n = 10000L,
  seed = NULL,
  batch_size = 1000L,
  vectorised = FALSE,
  args = list(),
  keep = TRUE,
  id = NULL,
  units = NA_character_,
  bias_correct = FALSE
)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md)
  or a list of them (names become `fn` argument names).

- fn:

  Function of the realised inputs. By default it is called once per
  realisation with one vector per input and returns a numeric vector.

- n:

  Number of realisations.

- seed:

  Integer seed. If `NULL` one is drawn and recorded.

- batch_size:

  Realisations per batch. Memory per batch is
  `batch_size * length(input)` doubles.

- vectorised:

  If `TRUE`, `fn` receives, per input, a `batch x length` matrix and
  returns a `batch x m` matrix (or a vector of length `batch`).

- args:

  Fixed extra arguments for `fn`.

- keep:

  Keep every valid sample.

- id, units:

  Identifier and units of the result.

- bias_correct:

  As
  [`uq_sample()`](https://jonpayneea.github.io/reach.uq/reference/uq_sample.md).

## Value

A `uq_result`.

## Details

The input draws follow
[`uq_sample()`](https://jonpayneea.github.io/reach.uq/reference/uq_sample.md):
shared sources are drawn once, from streams keyed by source identifier,
so the same source gives the same draws in separate calls with the same
`seed` and `batch_size`. The realisations depend on
`(seed, batch_size)`, and both are recorded. A realisation whose output
is not finite, or for which `fn` fails, is counted in `n_invalid` and
excluded from the summaries. It is never replaced by zero. An output
element that is missing at the estimates because an input is missing
stays `NA` in every summary, and does not void the other elements.

Monte Carlo propagation does not need a Jacobian, handles nonlinear and
discontinuous \\f\\ (segmented ratings near a boundary), and gives
asymmetric intervals. It does not remove model error: an interval from a
propagation is conditional on the input uncertainty model.

## See also

[`uq_bounds()`](https://jonpayneea.github.io/reach.uq/reference/uq_bounds.md),
[`uq_convergence()`](https://jonpayneea.github.io/reach.uq/reference/uq_convergence.md),
[`uq_summary()`](https://jonpayneea.github.io/reach.uq/reference/uq_summary.md)

## Examples

``` r
h <- uq_quantity(2, u = 0.01, id = "h")
r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 4000, seed = 42)
r@sd   # close to 0.4
#> [1] 0.4070559
```

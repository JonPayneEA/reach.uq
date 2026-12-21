# The result of a stochastic propagation

Returned by
[`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md),
[`uq_bootstrap()`](https://jonpayneea.github.io/reach.uq/reference/uq_bootstrap.md)
and
[`uq_propagate()`](https://jonpayneea.github.io/reach.uq/reference/uq_propagate.md)
with `method = "monte_carlo"`. It is an S7 object with these properties,
read with `@`:

## Details

- `id`, `units`: identifier and units.

- `estimate`: the deterministic output at the input estimates (the
  statistic on the original data, for a bootstrap).

- `mean`, `sd`: Monte Carlo mean and standard deviation, per output
  element. For a bootstrap `sd` is the bootstrap standard error.

- `samples`: the valid realisations (`NULL` when `keep = FALSE`).

- `n_requested`, `n_valid`, `n_invalid`: realisation counts. Invalid
  realisations are excluded from every summary and never replaced by
  zero.

- `batch_means`: mean of each batch, used for convergence assessment.

- `rng`: seed, generator kinds and stream scheme.

- `batch_size`, `method_id`, `inputs`, `limitations`, `notes`.

Summarise with
[`uq_summary()`](https://jonpayneea.github.io/reach.uq/reference/uq_summary.md),
interval with
[`uq_bounds()`](https://jonpayneea.github.io/reach.uq/reference/uq_bounds.md),
assess precision with
[`uq_convergence()`](https://jonpayneea.github.io/reach.uq/reference/uq_convergence.md)
and audit with
[`uq_provenance()`](https://jonpayneea.github.io/reach.uq/reference/uq_provenance.md).

## See also

[`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md),
[`uq_bounds()`](https://jonpayneea.github.io/reach.uq/reference/uq_bounds.md),
[`uq_convergence()`](https://jonpayneea.github.io/reach.uq/reference/uq_convergence.md)

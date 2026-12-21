# Monte Carlo sampling error

Reports the numerical precision a Monte Carlo result actually achieved,
per output element. For approximately independent draws: \$\$SE(\hat\mu)
= \hat{s}/\sqrt{M}, \quad SE(\hat{s}) \approx \hat{s}/\sqrt{2(M-1)},
\quad SE(\hat{p}) \approx \sqrt{\hat{p}(1-\hat{p})/M}\$\$ The standard
error of a quantile is estimated from the spread of that quantile across
the sequential batches (these are independent), as \\s_q/\sqrt{B}\\. The
standard-deviation formula assumes near-normal output and is a guide.
Rare exceedance probabilities need many more samples than central
estimates, and the relative error of \\\hat{p}\\ is
\\\sqrt{(1-p)/(pM)}\\.

## Usage

``` r
uq_convergence(
  x,
  probs = c(0.05, 0.5, 0.95),
  threshold = NULL,
  tol = 0.01,
  elements = NULL
)
```

## Arguments

- x:

  A `uq_result`.

- probs:

  Quantile probabilities.

- threshold:

  Optional threshold; the exceedance probability \\P(Y \>
  \text{threshold})\\ is estimated and reported with its error.

- tol:

  Relative tolerance on `se_mean / sd` for the `converged` flag.

- elements:

  Output elements to report (default: the first 20).

## Value

A data frame, one row per element.

## Examples

``` r
h <- uq_quantity(2, u = 0.01, id = "h")
r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 4000, seed = 1, batch_size = 500)
uq_convergence(r, threshold = 40.5)
#>   element n_valid     mean        sd     se_mean       se_sd converged       q5
#> 1       1    4000 39.99672 0.3974388 0.006284059 0.004444056     FALSE 39.35444
#>        se_q5     q50      se_q50      q95      se_q95 p_exceed se_p_exceed
#> 1 0.01611948 39.9939 0.009085799 40.64583 0.007597159  0.10025 0.004748682
#>   rel_se_p_exceed
#> 1       0.0473684
```

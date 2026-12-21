# Using reach.uq from the flode packages

> **In plain English.** This is a design note, not a finished feature.
> It sets out which package should own which job when `reach.uq` is
> wired into the wider flode and reach tools, and what has and has not
> been tested. Treat it as a plan.

## Division of responsibility

| Concern                                                      | Owner       |
|--------------------------------------------------------------|-------------|
| Rating curve, segments, applicability, extrapolation support | reach.rate  |
| Event detection, calibration, flood frequency                | reach.hydro |
| Observation storage and station metadata                     | reach.io    |
| Uncertainty representation, propagation, sampling            | reach.uq    |

`reach.uq` does not import `reach.rate`, `reach.hydro` or `reach.io`. A
domain package passes its function in as a closure. That keeps the
dependency graph acyclic and the physical relationship in one place.

## The adapter pattern

A domain package needs three things from its own code:

1.  a function of the estimates, vectorised over the series;
2.  optionally the partial derivatives;
3.  the estimates and covariance of its parameters.

``` r

# What a domain package would do internally (illustrative)
rating_predict_uq <- function(fn, jac, stage_uq, params_uq) {
  uq_propagate(c(list(h = stage_uq), params_uq), fn, jacobian = jac,
               units = "m3/s", id = paste0("Q[", stage_uq@id, "]"))
}
```

Parameter covariance from a fit enters through the `covariance`
argument, so a correlated parameter set is one joint quantity, and the
same parameters used in a second event remain the same source:

``` r

theta_cov <- matrix(c(0.04, -0.002, -0.002, 0.0009), 2)   # illustrative
theta <- uq_quantity(c(10, 1.6), covariance = theta_cov, id = "rating_params")
fn <- function(h, theta) theta[1] * h^theta[2]
```

Because `fn` receives the whole parameter vector, use
`structure = "general"` when an output depends on several elements of an
input vector:

``` r

h <- uq_quantity(c(1.5, 2.5), u = 0.01, id = "stage")
Q <- uq_propagate(list(h = h, theta = theta),
                  function(h, theta) theta[1] * h^theta[2],
                  structure = "general", units = "m3/s")
uq_standard(Q)
#> [1] 0.4275993 1.2481371
```

## Persistence

Do not serialise S7 objects directly. Store the normalised tables, with
shared source definitions held once, apart from the observations:

``` r

names(uq_to_tables(Q))
#> [1] "observations" "sources"      "loadings"     "independent"  "limitations" 
#> [6] "marginal"     "meta"
```

`reach.io` owns the observation store. The original observations are
never overwritten. The uncertainty assessment, the measurement model and
any generated realisation are separate records.

## What `reach.uq` does not claim

- It does not verify or reproduce any UKCEH method. Those methods are
  listed in the methodology register as blocked pending source and
  licensing.
- A flood-frequency interval built from rating uncertainty alone is not
  total flood-frequency uncertainty.
- A propagated interval is conditional on the input uncertainty model.

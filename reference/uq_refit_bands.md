# Bands for a refitted curve, by resampling and shared error

Each draw optionally resamples the rows of `data` with replacement,
optionally multiplies the observations of every group by one shared
factor, refits with `refit`, and evaluates the curve with `predict`. The
bands are the `level` quantile interval and median of the draws at each
point.

## Usage

``` r
uq_refit_bands(
  data,
  refit,
  predict,
  n_draws = 500L,
  level = 0.95,
  resample = TRUE,
  shared = NULL,
  max_lost = 0.2,
  seed = NULL
)
```

## Arguments

- data:

  A data frame. Rows are the resampling unit. It is converted to a plain
  `data.frame`, so `refit` and `scale` receive one.

- refit:

  A function of a data frame returning a fit, or a character string
  stating why it could not be fitted.

- predict:

  A function of a fit returning the curve as a numeric vector. Every
  call must return the same length.

- n_draws:

  Number of draws, at least 1.

- level:

  Interval width, in (0, 1).

- resample:

  Resample the rows with replacement.

- shared:

  `NULL`, or a list with `u` (a standard uncertainty per group),
  `groups` (an integer group index per row of `data`), `scale` (a
  function `function(data, k)` returning the data with each row's
  observation multiplied by `k`), and optionally `exact_scaling` and
  `base` (see Details).

- max_lost:

  Largest tolerated share of failed draws.

- seed:

  Integer or `NULL`. With a seed the draws are reproducible and the
  caller's random state is left as it was. With `NULL` the draws come
  from the caller's own stream, so an earlier
  [`set.seed()`](https://rdrr.io/r/base/Random.html) governs them.

## Value

A list: `lower`, `median`, `upper` (the bands), `n_draws`, `n_lost`,
`withheld` (when `TRUE` the bands are `NULL`) and `seed`.

## Details

Resampling carries random scatter into the band: the scatter of the data
about the curve. It cannot see an error that every observation in a
group shares, such as a meter reading high or low for all of its
gaugings, because that error leaves no scatter. `shared` states it. For
group \\g\\ with relative standard uncertainty \\u_g\\, each draw
multiplies the observations of the group by \\\exp(e_g)\\, \\e_g \sim
N(0, u_g^2)\\. Groups are independent of one another, and the shared
error is independent of the resampling.

When there is one group and the fit scales exactly with a multiplier on
the observations (`shared$exact_scaling`), the curve of a shared-only
draw is `shared$base * exp(e)` and no refit runs. The caller asserts
that property.

Draws that `refit` cannot fit (it returns a character string) are
counted. If more than `max_lost` of them fail the bands are withheld,
because the survivors lean towards easy data. The function reports this
and does not warn: the caller words the message.

## See also

[`uq_bootstrap()`](https://jonpayneea.github.io/reach.uq/reference/uq_bootstrap.md),
[`uq_range_variants()`](https://jonpayneea.github.io/reach.uq/reference/uq_range_variants.md)

## Examples

``` r
set.seed(1)
x <- runif(30, 1, 5)
d <- data.frame(x = x, y = 2 * x^1.5 * exp(rnorm(30, sd = 0.05)))
refit <- function(g) lm(log(y) ~ log(x), g)
predict_at <- function(f) exp(predict(f, data.frame(x = c(1.5, 3, 4.5))))
b <- uq_refit_bands(d, refit, predict_at, n_draws = 200, seed = 2)
rbind(b$lower, b$median, b$upper)
#>          [,1]     [,2]     [,3]
#> [1,] 3.619331 10.27877 18.68434
#> [2,] 3.701131 10.42863 19.15802
#> [3,] 3.770569 10.56789 19.51223
```

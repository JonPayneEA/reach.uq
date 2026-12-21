# Bootstrap uncertainty of a statistic

For a statistic \\T\\ evaluated on \\B\\ resamples, \$\$SE\_{boot} =
\sqrt{\frac{1}{B-1}\sum_b (T^{\*(b)} - \overline{T^\*})^2}\$\$ Ordinary
independent resampling is wrong for serially dependent data. The
resampling unit must match the dependence, and there is no default:
`"iid"` (single observations), `"group"` (whole storm events,
hydrological years, rating periods or spatial groups) or
`"moving_block"` (overlapping temporal blocks of `block_length`).

## Usage

``` r
uq_bootstrap(
  x,
  statistic,
  type = c("iid", "group", "moving_block"),
  B = 1000L,
  groups = NULL,
  block_length = NULL,
  seed = NULL,
  id = NULL,
  units = NA_character_
)
```

## Arguments

- x:

  A vector, or a data frame (rows are resampled).

- statistic:

  A function of the resampled data returning a numeric vector.

- type:

  `"iid"`, `"group"` or `"moving_block"`.

- B:

  Number of resamples.

- groups:

  For `"group"`, a vector with one label per observation.

- block_length:

  For `"moving_block"`, the block length.

- seed:

  Integer seed. If `NULL` one is drawn and recorded.

- id, units:

  Identifier and units of the result.

## Value

A `uq_result`. `estimate` is the statistic on the original data, `mean`
and `sd` come from the resamples (`sd` is \\SE\_{boot}\\), and
`notes$bias` is the bootstrap bias estimate.

## Details

The percentile interval returned by
[`uq_bounds()`](https://jonpayneea.github.io/reach.uq/reference/uq_bounds.md)
is a bootstrap *quantile interval*. Whether it is a confidence interval
depends on the bias and skewness of \\T^\*\\, and it is not labelled as
one.

## Examples

``` r
set.seed(1)
x <- rnorm(60)
r <- uq_bootstrap(x, mean, type = "iid", B = 500, seed = 3)
c(boot = r@sd, analytic = sd(x) / sqrt(60))
#>      boot  analytic 
#> 0.1029371 0.1104018 
```

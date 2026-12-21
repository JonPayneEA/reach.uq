# Type A evaluation from repeated observations

For independent, identically distributed observations \$\$s^2 =
\frac{1}{n-1}\sum_i (x_i - \bar{x})^2, \qquad u(\bar{x}) =
s/\sqrt{n}\$\$ Serial correlation invalidates \\s/\sqrt{n}\\. The
function tests the lag-1 autocorrelation against \\2/\sqrt{n}\\ and
warns when it is exceeded. It also returns an effective sample size
\\n\_{eff} = n(1-r_1)/(1+r_1)\\ (valid for AR(1) behaviour) as a guide,
never as a substitute for a model of the dependence.

## Usage

``` r
uq_type_a(x)
```

## Arguments

- x:

  Numeric observations. `NA` values are removed and counted.

## Value

A list: `mean`, `sd`, `n`, `u_mean`, `df`, `lag1`, `n_eff`, `n_missing`.

## Examples

``` r
uq_type_a(c(10.1, 9.9, 10.2, 10.0, 9.8))
#> $mean
#> [1] 10
#> 
#> $sd
#> [1] 0.1581139
#> 
#> $n
#> [1] 5
#> 
#> $u_mean
#> [1] 0.07071068
#> 
#> $df
#> [1] 4
#> 
#> $lag1
#> [1] -0.3779645
#> 
#> $n_eff
#> [1] 11.07625
#> 
#> $n_missing
#> [1] 0
#> 
```

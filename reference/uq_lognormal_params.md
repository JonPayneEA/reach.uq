# Lognormal parameters, with the central tendency stated

A lognormal distribution has a mean, a median and a geometric mean, and
the mean differs from the other two. Exactly one of `mean`, `median` and
`gm` must be given, and `cv` or `sdlog` fixes the spread. For arithmetic
mean \\m\\ and coefficient of variation \\c\\: \$\$\sigma^2\_{\log} =
\log(1 + c^2), \qquad \mu\_{\log} = \log(m) - \sigma^2\_{\log}/2\$\$ The
median and the geometric mean are the same quantity,
\\e^{\mu\_{\log}}\\. `gm` is accepted as a separate name so the source's
wording is retained.

## Usage

``` r
uq_lognormal_params(
  mean = NULL,
  median = NULL,
  gm = NULL,
  cv = NULL,
  sdlog = NULL
)
```

## Arguments

- mean:

  Arithmetic mean (\> 0).

- median:

  Median (\> 0).

- gm:

  Geometric mean (\> 0). Equal to the median.

- cv:

  Coefficient of variation \\\sigma/\mu\\ of the variable itself.

- sdlog:

  Standard deviation of the logarithm.

## Value

A list: `meanlog`, `sdlog`, `mean`, `median`, `cv`.

## Examples

``` r
uq_lognormal_params(mean = 100, cv = 0.2)
#> $meanlog
#> [1] 4.58556
#> 
#> $sdlog
#> [1] 0.1980422
#> 
#> $mean
#> [1] 100
#> 
#> $median
#> [1] 98.05807
#> 
#> $cv
#> [1] 0.2
#> 
```

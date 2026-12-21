# User guide and mathematics

> **In plain English.** Every measurement is a best guess with a margin
> of doubt. This package keeps the guess and the doubt together and does
> the sums for you. Its one clever idea is to give each source of doubt
> a name. Two readings that share a source, such as the same instrument
> zero, are then known to err together, and the package will not let
> that knowledge be lost when you add, divide or integrate them. The
> guide takes each step in turn, with the equation and the code.

This guide shows how to build an uncertain quantity, combine it,
propagate it through a function and read the result. Each step gives the
equation and code that runs when the guide is built.

## 1. Install and check

``` r

install.packages(c("S7", "cli", "testthat", "devtools"))
devtools::install("path/to/reach.uq")
Sys.setenv(NOT_CRAN = "true")   # also runs the scale tests
devtools::test()
```

The package needs R 4.1.0 or later and imports S7, cli, stats and utils
only.

## 2. The idea

An uncertain quantity is an estimate plus loadings on **named,
independent** standard normal sources.

\\x_i = \hat{x}\_i + \sum_k L\_{ik} z_k + a_i e_i\\

- \\\hat{x}\_i\\ is the best estimate.
- \\z_k\\ is a named source. The same name is the same random variable
  wherever it appears.
- \\a_i e_i\\ is noise that is independent for each element.

The covariance is never stored as an \\n \times n\\ matrix.

\\\Sigma = L L^\top + \mathrm{diag}(a^2), \qquad \mathrm{Var}(x_i) =
\sum_k L\_{ik}^2 + a_i^2\\

Quantities that share a source name stay dependent through every later
operation. A shared error cancels in a difference and adds coherently in
a sum.

## 3. Build a quantity

You must state `u`. Omitting it is an error. Write `u = 0` for an exact
quantity. A missing estimate gives a missing variance, never zero.

``` r

x <- uq_quantity(10, u = 2, id = "x")
y <- uq_quantity(20, u = 3, id = "y")
```

### Type B: from a stated limit

An accuracy limit is not a standard deviation, so the distribution must
be stated.

\\u\_{\mathrm{rect}} = \frac{a}{\sqrt{3}}, \qquad u\_{\mathrm{tri}} =
\frac{a}{\sqrt{6}}, \qquad u\_{\mathrm{normal}} = \frac{a}{k}\\

``` r

uq_type_b(0.01, "rectangular")
#> [1] 0.005773503
uq_type_b(0.01, "normal", k = 2)
#> [1] 0.005
```

### Type A: from repeated readings

\\u = \frac{s}{\sqrt{n}}, \qquad s^2 =
\frac{1}{n-1}\sum\_{i=1}^{n}(x_i - \bar{x})^2\\

The package warns when readings are autocorrelated, because \\n\\ then
overstates the information.

## 4. Combine and cancel

\\\mathrm{Var}(a \pm b) = u_a^2 + u_b^2 \pm 2\rho\\ u_a u_b\\

``` r

uq_standard(uq_sum(x, y))
#> [1] 3.605551
uq_standard(uq_difference(x, x))
#> [1] 0
uq_standard(uq_difference(x, uq_quantity(10, u = 2, id = "x_other")))
#> [1] 2.828427
```

With \\u_a = 2\\ and \\u_b = 3\\: independent gives \\\sqrt{13}\\,
\\\rho = 1\\ gives a sum of 5 and a difference of 1.

``` r

y1 <- uq_correlate(x, y, rho = 1)
c(sum = uq_standard(uq_sum(x, y1)), difference = uq_standard(uq_difference(x, y1)))
#>        sum difference 
#>          5          1
```

### Persistent error against noise

One hundred independent readings of \\u = 1\\ sum to \\u = 10\\. One
shared error of \\u = 1\\ sums to \\u = 100\\.

\\u\_{\mathrm{indep}} = \sqrt{n}\\u, \qquad u\_{\mathrm{shared}} =
n\\u\\

``` r

independent <- uq_quantity(rep(1, 100), u = 1, id = "noise")
systematic  <- uq_shared_source(uq_quantity(rep(1, 100), u = 0, id = "none"), "bias", u = 1)
c(independent = uq_standard(uq_weighted_sum(independent, rep(1, 100))),
  systematic  = uq_standard(uq_weighted_sum(systematic,  rep(1, 100))))
#> independent  systematic 
#>          10         100
```

### Products and ratios

\\\mathrm{Var}(ab) \approx b^2 u_a^2 + a^2 u_b^2 + 2ab\\\rho\\ u_a u_b\\

\\\mathrm{Var}\\\left(\frac{a}{b}\right) \approx \frac{u_a^2}{b^2} +
\frac{a^2 u_b^2}{b^4} - \frac{2a\\\rho\\ u_a u_b}{b^3}\\

[`uq_ratio()`](https://jonpayneea.github.io/reach.uq/reference/uq_arithmetic.md)
warns when the denominator lies within `denominator_k` standard
uncertainties of zero. First-order results fail there. Use Monte Carlo.

## 5. Non-linear functions

First order about the estimate, with Jacobian \\J = \partial f /
\partial x\\ at \\\hat{x}\\:

\\\hat{y} = f(\hat{x}), \qquad L_y = J L, \qquad u_y^2 = J \Sigma
J^\top\\

``` r

h <- uq_quantity(2, u = 0.01, id = "h")
q <- uq_propagate(h, function(h) 10 * h^2)
uq_standard(q)
#> [1] 0.4
```

For \\Q = c h^2\\ the result is \\u_Q = 2 c h\\ u_h = 2 \times 10 \times
2 \times 0.01 = 0.4\\. The Jacobian is analytical when supplied,
otherwise numerical. A step that does not converge raises
`uq_warning_convergence`. The result is Gaussian-linearised.

## 6. Monte Carlo

``` r

r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 5000, seed = 42)
r
#> <uq_result> mc009  method: monte_carlo  outputs: 1
#>   realisations: 5000 requested, 5000 valid, 0 invalid
#>   mean: 39.995
#>   sd:   0.40572
#>   seed: 42  batch size: 1000  samples kept: yes
uq_bounds(r, level = 0.9)
#> <uq_interval> quantile  n = 1  [units not set]
#>   lower: 39.321
#>   upper: 40.675
#>   level: 0.9   k: -
#>   basis: central quantile interval of 5000 realisations (type 7 quantiles); interpretation not asserted beyond the sampling model
```

Each source draws from its own stream, keyed by seed, source name and
batch. The same source gives the same draws in separate calls. The
caller’s random state is restored. Non-finite realisations are counted
and excluded.

\\\bar{y} = \frac{1}{N}\sum\_{j=1}^{N} y_j, \qquad \mathrm{se}(\bar{y})
= \frac{s_y}{\sqrt{N}}\\

Marginals other than normal use a Gaussian copula: a score \\z\\ maps to
\\F^{-1}(\Phi(z))\\. Use
[`uq_convergence()`](https://jonpayneea.github.io/reach.uq/reference/uq_convergence.md)
to check that \\N\\ is large enough.

## 7. Time series

Volume is a linear map of a flow series, so shared sources add
coherently.

\\V = \sum_j q_j \Delta t_j \\\\(\text{rectangular}), \qquad V = \sum_j
\frac{q_j + q\_{j+1}}{2}\\\Delta t_j \\\\(\text{trapezoid})\\

A ten-year, 15-minute series integrates in about 2 seconds
(`validation/benchmark_results.md`). A dense covariance for it would
need about 984 GB.

For errors correlated in time or space,
[`uq_correlated()`](https://jonpayneea.github.io/reach.uq/reference/uq_correlated.md)
uses

\\R\_{ij} = \exp\\\left(-\frac{d\_{ij}}{\ell}\right) \\\text{or}\\
\exp\\\left(-\frac{d\_{ij}^2}{\ell^2}\right), \qquad \Sigma = u^2 R\\

It keeps the leading eigencomponents and puts the discarded variance on
the diagonal, so marginal variances stay exact. It refuses more than
5000 elements by default.

## 8. Rating residuals

Discard pairs with a missing or non-positive member, then count \\n\\.

\\r_i = \ln g_i - \ln f_i\\

\\s_e = \sqrt{\frac{\sum (r_i - \bar{r})^2}{n-1}} \\\\(p = 0), \qquad
s_e = \sqrt{\frac{\sum r_i^2}{n-p}} \\\\(p \> 0)\\

\\F = e^{s_e}, \qquad \mathrm{CV} = \sqrt{e^{s_e^2} - 1}\\

\\F\\ is a multiplicative factor. CV is a coefficient of variation. They
differ.

``` r

set.seed(1)
rated  <- seq(5, 50, length.out = 30)
gauged <- rated * exp(rnorm(30, sd = 0.08))
uq_log_residual_statistics(gauged, rated, n_params = 2)
#> <uq_log_residuals> n = 30 (0 missing, 0 non-positive removed)
#>   mean log bias: 0.006597   s_e: 0.07555 (divisor 28, centred on fitted)
#>   F = exp(s_e): 1.078   CV = sqrt(exp(s_e^2) - 1): 0.07566
```

These follow the supplied equations. They have not been compared with
UKCEH output.

## 9. Intervals

\\\hat{y} \pm k\\u_y\\

``` r

uq_expanded(uq_quantity(10, u = 0.5, id = "z"), k = 2)
#> <uq_interval> expanded_uncertainty  n = 1  [units not set]
#>   lower: 9
#>   upper: 11
#>   level: not asserted   k: 2
#>   basis: k * u with k = 2; coverage not asserted
```

An interval carries its type. Coverage stays `NA` unless you claim one
and state the assumption. \\k = 2\\ is about 95 per cent only for a
normal quantity with ample degrees of freedom.

## 10. Which tool

| Situation | Use |
|----|----|
| Sums, differences, integrals | `uq_sum`, `uq_difference`, `uq_weighted_sum`, `uq_integrate` |
| Smooth function, small relative uncertainty | `uq_propagate` |
| Near a kink, a segment boundary or zero | `uq_monte_carlo` |
| Skewed or bounded inputs | `uq_monte_carlo` with a stated marginal |
| Errors correlated in time or space | `uq_correlated` |
| Resampling data | `uq_bootstrap` (type required) |

## 11. Rules

1.  State `u`, the Type B distribution, the bootstrap type and the
    interval kind. None has a default.
2.  Never reuse an `id` for different series. Use `gauge_id` in
    `uq_stage` and `share_id` in `uq_from_budget` to share on purpose.
3.  A source id ending in `::` followed by digits is reserved.
4.  The package never repairs a covariance matrix.
    [`uq_cov_validate()`](https://jonpayneea.github.io/reach.uq/reference/uq_cov_validate.md)
    reports.
5.  The package ships no instrument, datum or undercatch values. Every
    magnitude is yours to justify.

## 12. Status

UKCEH methods are blocked: no source was supplied. Integration with
reach.rate is not verified. First-order results are Gaussian and
linearised. See `documentation/scientific_limitations.md`.

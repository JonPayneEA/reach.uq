# Add a shared uncertainty source to a quantity

Adds a systematic component that is the same random variable wherever
the same `source_id` appears. For example a gauge-zero error:
\$\$h^\*\_t = h_t + \delta + \epsilon_t,\quad \mathrm{Cov}(h^\*\_i,
h^\*\_j) = u\_\delta^2 \\ (i \ne j)\$\$ Two quantities given the same
`source_id` are perfectly correlated through it, and the correlation
survives every later combination. A shared source does not diminish as
elements accumulate: summing \\N\\ elements with one shared additive
error gives \\u = N u\_\delta\\, against \\\sqrt{N} u\\ for independent
errors.

## Usage

``` r
uq_shared_source(x, source_id, u, groups = NULL, relative = FALSE)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- source_id:

  Identifier of the shared source. Must not end in `::<digits>`.

- u:

  Standard uncertainty of the shared source, in the units of `x` (or a
  fraction when `relative = TRUE`). Length one or one per element.

- groups:

  Optional vector, one per element. Elements in the same group share one
  draw. Different groups are independent draws, for example one datum
  error per rating applicability period.

- relative:

  Scale the amplitude by `abs(estimate)`.

## Value

A `uq_quantity` with the source added.

## Details

The amplitude is the same `u` for every element it covers. With
`relative = TRUE` it is `u * abs(estimate)`, a proportional error such
as a persistent undercatch fraction.

## Examples

``` r
h <- uq_quantity(c(1.2, 1.4, 1.9), u = 0.002, id = "stage")
h <- uq_shared_source(h, "gauge_zero", u = 0.005)
round(uq_covariance(h), 6)
#>         [,1]    [,2]    [,3]
#> [1,] 2.9e-05 2.5e-05 2.5e-05
#> [2,] 2.5e-05 2.9e-05 2.5e-05
#> [3,] 2.5e-05 2.5e-05 2.9e-05
```

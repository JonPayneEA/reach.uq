# Undercatch correction with uncertainty

If the undercatch fraction \\c\\ is defined relative to the true
rainfall, \$\$P\_{obs} = (1 - c) P\_{true} \quad\Rightarrow\quad
P\_{true} = \frac{P\_{obs}}{1-c}\$\$ \$\$\frac{\partial
P\_{true}}{\partial P\_{obs}} = \frac{1}{1-c}, \qquad \frac{\partial
P\_{true}}{\partial c} = \frac{P\_{obs}}{(1-c)^2}\$\$ The direction and
meaning of \\c\\ must match its source. A fraction defined relative to
the *observed* rainfall has a different correction and must not be
passed here.

## Usage

``` r
uq_rainfall_undercatch(p_obs, c, u_c, c_id = NULL, id = NULL)
```

## Arguments

- p_obs:

  Observed rainfall, a
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).

- c:

  Undercatch fraction in \[0, 1).

- u_c:

  Standard uncertainty of `c`. Required.

- c_id:

  Identifier of the undercatch source.

- id:

  Identifier of the result.

## Value

A `uq_quantity` of true rainfall.

## Details

The undercatch fraction is one source for the gauge: it is the same
random variable at every timestep, so its effect on an accumulation is
proportional to the total, not to the square root of the count. Pass the
same `c_id` for every series corrected with the same fraction.

Rainfall cannot be negative. The corrected quantity has lower bound
zero, and
[`uq_sample()`](https://jonpayneea.github.io/reach.uq/reference/uq_sample.md)
truncates by inverse-CDF transformation, not by clipping.

## Examples

``` r
p <- uq_quantity(c(0, 2, 5), u = 0.1, units = "mm", id = "gauge1")
uq_standard(uq_rainfall_undercatch(p, c = 0.08, u_c = 0.02))
#> [1] 0.1086957 0.1185249 0.1605415
```

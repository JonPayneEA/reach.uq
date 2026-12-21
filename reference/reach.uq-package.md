# reach.uq: uncertainty quantification for the flode ecosystem

The domain packages define physical and statistical relationships.
`reach.uq` represents uncertainty and propagates it through those
relationships. Application packages interpret the result.

## Details

The central object is the
[`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md).
It holds a reference estimate and its uncertainty as loadings on named,
mutually independent standard-normal sources:

\$\$x_i = \hat{x}\_i + \sum_k L\_{ik}\\ z_k + a_i\\ e_i\$\$

where \\z_k\\ are sources shared across elements and across quantities
(matched by source identifier), and \\a_i e_i\\ is an element-specific
independent part. The covariance is \\LL^T + \mathrm{diag}(a^2)\\. It is
never stored densely, so a ten-year 15-minute record needs memory in
proportion to its length, not its square.

Two uncertain quantities that use the same source identifier are
perfectly correlated through that source. Subtracting a quantity from
itself therefore gives exactly zero uncertainty.

## See also

Useful links:

- <https://github.com/JonPayneEA/reach.uq>

- Report bugs at <https://github.com/JonPayneEA/reach.uq/issues>

## Author

**Maintainer**: Forecasting and Warning Team
<forecasting@environment-agency.gov.uk> \[copyright holder\]

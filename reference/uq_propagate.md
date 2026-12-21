# Propagate uncertainty through a function

For \\y = f(x)\\ the first-order approximation is \$\$\Sigma_y \approx J
\Sigma_x J^T, \qquad J\_{ij} = \partial f_i / \partial x_j\$\$ It is
exact for linear \\f\\ and an approximation otherwise. For a scalar
output, \$\$u_y^2 = \sum_i c_i^2 u_i^2 + 2\sum\_{i\<j} c_i c_j
\mathrm{Cov}(X_i, X_j), \quad c_i = \partial f/\partial x_i\$\$

## Usage

``` r
uq_propagate(
  x,
  fn,
  jacobian = NULL,
  method = c("first_order", "monte_carlo"),
  structure = c("elementwise", "general"),
  args = list(),
  step = 1e-06,
  scheme = c("central", "forward", "backward"),
  convergence_tol = 1e-04,
  id = NULL,
  units = NA_character_,
  bounds = c(-Inf, Inf),
  distribution = "normal",
  ...
)
```

## Arguments

- x:

  A
  [`uq_quantity()`](https://jonpayneea.github.io/reach.uq/reference/uq_quantity.md),
  or a list of them. A list's names are the argument names passed to
  `fn`. Unnamed inputs are passed by position.

- fn:

  A function of the estimates, returning a numeric vector.

- jacobian:

  `NULL`, or a function of the same arguments as `fn`.

- method:

  `"first_order"` or `"monte_carlo"`.

- structure:

  `"elementwise"` or `"general"`.

- args:

  A list of fixed, non-uncertain extra arguments for `fn`.

- step:

  Relative step for numerical differentiation.

- scheme:

  `"central"`, `"forward"` or `"backward"`.

- convergence_tol:

  Tolerance of the step-halving check. `NULL` skips it.

- id, units:

  Identifier and units of the result.

- bounds:

  Physical bounds of the output, `c(lower, upper)`.

- distribution:

  Marginal distribution recorded for the output.

- ...:

  For `"monte_carlo"`, passed to
  [`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md).

## Value

For `"first_order"`, a `uq_quantity` with `method_id = "first_order"`.
The output is a Gaussian linearisation. For `"monte_carlo"`, a
`uq_result`.

## Details

The function belongs to the domain package; the propagation belongs
here. Pass it as a closure. Inputs that share a source stay correlated
in the output, and the output carries those sources forward, so it can
be combined further without losing dependence.

**Structure.** In `"elementwise"` mode (the default), `fn` is vectorised
and output element \\i\\ depends only on element \\i\\ of each input,
with length-one inputs recycled. This is the case for a rating curve
applied to a series with scalar rating parameters, and it costs two
evaluations of `fn` per input however long the series is. In `"general"`
mode, any output element may depend on any input element, and the
Jacobian is formed column by column.

**Jacobian.** Give `jacobian` (analytical or user-supplied) or leave it
`NULL` for numerical differentiation. In elementwise mode `jacobian`
takes the same arguments as `fn` and returns a list with one vector of
partial derivatives per input (length one or the output length). In
general mode it returns an `m x N` matrix over the stacked inputs.
Numerical differentiation uses a step `step * max(|estimate|, u)` per
element, central differences by default, and switches to a one-sided
difference where a physical bound forbids a perturbation. It repeats the
calculation at half the step and warns when the two disagree by more
than `convergence_tol`. Non-finite evaluations give `NA` derivatives,
with a warning, and never zeros.

**Method.** `"monte_carlo"` hands over to
[`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md).

## See also

[`uq_monte_carlo()`](https://jonpayneea.github.io/reach.uq/reference/uq_monte_carlo.md),
[`uq_components()`](https://jonpayneea.github.io/reach.uq/reference/uq_components.md)

## Examples

``` r
# Test case: Q = 10 h^2 at h = 2 m, u(h) = 0.01 m  ->  u(Q) = 0.4.
h <- uq_quantity(2, u = 0.01, units = "m", id = "h")
Q <- uq_propagate(h, function(h) 10 * h^2, jacobian = function(h) list(20 * h))
uq_standard(Q)
#> [1] 0.4

# Power-law rating with a scalar parameter set shared by a whole series.
h <- uq_quantity(c(1.5, 2, 2.5), u = 0.01, id = "stage")
C <- uq_quantity(10, u = 0.2, id = "C")
b <- uq_quantity(1.6, u = 0.03, id = "b")
Q <- uq_propagate(list(h = h, C = C, b = b), function(h, C, b) C * h^b)
uq_standard(Q)
#> [1] 0.4921410 0.9076132 1.4985687
```

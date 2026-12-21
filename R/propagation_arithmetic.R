# ============================================================ #
# Tool:         propagation_arithmetic
# Description:  Sum, difference, product, ratio, water balance, standardised
#               diagnostic. First-order, source-preserving.
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

.pair <- function(x, y) {
  if (!.is_q(x) || !.is_q(y)) .abort("Both operands must be uq_quantity objects.", "uq_error_input")
  invisible(NULL)
}

#' Sum, difference, product and ratio of uncertain quantities
#'
#' Because quantities carry named sources, the covariance term is not an extra
#' argument. It is already present wherever the operands share a source.
#'
#' \deqn{Z = X + Y:\ u_Z^2 = u_X^2 + u_Y^2 + 2\,\mathrm{Cov}(X, Y)}
#' \deqn{Z = X - Y:\ u_Z^2 = u_X^2 + u_Y^2 - 2\,\mathrm{Cov}(X, Y)}
#' \deqn{Z = XY:\ u_Z^2 \approx Y^2 u_X^2 + X^2 u_Y^2 + 2XY\,\mathrm{Cov}(X, Y)}
#' \deqn{Z = X/Y:\ u_Z^2 \approx \frac{u_X^2}{Y^2} + \frac{X^2 u_Y^2}{Y^4} - \frac{2X}{Y^3}\mathrm{Cov}(X, Y)}
#'
#' Sum and difference are exact for the linear model. Product and ratio are
#' first-order approximations, poor when the relative uncertainty of an operand
#' is large. For the ratio, `uq_ratio()` warns when the denominator lies within
#' `denominator_k` standard uncertainties of zero, where the first-order
#' approximation fails and the ratio distribution has heavy tails. Use Monte
#' Carlo propagation ([uq_monte_carlo()]) there.
#'
#' Operands must have equal length, or one of them length one. Units must agree
#' for sum and difference. The units of a product or ratio are composed from the
#' operand units as text.
#'
#' @param ... For `uq_sum()`, two or more [uq_quantity()] objects.
#' @param x,y [uq_quantity()] operands.
#' @param id Identifier of the result.
#' @param denominator_k Warn when `abs(y) <= denominator_k * u(y)`.
#' @return A `uq_quantity`.
#' @name uq_arithmetic
#' @examples
#' x <- uq_quantity(10, u = 2, id = "x")
#' y <- uq_quantity(20, u = 3, id = "y")
#' uq_standard(uq_sum(x, y))        # sqrt(13)
#' uq_standard(uq_difference(x, x)) # 0: the same source cancels
NULL

#' @rdname uq_arithmetic
#' @export
uq_sum <- function(..., id = NULL) {
  qs <- list(...)
  if (length(qs) < 2L || !all(vapply(qs, .is_q, logical(1)))) {
    .abort("{.fn uq_sum} needs at least two uq_quantity operands.", "uq_error_input")
  }
  .lincomb(qs, rep(list(1), length(qs)), id = if (is.null(id)) .auto_id("sum") else id,
           units = .pick_units(qs), method_id = "sum")
}

#' @rdname uq_arithmetic
#' @export
uq_difference <- function(x, y, id = NULL) {
  .pair(x, y)
  .lincomb(list(x, y), list(1, -1), id = if (is.null(id)) .auto_id("diff") else id,
           units = .pick_units(list(x, y)), method_id = "difference")
}

.compose_units <- function(a, b, op) {
  if (is.na(a) && is.na(b)) return(NA_character_)
  a <- if (is.na(a)) "1" else a
  b <- if (is.na(b)) "1" else b
  if (op == "*") paste0(a, " ", b) else paste0(a, " / ", b)
}

#' @rdname uq_arithmetic
#' @export
uq_product <- function(x, y, id = NULL) {
  .pair(x, y)
  n <- max(length(x@estimate), length(y@estimate))
  .lincomb(list(x, y), list(rep_len(y@estimate, n), rep_len(x@estimate, n)),
           id = if (is.null(id)) .auto_id("prod") else id,
           units = .compose_units(x@units, y@units, "*"),
           estimate = rep_len(x@estimate, n) * rep_len(y@estimate, n), method_id = "product_first_order")
}

#' @rdname uq_arithmetic
#' @export
uq_ratio <- function(x, y, id = NULL, denominator_k = 3) {
  .pair(x, y)
  n <- max(length(x@estimate), length(y@estimate))
  yy <- rep_len(y@estimate, n)
  uy <- rep_len(sqrt(.variance(y)), n)
  if (any(yy == 0, na.rm = TRUE)) .abort("The denominator is exactly zero.", "uq_error_input")
  if (any(abs(yy) <= denominator_k * uy, na.rm = TRUE)) {
    .warn(c("The denominator lies within {denominator_k} standard uncertainties of zero.",
            i = "First-order propagation fails here. Use {.fn uq_monte_carlo}."),
          "uq_warning_denominator")
  }
  xx <- rep_len(x@estimate, n)
  .lincomb(list(x, y), list(1 / yy, -xx / yy^2), id = if (is.null(id)) .auto_id("ratio") else id,
           units = .compose_units(x@units, y@units, "/"), estimate = xx / yy,
           method_id = "ratio_first_order")
}

#' Water-balance residual and its standardised diagnostic
#'
#' For equivalent catchment-depth quantities
#' \deqn{B = P - Q - ET - \Delta S, \qquad u_B^2 = c^T \Sigma\, c,\ c = (1, -1, -1, -1)^T}
#' `uq_water_balance()` forms \eqn{B} with dependence between the terms intact,
#' for example shared rainfall error entering both \eqn{P} and a rainfall-derived
#' \eqn{ET}. `uq_standardised()` returns
#' \deqn{z = B/u_B}
#' as a descriptive diagnostic only. It is not normally distributed in general
#' and is not a formal test. Catchment exchanges, transfers and unresolved
#' storage change are not represented unless the caller includes them as terms.
#'
#' @param P,Q,ET,dS [uq_quantity()] terms in the same depth units.
#' @param id Identifier of the result.
#' @param x A [uq_quantity()].
#' @return `uq_water_balance()` returns a `uq_quantity`. `uq_standardised()`
#'   returns a numeric vector, `NA` where the standard uncertainty is zero.
#' @examples
#' P <- uq_quantity(900, u = 30, units = "mm", id = "P")
#' Q <- uq_quantity(500, u = 25, units = "mm", id = "Q")
#' ET <- uq_quantity(380, u = 40, units = "mm", id = "ET")
#' dS <- uq_quantity(0, u = 20, units = "mm", id = "dS")
#' B <- uq_water_balance(P, Q, ET, dS)
#' uq_standardised(B)
#' @export
uq_water_balance <- function(P, Q, ET, dS, id = NULL) {
  qs <- list(P, Q, ET, dS)
  if (!all(vapply(qs, .is_q, logical(1)))) .abort("All terms must be uq_quantity objects.", "uq_error_input")
  .lincomb(qs, list(1, -1, -1, -1), id = if (is.null(id)) .auto_id("balance") else id,
           units = .pick_units(qs), method_id = "water_balance")
}

#' @rdname uq_water_balance
#' @export
uq_standardised <- function(x) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  u <- sqrt(.variance(x))
  ifelse(u > 0, x@estimate / u, NA_real_)
}

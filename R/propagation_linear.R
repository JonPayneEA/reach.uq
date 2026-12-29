# ============================================================ #
# Tool:         propagation_linear
# Description:  Weighted sums, linear maps, correlation between quantities and
#               the explicit-covariance route to dependent quantities
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Weighted sum of uncertain elements
#'
#' For fixed weights \eqn{w}:
#' \deqn{Z = \sum_i w_i X_i, \qquad u_Z^2 = w^T \Sigma\, w}
#' The quadratic form is evaluated from the loadings,
#' \eqn{w^T\Sigma w = \|L^T w\|^2 + \sum_i w_i^2 d_i}, without forming
#' \eqn{\Sigma}. A shared systematic error does not average out
#' (\eqn{N^2 u_\delta^2} for \eqn{N} equal weights of one) and independent
#' errors do (\eqn{N u^2}).
#'
#' A matrix `w` (one row per output) returns several outputs at once with their
#' joint covariance intact, for example a peak and a baseline taken from one
#' series. Weights are fixed. If weights are uncertain, treat them as extra
#' uncertain inputs and use [uq_propagate()].
#'
#' @param x A [uq_quantity()] of length `n`.
#' @param w Weights: a vector of length `n` (one output) or an `m x n` matrix.
#' @param id Identifier of the result.
#' @param units Units of the result. Defaults to the units of `x`.
#' @param na.rm Drop missing elements from the sum. The number dropped is recorded
#'   in the result's limitations. The default, `FALSE`, returns `NA`. With `require_unit_sum` the
#'   remaining weights are scaled up to sum to one, so an areal average stays an average; without
#'   it the missing elements add nothing to the sum, as if they were zero.
#' @param require_unit_sum Require the weights of each output to sum to one
#'   (for an areal average).
#' @param tol Tolerance for the unit-sum check.
#' @return A `uq_quantity` of length one or `m`.
#' @examples
#' # Catchment rainfall from two gauges with independent errors: u = sqrt(2).
#' g <- uq_combine(uq_quantity(10, u = 2, id = "g1"), uq_quantity(12, u = 2, id = "g2"))
#' uq_standard(uq_weighted_sum(g, c(0.5, 0.5), require_unit_sum = TRUE))
#' @export
uq_weighted_sum <- function(x, w, id = NULL, units = NULL, na.rm = FALSE,
                            require_unit_sum = FALSE, tol = 1e-8) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  .check_numeric(w, "w")
  if (anyNA(w) || any(!is.finite(w))) .abort("{.arg w} must be finite.", "uq_error_input")
  W <- if (is.matrix(w)) w else matrix(w, nrow = 1L)
  if (require_unit_sum && any(abs(rowSums(W) - 1) > tol)) {
    .abort("Weights must sum to one (found {signif(rowSums(W), 8)}).", "uq_error_weights")
  }
  gone <- is.na(x@estimate)
  if (na.rm && require_unit_sum && any(gone)) return(.average_present(x, W, gone, id, units))
  .reduce(x, W, id = if (is.null(id)) .auto_id("wsum") else id,
          units = if (is.null(units)) x@units else units, na.rm = na.rm)
}

# The average over the elements present, the weights of each output scaled up to sum to one. NA
# where none of an output's weight is on an element that is present.
.average_present <- function(x, W, gone, id, units) {
  W[, gone] <- 0
  left <- rowSums(W)
  W[left != 0, ] <- W[left != 0, , drop = FALSE] / left[left != 0]
  out <- .reduce(x, W, id = if (is.null(id)) .auto_id("wsum") else id,
                 units = if (is.null(units)) x@units else units, na.rm = TRUE,
                 estimate = ifelse(left != 0, as.numeric(W %*% replace(x@estimate, gone, 0)), NA))
  .new_quantity(id = out@id, estimate = out@estimate, units = out@units, loadings = out@loadings,
                bias = out@bias, provenance = out@provenance, method_id = out@method_id,
                limitations = c(out@limitations, "the weights of the elements present were scaled up to sum to one"))
}

#' Impose a correlation between two quantities
#'
#' Returns a copy of `y` whose elementwise correlation with `x` is `rho`, with
#' the same estimate and the same standard uncertainty. The correlated part of
#' \eqn{y} is the share \eqn{\rho\, u_y/u_x} of \eqn{x}'s sources, so the
#' dependence is carried by named sources and survives later arithmetic:
#' \deqn{y' = \hat{y} + \rho \frac{u_y}{u_x}(x - \hat{x}) + u_y\sqrt{1-\rho^2}\,e}
#' `y`'s own uncertainty structure is replaced, except for its standard
#' uncertainty. Use this only when a correlation is known from evidence. Do not
#' assign arbitrary coefficients.
#'
#' @param x The reference [uq_quantity()].
#' @param y The [uq_quantity()] to correlate with it. Same length as `x`.
#' @param rho Correlation in \eqn{[-1, 1]}: one number or one per element.
#' @return A `uq_quantity` with the identifier of `y` plus a `~` suffix.
#' @examples
#' x <- uq_quantity(10, u = 2, id = "x")
#' y <- uq_correlate(x, uq_quantity(20, u = 3, id = "y"), rho = 1)
#' uq_standard(uq_sum(x, y))   # 5, perfectly correlated
#' @export
uq_correlate <- function(x, y, rho) {
  if (!.is_q(x) || !.is_q(y)) .abort("{.arg x} and {.arg y} must be uq_quantity objects.", "uq_error_input")
  n <- length(x@estimate)
  if (length(y@estimate) != n) .abort("{.arg x} and {.arg y} must have the same length.", "uq_error_length")
  .check_numeric(rho, "rho", finite = TRUE)
  rho <- rep_len(rho, n)
  if (any(abs(rho) > 1)) .abort("{.arg rho} must lie in [-1, 1].", "uq_error_input")
  ux <- sqrt(.variance(x))
  uy <- sqrt(.variance(y))
  if (any(rho != 0 & ux == 0, na.rm = TRUE)) {
    .abort("Cannot correlate with a quantity that has zero uncertainty.", "uq_error_input")
  }
  r <- ifelse(ux > 0, rho * uy / ux, 0)
  shared <- .lincomb(list(x), list(r), id = "tmp", units = y@units, estimate = y@estimate)
  own <- uy * sqrt(1 - rho^2)
  new_id <- paste0(y@id, "~")
  .new_quantity(
    id = new_id, estimate = y@estimate, units = y@units, loadings = shared@loadings,
    independent = c(shared@independent, stats::setNames(list(own), new_id)),
    distribution = y@distribution, bounds = y@bounds, bias = y@bias, index = y@index,
    provenance = list(inputs = c(x@id, y@id), method = "correlate", rho = rho),
    method_id = "correlate", limitations = unique(c(y@limitations, x@limitations))
  )
}

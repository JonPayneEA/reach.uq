# ============================================================ #
# Tool:         propagation_nonlinear
# Description:  uq_propagate(): first-order (Jacobian) and Monte Carlo
#               propagation through a user-supplied function, with analytical,
#               user-supplied and numerical Jacobians
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Propagate uncertainty through a function
#'
#' For \eqn{y = f(x)} the first-order approximation is
#' \deqn{\Sigma_y \approx J \Sigma_x J^T, \qquad J_{ij} = \partial f_i / \partial x_j}
#' It is exact for linear \eqn{f} and an approximation otherwise. For a scalar
#' output,
#' \deqn{u_y^2 = \sum_i c_i^2 u_i^2 + 2\sum_{i<j} c_i c_j \mathrm{Cov}(X_i, X_j), \quad c_i = \partial f/\partial x_i}
#'
#' The function belongs to the domain package; the propagation belongs here. Pass
#' it as a closure. Inputs that share a source stay correlated in the output,
#' and the output carries those sources forward, so it can be combined further
#' without losing dependence.
#'
#' **Structure.** In `"elementwise"` mode (the default), `fn` is vectorised and
#' output element \eqn{i} depends only on element \eqn{i} of each input, with
#' length-one inputs recycled. This is the case for a rating curve applied to a
#' series with scalar rating parameters, and it costs two evaluations of `fn`
#' per input however long the series is. In `"general"` mode, any output element
#' may depend on any input element, and the Jacobian is formed column by column.
#'
#' **Jacobian.** Give `jacobian` (analytical or user-supplied) or leave it `NULL`
#' for numerical differentiation. In elementwise mode `jacobian` takes the same
#' arguments as `fn` and returns a list with one vector of partial derivatives
#' per input (length one or the output length). In general mode it returns an
#' `m x N` matrix over the stacked inputs. Numerical differentiation uses a step
#' `step * max(|estimate|, u)` per element, central differences by default, and
#' switches to a one-sided difference where a physical bound forbids a
#' perturbation. It repeats the calculation at half the step and warns when the
#' two disagree by more than `convergence_tol`. Non-finite evaluations give `NA`
#' derivatives, with a warning, and never zeros.
#'
#' **Method.** `"monte_carlo"` hands over to [uq_monte_carlo()].
#'
#' @param x A [uq_quantity()], or a list of them. A list's names are the argument
#'   names passed to `fn`. Unnamed inputs are passed by position.
#' @param fn A function of the estimates, returning a numeric vector.
#' @param jacobian `NULL`, or a function of the same arguments as `fn`.
#' @param method `"first_order"` or `"monte_carlo"`.
#' @param structure `"elementwise"` or `"general"`.
#' @param args A list of fixed, non-uncertain extra arguments for `fn`.
#' @param step Relative step for numerical differentiation.
#' @param scheme `"central"`, `"forward"` or `"backward"`.
#' @param convergence_tol Tolerance of the step-halving check. `NULL` skips it.
#' @param id,units Identifier and units of the result.
#' @param bounds Physical bounds of the output, `c(lower, upper)`.
#' @param distribution Marginal distribution recorded for the output.
#' @param ... For `"monte_carlo"`, passed to [uq_monte_carlo()].
#' @return For `"first_order"`, a `uq_quantity` with `method_id = "first_order"`.
#'   The output is a Gaussian linearisation. For `"monte_carlo"`, a `uq_result`.
#' @seealso [uq_monte_carlo()], [uq_components()]
#' @examples
#' # Test case: Q = 10 h^2 at h = 2 m, u(h) = 0.01 m  ->  u(Q) = 0.4.
#' h <- uq_quantity(2, u = 0.01, units = "m", id = "h")
#' Q <- uq_propagate(h, function(h) 10 * h^2, jacobian = function(h) list(20 * h))
#' uq_standard(Q)
#'
#' # Power-law rating with a scalar parameter set shared by a whole series.
#' h <- uq_quantity(c(1.5, 2, 2.5), u = 0.01, id = "stage")
#' C <- uq_quantity(10, u = 0.2, id = "C")
#' b <- uq_quantity(1.6, u = 0.03, id = "b")
#' Q <- uq_propagate(list(h = h, C = C, b = b), function(h, C, b) C * h^b)
#' uq_standard(Q)
#' @export
uq_propagate <- function(x, fn, jacobian = NULL, method = c("first_order", "monte_carlo"),
                         structure = c("elementwise", "general"), args = list(),
                         step = 1e-6, scheme = c("central", "forward", "backward"),
                         convergence_tol = 1e-4, id = NULL, units = NA_character_,
                         bounds = c(-Inf, Inf), distribution = "normal", ...) {
  method <- match.arg(method)
  structure <- match.arg(structure)
  scheme <- match.arg(scheme)
  xl <- if (.is_q(x)) list(x) else x
  if (!is.list(xl) || !length(xl) || !all(vapply(xl, .is_q, logical(1)))) {
    .abort("{.arg x} must be a uq_quantity or a list of them.", "uq_error_input")
  }
  if (!is.function(fn)) .abort("{.arg fn} must be a function.", "uq_error_input")
  if (method == "monte_carlo") {
    return(uq_monte_carlo(xl, fn, args = args, id = id, units = units, ...))
  }
  if (is.null(id)) id <- .auto_id("prop")
  ns <- vapply(xl, function(q) length(q@estimate), 1L)
  est <- lapply(xl, function(q) q@estimate)
  call_fn <- function(vals) do.call(fn, c(unname_if_unnamed(vals), args))
  f0 <- as.numeric(call_fn(est))
  m <- length(f0)
  if (any(is.na(f0) & !vapply(seq_along(f0), function(i) anyNA(unlist(lapply(est, function(e) e[min(i, length(e))]))), logical(1)))) {
    .warn("The function returned {sum(!is.finite(f0))} non-finite value(s) at the estimates.", "uq_warning_invalid_evaluation")
  }
  prov <- list(inputs = vapply(xl, function(q) q@id, character(1)),
               structure = structure, step = step, scheme = scheme)

  if (structure == "elementwise") {
    n <- max(ns)
    if (any(ns != 1L & ns != n)) .abort("Inputs must have equal length or length one.", "uq_error_length")
    if (m != n) .abort("In elementwise mode {.arg fn} must return {n} value(s), not {m}.", "uq_error_length")
    if (!is.null(jacobian)) {
      pj <- do.call(jacobian, c(unname_if_unnamed(est), args))
      if (!is.list(pj) || length(pj) != length(xl)) {
        .abort("{.arg jacobian} must return a list with one partial derivative per input.", "uq_error_input")
      }
      pj <- lapply(pj, function(p) rep_len(as.numeric(p), n))
      prov$jacobian <- "supplied"
    } else {
      conv <- 0
      pj <- vector("list", length(xl))
      for (j in seq_along(xl)) {
        d <- .num_partial(call_fn, est, j, xl[[j]], f0, step, scheme, n)
        pj[[j]] <- d$partial
        conv <- max(conv, d$conv_diff, na.rm = TRUE)
        if (d$n_invalid > 0L) {
          .warn("{d$n_invalid} derivative(s) of input {.val {xl[[j]]@id}} could not be evaluated and are {.code NA}.",
                "uq_warning_invalid_evaluation")
        }
      }
      if (!is.null(convergence_tol) && is.finite(conv) && conv > convergence_tol) {
        .warn(c("Numerical derivatives changed by {signif(conv, 3)} (relative) when the step was halved.",
                i = "Exceeds {.arg convergence_tol} = {convergence_tol}. Supply a Jacobian or change {.arg step}."),
              "uq_warning_convergence")
      }
      prov$jacobian <- "numerical"
      prov$jacobian_convergence <- conv
    }
    out <- .lincomb(xl, pj, id = id, units = units, estimate = f0, method_id = "first_order",
                    provenance = prov)
  } else {
    N <- sum(ns)
    off <- c(0L, cumsum(ns))
    if (!is.null(jacobian)) {
      J <- do.call(jacobian, c(unname_if_unnamed(est), args))
      if (!is.matrix(J) || nrow(J) != m || ncol(J) != N) {
        .abort("{.arg jacobian} must return a {m} x {N} matrix over the stacked inputs.", "uq_error_input")
      }
      prov$jacobian <- "supplied"
    } else {
      J <- matrix(NA_real_, m, N)
      conv <- 0
      for (j in seq_along(xl)) {
        for (p in seq_len(ns[j])) {
          d <- .num_column(call_fn, est, j, p, xl[[j]], f0, step, scheme)
          J[, off[j] + p] <- d$col
          conv <- max(conv, d$conv_diff, na.rm = TRUE)
        }
      }
      if (any(is.na(J))) {
        .warn("The Jacobian has {sum(is.na(J))} non-finite entr{?y/ies}; affected outputs are {.code NA}.",
              "uq_warning_invalid_evaluation")
      }
      if (!is.null(convergence_tol) && is.finite(conv) && conv > convergence_tol) {
        .warn("Numerical Jacobian changed by {signif(conv, 3)} when the step was halved.", "uq_warning_convergence")
      }
      prov$jacobian <- "numerical"
      prov$jacobian_convergence <- conv
    }
    parts <- lapply(seq_along(xl), function(j) {
      .reduce(xl[[j]], J[, off[j] + seq_len(ns[j]), drop = FALSE], id = paste0(id, "<-", xl[[j]]@id))
    })
    out <- .lincomb(parts, rep(list(1), length(parts)), id = id, units = units, estimate = f0,
                    method_id = "first_order", provenance = prov)
  }
  .new_quantity(
    id = out@id, estimate = out@estimate, units = units, loadings = out@loadings,
    independent = out@independent, distribution = distribution, bounds = bounds,
    bias = out@bias, index = out@index, provenance = out@provenance,
    method_id = "first_order",
    limitations = unique(c(out@limitations, "first-order (Gaussian linearised) propagation"))
  )
}

unname_if_unnamed <- function(vals) {
  if (is.null(names(vals)) || all(!nzchar(names(vals)))) unname(vals) else vals
}

.step_size <- function(est, sd, step) {
  scale <- pmax(abs(est), sd, na.rm = TRUE)
  scale[!is.finite(scale) | scale == 0] <- 1
  step * scale
}

# Perturbation plan: per element, which of +h / -h respect the bounds.
.plan <- function(est, h, bounds, scheme) {
  can_p <- est + h <= bounds[2L] & scheme != "backward"
  can_m <- est - h >= bounds[1L] & scheme != "forward"
  neither <- !can_p & !can_m
  can_p[neither] <- TRUE
  list(can_p = can_p, can_m = can_m, h_eff = ifelse(can_p, h, 0) + ifelse(can_m, h, 0))
}

.eval_partial <- function(call_fn, est, j, q, f0, h, scheme, n_out) {
  e <- est[[j]]
  pl <- .plan(e, h, q@bounds, scheme)
  ep <- ifelse(pl$can_p, e + h, e)
  em <- ifelse(pl$can_m, e - h, e)
  ev_p <- est
  ev_p[[j]] <- ep
  ev_m <- est
  ev_m[[j]] <- em
  fp <- as.numeric(call_fn(ev_p))
  fm <- as.numeric(call_fn(ev_m))
  (rep_len(fp, n_out) - rep_len(fm, n_out)) / rep_len(pl$h_eff, n_out)
}

.num_partial <- function(call_fn, est, j, q, f0, step, scheme, n_out) {
  sd <- sqrt(.variance(q))
  h <- .step_size(q@estimate, sd, step)
  d1 <- .eval_partial(call_fn, est, j, q, f0, h, scheme, n_out)
  d2 <- .eval_partial(call_fn, est, j, q, f0, h / 2, scheme, n_out)
  ok <- is.finite(d1) & is.finite(d2)
  diff <- if (any(ok)) max(abs(d1[ok] - d2[ok]) / (abs(d2[ok]) + sqrt(.Machine$double.eps))) else 0
  d1[!is.finite(d1) & !is.na(rep_len(q@estimate, n_out))] <- NA_real_
  list(partial = d1, conv_diff = diff,
       n_invalid = sum(!is.finite(d1) & !is.na(rep_len(q@estimate, n_out))))
}

.num_column <- function(call_fn, est, j, p, q, f0, step, scheme) {
  sd <- sqrt(.variance(q))[p]
  h0 <- .step_size(q@estimate[p], sd, step)
  one <- function(h) {
    e <- est[[j]][p]
    can_p <- e + h <= q@bounds[2L] && scheme != "backward"
    can_m <- e - h >= q@bounds[1L] && scheme != "forward"
    if (!can_p && !can_m) can_p <- TRUE
    ep <- est
    ep[[j]][p] <- if (can_p) e + h else e
    em <- est
    em[[j]][p] <- if (can_m) e - h else e
    (as.numeric(call_fn(ep)) - as.numeric(call_fn(em))) / ((if (can_p) h else 0) + (if (can_m) h else 0))
  }
  d1 <- one(h0)
  d2 <- one(h0 / 2)
  ok <- is.finite(d1) & is.finite(d2)
  diff <- if (any(ok)) max(abs(d1[ok] - d2[ok]) / (abs(d2[ok]) + sqrt(.Machine$double.eps))) else 0
  list(col = d1, conv_diff = diff)
}

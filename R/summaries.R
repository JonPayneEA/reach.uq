# ============================================================ #
# Tool:         summaries
# Description:  Accessors, intervals and summaries
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

# Sample quantiles, `NA` for an element that is missing.
.quantile <- function(y, probs) {
  if (anyNA(y)) return(rep(NA_real_, length(probs)))
  stats::quantile(y, probs, names = FALSE)
}

#' Standard uncertainty
#'
#' \deqn{u(X) = \sqrt{\mathrm{Var}(X)}}
#' in the units of the quantity. Missing estimates give `NA`. For a
#' [uq_budget()] of a scalar measurand, the combined standard uncertainty with
#' coherent addition inside dependence groups. Relative components need an
#' `estimate`.
#'
#' @param x A [uq_quantity()], a `uq_result` (see [uq_monte_carlo()]) or a [uq_budget()].
#' @param estimate For a budget, the estimate used to scale relative components.
#' @return Numeric.
#' @examples
#' uq_standard(uq_quantity(c(10, 20), u = c(2, 3)))
#' @export
uq_standard <- function(x, estimate = 1) {
  if (.is_q(x)) return(sqrt(.variance(x)))
  if (.is_result(x)) return(x@sd)
  if (.is_budget(x)) return(sqrt(.budget_variance(x, estimate)))
  .abort("{.arg x} must be a uq_quantity, uq_result or uq_budget.", "uq_error_input")
}

#' Expanded uncertainty interval
#'
#' \deqn{U = k\,u, \qquad [\hat{x} - U,\ \hat{x} + U]}
#' The coverage factor \eqn{k} is not a probability. `k = 2` does not give an
#' exact 95% interval: coverage depends on the distribution and on the
#' reliability of \eqn{u}. By default the interval is labelled with `k` and
#' **no coverage is asserted**. If you give `coverage`, then
#' \eqn{k = \Phi^{-1}((1+p)/2)} and the basis states the Gaussian assumption.
#' Physical bounds are never applied silently: if the interval crosses them
#' the basis says so.
#'
#' @param x A [uq_quantity()].
#' @param k Coverage factor.
#' @param coverage Optional coverage probability, under a Gaussian model.
#' @return A `uq_interval` of type `"expanded_uncertainty"`.
#' @examples
#' uq_expanded(uq_quantity(10, u = 0.5, id = "x"), k = 2)
#' @export
uq_expanded <- function(x, k = 2, coverage = NULL) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  if (!is.null(coverage)) k <- stats::qnorm((1 + coverage) / 2)
  U <- k * sqrt(.variance(x))
  lo <- x@estimate - U
  hi <- x@estimate + U
  cross <- any(lo < x@bounds[1L] | hi > x@bounds[2L], na.rm = TRUE)
  basis <- sprintf("k * u with k = %.4g; %s%s", k,
                   if (is.null(coverage)) "coverage not asserted" else
                     sprintf("coverage %.3g assumes a Gaussian output", coverage),
                   if (cross) "; interval extends beyond the physical bounds (not clipped)" else "")
  uq_interval(lo, hi, type = "expanded_uncertainty",
              level = if (is.null(coverage)) NA_real_ else coverage, k = k, basis = basis,
              method_id = "expanded", id = x@id, units = x@units)
}

#' Interval from a propagation result or quantity
#'
#' For a `uq_result` with kept samples, the central quantile interval
#' \eqn{[q_{(1-p)/2},\ q_{(1+p)/2}]} of the realisations, a `"quantile"`
#' interval. A conventional central 90% interval uses the 0.05 and 0.95
#' quantiles. It is not called a confidence interval: whether it is one depends
#' on what the sampling represents. For a `uq_quantity` this is
#' [uq_expanded()] with a coverage claim under a Gaussian model.
#'
#' @param x A `uq_result` (with samples) or a [uq_quantity()].
#' @param level Central probability.
#' @param type For a result, the label to give the interval. Defaults to
#'   `"quantile"`. Choose another only if its interpretation is justified.
#' @return A `uq_interval`.
#' @examples
#' h <- uq_quantity(2, u = 0.01, id = "h")
#' r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 2000, seed = 1)
#' uq_bounds(r, level = 0.9)
#' @export
uq_bounds <- function(x, level = 0.9, type = "quantile") {
  if (level <= 0 || level >= 1) .abort("{.arg level} must be in (0, 1).", "uq_error_input")
  if (.is_q(x)) return(uq_expanded(x, coverage = level))
  if (!.is_result(x) || is.null(x@samples)) {
    .abort("Quantile bounds need a uq_result with kept samples ({.code keep = TRUE}).", "uq_error_input")
  }
  p <- c((1 - level) / 2, (1 + level) / 2)
  q <- apply(x@samples, 2L, .quantile, probs = p)
  q <- matrix(q, nrow = 2L)
  uq_interval(q[1L, ], q[2L, ], type = type, level = level,
              basis = sprintf("central quantile interval of %d realisations (type 7 quantiles); %s",
                              x@n_valid, "interpretation not asserted beyond the sampling model"),
              method_id = x@method_id, id = x@id, units = x@units)
}

#' Uncertainty contributions by source
#'
#' Splits the variance of each element among the named sources. Sources are
#' independent standard-normal variables by construction, so contributions add
#' exactly with no cross terms: \eqn{\mathrm{Var}(x_i) = \sum_k L_{ik}^2 + \sum a_i^2}.
#' (Where the inputs were defined with a covariance matrix, that matrix is
#' factorised into sources `"<id>:corr<k>"` and the cross terms are inside
#' those factors.) For [uq_budget()] objects, returns the component table.
#'
#' A source identifier is the key to attribution after propagation: an output
#' of [uq_propagate()] still names the stage, rating and datum sources that
#' produced it.
#'
#' @param x A [uq_quantity()] or [uq_budget()].
#' @param element Element to report, or `NULL` for the mean variance across elements.
#' @return A data frame with `source`, `variance`, `standard`, `share`.
#' @examples
#' h <- uq_shared_source(uq_quantity(c(1, 2), u = 0.01, id = "h"), "zero", 0.02)
#' uq_components(h)
#' @export
uq_components <- function(x, element = NULL) {
  if (.is_budget(x)) {
    return(data.frame(
      component_id = vapply(x@components, function(k) k@component_id, ""),
      source_id = vapply(x@components, function(k) k@source_id, ""),
      standard_uncertainty = vapply(x@components, function(k) k@standard_uncertainty, 0),
      sensitivity = vapply(x@components, function(k) k@sensitivity, 0),
      dependence_group = vapply(x@components, function(k) k@dependence_group, ""),
      scaling = vapply(x@components, function(k) k@scaling, ""),
      evidence_status = vapply(x@components, function(k) k@evidence_status, ""),
      stringsAsFactors = FALSE))
  }
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity or uq_budget.", "uq_error_input")
  n <- length(x@estimate)
  rows <- if (is.null(element)) seq_len(n) else element
  v <- list()
  L <- x@loadings
  for (j in seq_len(ncol(L))) v[[colnames(L)[j]]] <- mean(L[rows, j]^2)
  for (nm in names(x@independent)) v[[.idio_label(nm)]] <- mean(x@independent[[nm]][rows]^2)
  vv <- unlist(v)
  if (!length(vv)) return(data.frame(source = character(), variance = numeric(), standard = numeric(), share = numeric()))
  data.frame(source = names(vv), variance = unname(vv), standard = sqrt(unname(vv)),
             share = unname(vv) / sum(vv), stringsAsFactors = FALSE)[order(-vv), ]
}

#' Summarise a quantity or result
#'
#' One row per element. Relative standard uncertainty
#' \eqn{u_r = u/|E(X)|} is undefined at or near zero, so it is `NA` where
#' `abs(estimate) <= zero_tol` and the reason is stated in the `note` column.
#'
#' @param x A [uq_quantity()] or `uq_result`.
#' @param zero_tol Estimates with smaller magnitude have no relative uncertainty.
#' @param probs For a result, the quantile probabilities to include.
#' @return A data frame.
#' @examples
#' uq_summary(uq_quantity(c(0, 5), u = c(0.1, 0.5), id = "x"))
#' @export
uq_summary <- function(x, zero_tol = 1e-8, probs = c(0.05, 0.5, 0.95)) {
  if (.is_q(x)) {
    u <- sqrt(.variance(x))
    rel <- ifelse(abs(x@estimate) > zero_tol, u / abs(x@estimate), NA_real_)
    return(data.frame(id = x@id, element = seq_along(x@estimate),
                      index = if (is.null(x@index)) NA else x@index,
                      estimate = x@estimate, standard = u, relative = rel,
                      units = x@units,
                      note = ifelse(is.na(x@estimate), "missing estimate",
                                    ifelse(abs(x@estimate) <= zero_tol, "relative uncertainty undefined near zero", "")),
                      stringsAsFactors = FALSE))
  }
  if (.is_result(x)) {
    out <- data.frame(id = x@id, element = seq_along(x@mean), estimate = x@estimate,
                      mean = x@mean, sd = x@sd, units = x@units, n_valid = x@n_valid,
                      n_invalid = x@n_invalid, stringsAsFactors = FALSE)
    if (!is.null(x@samples)) {
      qs <- t(apply(x@samples, 2L, .quantile, probs = probs))
      colnames(qs) <- sprintf("q%g", probs * 100)
      out <- cbind(out, qs)
    }
    return(out)
  }
  .abort("{.arg x} must be a uq_quantity or uq_result.", "uq_error_input")
}

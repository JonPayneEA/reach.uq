# ============================================================ #
# Tool:         statistics_residuals
# Description:  Logarithmic residual statistics for gauged vs rated discharge,
#               and the standard error of a mean relationship. Independent
#               formulations from the JCGM equations; not UKCEH code.
# Flode Module: reach.uq
# Tier:         2
# ============================================================ #

#' Logarithmic residual statistics for a rating
#'
#' For positive gauged and rated discharges
#' \deqn{e_i = \log Q_{gauged,i} - \log Q_{rated,i}, \qquad \bar{e} = \frac{1}{n}\sum_i e_i}
#' With no fitted parameters (`n_params = 0`) the residual standard deviation is
#' centred on the sample mean and divided by \eqn{n - 1}:
#' \deqn{s_e = \sqrt{\sum_i (e_i - \bar{e})^2 / (n-1)}}
#' When the rating was fitted to these gaugings (`n_params = p > 0`), the
#' residuals are taken about the fitted relationship and the divisor is the
#' residual degrees of freedom:
#' \deqn{s_e = \sqrt{\sum_i e_i^2 / (n - p)}}
#' These are not interchangeable. The divisor used is returned.
#'
#' Pairs with a missing or non-positive discharge cannot enter a logarithm and
#' are removed **before** counting, so \eqn{n} is the number of pairs actually
#' used. The counts removed are returned.
#'
#' For a multiplicative lognormal error model, two different quantities are
#' derived and must not be confused:
#' \deqn{F = \exp(s_e)\ \text{(multiplicative factor)}, \qquad CV = \sqrt{\exp(s_e^2) - 1}}
#'
#' @param gauged,rated Paired discharges, same length.
#' @param n_params Number of parameters fitted to these gaugings, `0` if none.
#' @return A list of class `uq_log_residuals`: `n`, `n_missing`,
#'   `n_nonpositive`, `mean_log_bias`, `sd_log` (\eqn{s_e}), `df`, `divisor`,
#'   `centre` (`"mean"` or `"fitted"`), `factor` (\eqn{F}), `cv`, `residuals`,
#'   `method_id`.
#' @seealso [uq_see()], [uq_fse()], [uq_log_interval()]
#' @examples
#' set.seed(1)
#' rated <- c(2, 5, 10, 20, 40)
#' gauged <- rated * exp(rnorm(5, sd = 0.05))
#' uq_log_residual_statistics(gauged, rated)$sd_log
#' @export
uq_log_residual_statistics <- function(gauged, rated, n_params = 0L) {
  .check_numeric(gauged, "gauged")
  .check_numeric(rated, "rated")
  if (length(gauged) != length(rated)) .abort("{.arg gauged} and {.arg rated} must have equal length.", "uq_error_length")
  na <- is.na(gauged) | is.na(rated)
  npos <- !na & (gauged <= 0 | rated <= 0)
  ok <- !na & !npos
  g <- gauged[ok]
  r <- rated[ok]
  n <- length(g)
  e <- log(g) - log(r)
  p <- as.integer(n_params)
  df <- if (p == 0L) n - 1L else n - p
  centre <- if (p == 0L) "mean" else "fitted"
  if (df < 1L) {
    .warn("Too few valid pairs ({n}) for {p} fitted parameter(s): standard deviation is {.code NA}.",
          "uq_warning_degrees_of_freedom")
    s <- NA_real_
  } else {
    ss <- if (p == 0L) sum((e - mean(e))^2) else sum(e^2)
    s <- sqrt(ss / df)
  }
  structure(
    list(n = n, n_missing = sum(na), n_nonpositive = sum(npos),
         mean_log_bias = if (n) mean(e) else NA_real_, sd_log = s, df = df, divisor = df,
         centre = centre, factor = exp(s), cv = sqrt(expm1(s^2)), residuals = e,
         method_id = "uq.log_residual.independent"),
    class = "uq_log_residuals")
}

#' @export
print.uq_log_residuals <- function(x, ...) {
  cat(sprintf("<uq_log_residuals> n = %d (%d missing, %d non-positive removed)\n",
              x$n, x$n_missing, x$n_nonpositive))
  cat(sprintf("  mean log bias: %.4g   s_e: %.4g (divisor %d, centred on %s)\n",
              x$mean_log_bias, x$sd_log, x$divisor, x$centre))
  cat(sprintf("  F = exp(s_e): %.4g   CV = sqrt(exp(s_e^2) - 1): %.4g\n", x$factor, x$cv))
  invisible(x)
}

#' Standard error of the log residuals, factor and mean-relationship error
#'
#' Thin accessors over [uq_log_residual_statistics()] with the vocabulary of the
#' rating-assessment literature. Their method identifiers state that they are
#' independent formulations from the JCGM equations. Equivalence with any
#' particular UKCEH or Environment Agency implementation has **not** been
#' verified.
#'
#' - `uq_see()`: \eqn{s_e}, the standard deviation of the log residuals.
#' - `uq_fse()`: \eqn{F = \exp(s_e)}, a multiplicative factor on discharge.
#' - `uq_smr()`: the standard error of the *mean* log relationship at each
#'   stage, \deqn{SE_{\log \hat{Q}} = \sqrt{\mathrm{diag}(G\, \Sigma_\theta\, G^T)}}
#'   where \eqn{G_{ij} = \partial \log Q_i/\partial \theta_j} and
#'   \eqn{\Sigma_\theta} is the parameter covariance. It describes uncertainty in
#'   the fitted curve, not scatter of gaugings about it. Do not add it to
#'   \eqn{s_e} without deciding which quantity the interval is for.
#'
#' @param gauged,rated,n_params As [uq_log_residual_statistics()].
#' @param gradient Matrix of \eqn{\partial \log Q/\partial \theta}, one row per stage.
#' @param covariance Parameter covariance matrix (validated).
#' @return Numeric. `uq_smr()` returns one value per row of `gradient`.
#' @examples
#' G <- cbind(c(1, 1), c(0.5, 1.2))
#' uq_smr(G, diag(c(0.01, 0.0004)))
#' @name uq_see
#' @export
uq_see <- function(gauged, rated, n_params = 0L) {
  uq_log_residual_statistics(gauged, rated, n_params)$sd_log
}

#' @rdname uq_see
#' @export
uq_fse <- function(gauged, rated, n_params = 0L) {
  uq_log_residual_statistics(gauged, rated, n_params)$factor
}

#' @rdname uq_see
#' @export
uq_smr <- function(gradient, covariance) {
  G <- as.matrix(gradient)
  uq_cov_validate(covariance)
  if (ncol(G) != nrow(covariance)) .abort("{.arg gradient} has {ncol(G)} columns but {.arg covariance} is {nrow(covariance)} x {nrow(covariance)}.", "uq_error_length")
  sqrt(pmax(rowSums((G %*% covariance) * G), 0))
}

#' Multiplicative interval from a log-scale uncertainty
#'
#' \deqn{Q_L = \hat{Q}\exp(-k s), \qquad Q_U = \hat{Q}\exp(k s)}
#' The interval is symmetric on the log scale and asymmetric in discharge. What
#' it means depends on what \eqn{s} is and how the central estimate was defined,
#' so `kind` is required and recorded in the interval's basis. An interval for
#' scatter about a rating is not an interval for the rating itself.
#'
#' No coverage probability is asserted unless `coverage` is given. Then
#' \eqn{k = \Phi^{-1}((1+p)/2)} under a normal model for the log residuals.
#'
#' @param estimate Central discharge.
#' @param s Log-scale standard deviation.
#' @param k Coverage factor. Ignored when `coverage` is given.
#' @param coverage Optional coverage probability.
#' @param kind `"residual_variability"` or `"mean_relationship"`.
#' @return A `uq_interval` of type `"expanded_uncertainty"`.
#' @examples
#' uq_log_interval(100, 0.1, k = 2, kind = "residual_variability")
#' @export
uq_log_interval <- function(estimate, s, k = 2, coverage = NULL,
                            kind = c("residual_variability", "mean_relationship")) {
  if (missing(kind)) .abort("{.arg kind} must be stated: what is this interval for?", "uq_error_input")
  kind <- match.arg(kind)
  if (any(estimate <= 0, na.rm = TRUE)) .abort("{.arg estimate} must be positive.", "uq_error_input")
  if (!is.null(coverage)) k <- stats::qnorm((1 + coverage) / 2)
  basis <- sprintf("Q * exp(+/- k s), k = %.4g; log-scale %s; %s", k, kind,
                   if (is.null(coverage)) "coverage not asserted" else
                     sprintf("coverage %.3g under a normal model for log residuals", coverage))
  uq_interval(estimate * exp(-k * s), estimate * exp(k * s), type = "expanded_uncertainty",
              level = if (is.null(coverage)) NA_real_ else coverage, k = k, basis = basis,
              method_id = "log_scale_expansion")
}

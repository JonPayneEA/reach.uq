# ============================================================ #
# Tool:         distributions
# Description:  Type A and Type B evaluation, resolution, lognormal
#               parameterisation, empirical quantities and the marginal
#               transforms used by sampling
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Type B standard uncertainty from an interval half-width
#'
#' Converts a bounding half-width \eqn{a} to a standard uncertainty under an
#' explicit distributional assumption:
#' \deqn{u = a/\sqrt{3}\ \text{(rectangular)},\quad u = a/\sqrt{6}\ \text{(triangular)},\quad
#'       u = a/k\ \text{(normal, expanded with coverage factor } k)}
#' An instrument accuracy limit is not a standard deviation, and the choice of
#' distribution must be justified by the evidence. There is no default
#' distribution for that reason.
#'
#' @param half_width The half-width \eqn{a} of the interval.
#' @param distribution `"rectangular"`, `"triangular"` or `"normal"`.
#' @param k Coverage factor, required for `"normal"`.
#' @return Standard uncertainty, in the units of `half_width`.
#' @examples
#' uq_type_b(0.005, "rectangular")
#' uq_type_b(0.01, "normal", k = 2)
#' @export
uq_type_b <- function(half_width, distribution = c("rectangular", "triangular", "normal"), k = NULL) {
  if (missing(distribution)) {
    .abort(c("{.arg distribution} must be stated.",
             i = "Accuracy limits are not standard deviations. Choose and justify the distribution."),
           "uq_error_input")
  }
  distribution <- match.arg(distribution)
  .check_numeric(half_width, "half_width", finite = TRUE)
  if (any(half_width < 0)) .abort("{.arg half_width} must be non-negative.", "uq_error_input")
  switch(distribution,
    rectangular = half_width / sqrt(3),
    triangular = half_width / sqrt(6),
    normal = {
      if (is.null(k) || !is.numeric(k) || length(k) != 1L || k <= 0) {
        .abort("A normal half-width needs its coverage factor {.arg k}.", "uq_error_input")
      }
      half_width / k
    }
  )
}

#' Standard uncertainty from instrument resolution
#'
#' For resolution (quantisation increment) \eqn{d}, with rounding to the nearest
#' increment and a rectangular quantisation error on \eqn{[-d/2, d/2]}:
#' \deqn{u = d/\sqrt{12}}
#' Do not add this to an accuracy figure that already includes resolution.
#'
#' @param d Resolution increment.
#' @return Standard uncertainty.
#' @examples
#' uq_resolution(0.001)
#' @export
uq_resolution <- function(d) {
  .check_numeric(d, "d", finite = TRUE)
  if (any(d < 0)) .abort("{.arg d} must be non-negative.", "uq_error_input")
  d / sqrt(12)
}

#' Type A evaluation from repeated observations
#'
#' For independent, identically distributed observations
#' \deqn{s^2 = \frac{1}{n-1}\sum_i (x_i - \bar{x})^2, \qquad u(\bar{x}) = s/\sqrt{n}}
#' Serial correlation invalidates \eqn{s/\sqrt{n}}. The function tests the lag-1
#' autocorrelation against \eqn{2/\sqrt{n}} and warns when it is exceeded. It
#' also returns an effective sample size \eqn{n_{eff} = n(1-r_1)/(1+r_1)}
#' (valid for AR(1) behaviour) as a guide, never as a substitute for a model of
#' the dependence.
#'
#' @param x Numeric observations. `NA` values are removed and counted.
#' @return A list: `mean`, `sd`, `n`, `u_mean`, `df`, `lag1`, `n_eff`, `n_missing`.
#' @examples
#' uq_type_a(c(10.1, 9.9, 10.2, 10.0, 9.8))
#' @export
uq_type_a <- function(x) {
  .check_numeric(x, "x")
  miss <- sum(is.na(x))
  x <- x[!is.na(x)]
  n <- length(x)
  if (n < 2L) .abort("Type A evaluation needs at least two observations.", "uq_error_input")
  s <- stats::sd(x)
  r1 <- if (s > 0) stats::cor(x[-1L], x[-n]) else 0
  if (is.finite(r1) && abs(r1) > 2 / sqrt(n)) {
    .warn(c("Lag-1 autocorrelation is {round(r1, 2)}, beyond {round(2 / sqrt(n), 2)}.",
            i = "{.code s / sqrt(n)} assumes independent observations and is probably too small."),
          "uq_warning_autocorrelation")
  }
  list(mean = mean(x), sd = s, n = n, u_mean = s / sqrt(n), df = n - 1L, lag1 = r1,
       n_eff = if (is.finite(r1) && abs(r1) < 1) n * (1 - r1) / (1 + r1) else NA_real_,
       n_missing = miss)
}

#' Lognormal parameters, with the central tendency stated
#'
#' A lognormal distribution has a mean, a median and a geometric mean, and the
#' mean differs from the other two. Exactly one of `mean`, `median` and `gm` must
#' be given, and `cv` or `sdlog` fixes the spread. For arithmetic mean \eqn{m}
#' and coefficient of variation \eqn{c}:
#' \deqn{\sigma^2_{\log} = \log(1 + c^2), \qquad \mu_{\log} = \log(m) - \sigma^2_{\log}/2}
#' The median and the geometric mean are the same quantity, \eqn{e^{\mu_{\log}}}.
#' `gm` is accepted as a separate name so the source's wording is retained.
#'
#' @param mean Arithmetic mean (> 0).
#' @param median Median (> 0).
#' @param gm Geometric mean (> 0). Equal to the median.
#' @param cv Coefficient of variation \eqn{\sigma/\mu} of the variable itself.
#' @param sdlog Standard deviation of the logarithm.
#' @return A list: `meanlog`, `sdlog`, `mean`, `median`, `cv`.
#' @examples
#' uq_lognormal_params(mean = 100, cv = 0.2)
#' @export
uq_lognormal_params <- function(mean = NULL, median = NULL, gm = NULL, cv = NULL, sdlog = NULL) {
  given <- c(mean = !is.null(mean), median = !is.null(median), gm = !is.null(gm))
  if (sum(given) != 1L) .abort("Give exactly one of {.arg mean}, {.arg median} and {.arg gm}.", "uq_error_input")
  if (sum(c(!is.null(cv), !is.null(sdlog))) != 1L) .abort("Give exactly one of {.arg cv} and {.arg sdlog}.", "uq_error_input")
  centre <- c(mean, median, gm)
  if (any(centre <= 0)) .abort("The central value must be positive.", "uq_error_input")
  s2 <- if (!is.null(cv)) log1p(cv^2) else sdlog^2
  if (any(s2 < 0)) .abort("The spread must be non-negative.", "uq_error_input")
  mu <- if (given[["mean"]]) log(centre) - s2 / 2 else log(centre)
  list(meanlog = mu, sdlog = sqrt(s2), mean = exp(mu + s2 / 2), median = exp(mu),
       cv = sqrt(expm1(s2)))
}

#' A scalar quantity from a set of draws
#'
#' Wraps an empirical sample as a scalar [uq_quantity()] with an empirical
#' marginal: the estimate is the sample mean and the standard uncertainty is the
#' sample standard deviation. Sampling reads the empirical quantile function
#' (linear interpolation, type 7).
#'
#' @param samples Numeric draws.
#' @param id,units As [uq_quantity()].
#' @return A scalar `uq_quantity` with `distribution = "empirical"`.
#' @examples
#' q <- uq_empirical(c(9.8, 10, 10.1, 10.4, 9.7, 10.2), id = "e")
#' uq_standard(q)
#' @export
uq_empirical <- function(samples, id = NULL, units = NA_character_) {
  .check_numeric(samples, "samples", finite = TRUE)
  if (length(samples) < 2L) .abort("An empirical quantity needs at least two draws.", "uq_error_input")
  if (is.null(id)) id <- .auto_id("emp")
  q <- uq_quantity(mean(samples), u = stats::sd(samples), id = id, units = units,
                   method_id = "empirical")
  .new_quantity(id = q@id, estimate = q@estimate, units = q@units, loadings = q@loadings,
                distribution = "empirical", marginal = list(values = sort(samples)),
                method_id = "empirical")
}

# Marginal distribution function at `x`, one value per element.
.marginal_cdf <- function(dist, x, est, sd) {
  switch(dist,
    normal = stats::pnorm(x, est, sd),
    lognormal = {
      s2 <- log1p((sd / est)^2)
      stats::plnorm(x, log(est) - s2 / 2, sqrt(s2))
    },
    uniform = stats::punif(x, est - sd * sqrt(3), est + sd * sqrt(3)),
    triangular = {
      z <- pmin(pmax((x - est) / (sd * sqrt(6)), -1), 1)
      ifelse(z <= 0, (1 + z)^2 / 2, 1 - (1 - z)^2 / 2)
    })
}

# Scores whose marginal transform follows the distribution truncated to `bounds`.
.truncate_scores <- function(S, dist, est, sd, bounds) {
  on <- which(sd > 0)
  if (!length(on)) return(S)
  a <- .marginal_cdf(dist, bounds[1L], est[on], sd[on])
  b <- .marginal_cdf(dist, bounds[2L], est[on], sd[on])
  if (any(b <= a)) {
    .abort("The stated {dist} distribution has no probability inside [{bounds[1L]}, {bounds[2L]}].",
           "uq_error_input")
  }
  M <- nrow(S)
  A <- matrix(a, M, length(on), byrow = TRUE)
  B <- matrix(b, M, length(on), byrow = TRUE)
  P <- A + stats::pnorm(S[, on, drop = FALSE]) * (B - A)
  S[, on] <- stats::qnorm(pmin(pmax(P, .Machine$double.eps), 1 - .Machine$double.eps))
  S
}

# Marginal transform: standardised Gaussian scores S (M x n) -> realisations.
# `est` and `sd` are length-n; columns with sd == 0 return `est`.
.marginal_transform <- function(q, S, est, sd) {
  M <- nrow(S)
  n <- ncol(S)
  dist <- q@distribution
  E <- matrix(est, M, n, byrow = TRUE)
  SD <- matrix(sd, M, n, byrow = TRUE)
  if (dist != "empirical" && any(is.finite(q@bounds))) S <- .truncate_scores(S, dist, est, sd, q@bounds)
  X <- switch(dist,
    normal = E + SD * S,
    lognormal = {
      if (any(est <= 0, na.rm = TRUE)) .abort("A lognormal quantity needs a positive estimate.", "uq_error_input")
      s2 <- log1p((sd / est)^2)
      MU <- matrix(log(est) - s2 / 2, M, n, byrow = TRUE)
      exp(MU + matrix(sqrt(s2), M, n, byrow = TRUE) * S)
    },
    uniform = E + (sd * sqrt(3)) * (2 * stats::pnorm(S) - 1),
    triangular = {
      a <- sd * sqrt(6)
      U <- stats::pnorm(S)
      A <- matrix(a, M, n, byrow = TRUE)
      ifelse(U <= 0.5, E - A + A * sqrt(2 * U), E + A - A * sqrt(2 * (1 - U)))
    },
    empirical = {
      v <- q@marginal$values
      matrix(stats::quantile(v, probs = as.numeric(stats::pnorm(S)), type = 7, names = FALSE), M, n)
    }
  )
  X[, sd == 0] <- E[, sd == 0]
  X
}

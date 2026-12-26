# ============================================================ #
# Tool:         statistics_refit
# Description:  Bands for a fitted curve from resampling and refitting, with an optional
#               error shared by whole groups of observations. Domain free: the fit and the
#               curve are passed in as functions.
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Bands for a refitted curve, by resampling and shared error
#'
#' Each draw optionally resamples the rows of `data` with replacement, optionally
#' multiplies the observations of every group by one shared factor, refits with
#' `refit`, and evaluates the curve with `predict`. The bands are the
#' `level` quantile interval and median of the draws at each point.
#'
#' Resampling carries random scatter into the band: the scatter of the data
#' about the curve. It cannot see an error that every observation in a group
#' shares, such as a meter reading high or low for all of its gaugings, because
#' that error leaves no scatter. `shared` states it. For group \eqn{g} with
#' relative standard uncertainty \eqn{u_g}, each draw multiplies the
#' observations of the group by \eqn{\exp(e_g)}, \eqn{e_g \sim N(0, u_g^2)}.
#' Groups are independent of one another, and the shared error is independent
#' of the resampling.
#'
#' When there is one group and the fit scales exactly with a multiplier on the
#' observations (`shared$exact_scaling`), the curve of a shared-only draw is
#' `shared$base * exp(e)` and no refit runs. The caller asserts that property.
#'
#' Draws that `refit` cannot fit (it returns a character string) are counted.
#' If more than `max_lost` of them fail the bands are withheld, because the
#' survivors lean towards easy data. The function reports this and does not
#' warn: the caller words the message.
#'
#' @param data A data frame. Rows are the resampling unit. It is converted to a
#'   plain `data.frame`, so `refit` and `scale` receive one.
#' @param refit A function of a data frame returning a fit, or a character
#'   string stating why it could not be fitted.
#' @param predict A function of a fit returning the curve as a numeric vector.
#'   Every call must return the same length.
#' @param n_draws Number of draws, at least 1.
#' @param level Interval width, in (0, 1).
#' @param resample Resample the rows with replacement.
#' @param shared `NULL`, or a list with `u` (a standard uncertainty per group),
#'   `groups` (an integer group index per row of `data`), `scale` (a function
#'   `function(data, k)` returning the data with each row's observation
#'   multiplied by `k`), and optionally `exact_scaling` and `base` (see
#'   Details).
#' @param max_lost Largest tolerated share of failed draws.
#' @param seed Integer or `NULL`. With a seed the draws are reproducible and the
#'   caller's random state is left as it was. With `NULL` the draws come from the
#'   caller's own stream, so an earlier `set.seed()` governs them.
#' @return A list: `lower`, `median`, `upper` (the bands), `n_draws`,
#'   `n_lost`, `withheld` (when `TRUE` the bands are `NULL`) and `seed`.
#' @examples
#' set.seed(1)
#' x <- runif(30, 1, 5)
#' d <- data.frame(x = x, y = 2 * x^1.5 * exp(rnorm(30, sd = 0.05)))
#' refit <- function(g) lm(log(y) ~ log(x), g)
#' predict_at <- function(f) exp(predict(f, data.frame(x = c(1.5, 3, 4.5))))
#' b <- uq_refit_bands(d, refit, predict_at, n_draws = 200, seed = 2)
#' rbind(b$lower, b$median, b$upper)
#' @seealso [uq_bootstrap()], [uq_range_variants()]
#' @export
uq_refit_bands <- function(data, refit, predict, n_draws = 500L, level = 0.95, resample = TRUE,
                           shared = NULL, max_lost = 0.2, seed = NULL) {
  if (!is.data.frame(data)) .abort("{.arg data} must be a data frame.", "uq_error_input")
  if (!is.function(refit) || !is.function(predict)) {
    .abort("{.arg refit} and {.arg predict} must be functions.", "uq_error_input")
  }
  if (!is.numeric(n_draws) || length(n_draws) != 1L || n_draws < 1) {
    .abort("{.arg n_draws} must be one number, at least 1.", "uq_error_input")
  }
  if (!is.numeric(level) || length(level) != 1L || level <= 0 || level >= 1) {
    .abort("{.arg level} must be a number between 0 and 1.", "uq_error_input")
  }
  data <- as.data.frame(data)   # a plain data frame: row selection must not depend on the caller's class
  n <- nrow(data)
  perturb <- !is.null(shared)
  if (perturb) {
    ok <- is.list(shared) && is.numeric(shared$u) && all(is.finite(shared$u)) && all(shared$u >= 0) &&
      is.numeric(shared$groups) && length(shared$groups) == n && is.function(shared$scale) &&
      all(shared$groups %in% seq_along(shared$u))
    if (!ok) {
      .abort(c("{.arg shared} must hold {.field u}, {.field groups} and {.field scale}.",
               i = "`groups` indexes `u` and has one entry per row of `data`."), "uq_error_input")
    }
    exact <- isTRUE(shared$exact_scaling)
    if (exact && (length(shared$u) != 1L || !is.numeric(shared$base))) {
      .abort("{.arg shared$exact_scaling} needs one group and a numeric {.field base} curve.",
             "uq_error_input")
    }
  }
  if (!resample && !perturb) .abort("Nothing to draw: set {.arg resample} or give {.arg shared}.", "uq_error_input")
  n_draws <- as.integer(n_draws)
  probs <- c((1 - level) / 2, 0.5, 1 - (1 - level) / 2)
  curves <- NULL
  lost <- 0L
  run <- function() for (d in seq_len(n_draws)) {
    rows <- if (resample) sample.int(n, n, replace = TRUE) else seq_len(n)
    k <- if (perturb) exp(stats::rnorm(length(shared$u), 0, shared$u))[shared$groups] else rep(1, n)
    if (perturb && !resample && exact) {
      cv <- shared$base * k[1L]
    } else {
      gd <- data[rows, , drop = FALSE]
      if (perturb && !exact) gd <- shared$scale(gd, k[rows])
      fit <- refit(gd)
      if (is.character(fit)) {
        lost <<- lost + 1L
        next
      }
      cv <- as.numeric(predict(fit)) * (if (perturb && exact) k[1L] else 1)
    }
    if (is.null(curves)) curves <<- matrix(NA_real_, length(cv), n_draws)
    curves[, d] <<- cv
  }
  if (is.null(seed)) run() else reach.utils::with_seed(seed, run())
  withheld <- lost > max_lost * n_draws || is.null(curves)
  out <- list(lower = NULL, median = NULL, upper = NULL, n_draws = n_draws, n_lost = lost,
              withheld = withheld, seed = seed)
  if (!withheld) {
    q <- apply(curves, 1L, stats::quantile, probs = probs, na.rm = TRUE, names = FALSE)
    out$lower <- q[1L, ]
    out$median <- q[2L, ]
    out$upper <- q[3L, ]
  }
  out
}

#' The range of a set of alternative curves
#'
#' Alternative reasonable choices (another objective, a limb fewer, a moved
#' breakpoint) give alternative curves. They have no probability, so the result
#' is a range, never an interval. At each point it gives the lowest and highest
#' curve, taken together with `base`, and which variant produced each. Where the
#' extreme is `base` itself, the label is `base_label`.
#'
#' @param curves A named list of numeric vectors, all the length of `base`.
#' @param base The curve being assessed.
#' @param base_label Label used where `base` is the extreme.
#' @return A data frame with `min`, `max`, `variant_min` and `variant_max`, one
#'   row per element of `base`. `NULL` if `curves` is empty.
#' @examples
#' base <- c(1, 2, 3)
#' uq_range_variants(list(low = base * 0.9, high = base * c(1, 1.2, 1.1)), base)
#' @seealso [uq_refit_bands()]
#' @export
uq_range_variants <- function(curves, base, base_label = "the rating itself") {
  if (!is.numeric(base)) .abort("{.arg base} must be numeric.", "uq_error_input")
  if (!length(curves)) return(NULL)
  if (is.null(names(curves)) || anyNA(names(curves)) || any(!nzchar(names(curves)))) {
    .abort("{.arg curves} must be a named list.", "uq_error_input")
  }
  if (!all(vapply(curves, function(v) is.numeric(v) && length(v) == length(base), logical(1)))) {
    .abort("Every curve must be numeric and as long as {.arg base}.", "uq_error_length")
  }
  m <- do.call(cbind, curves)
  lab <- names(curves)
  idx <- seq_along(base)
  lo <- apply(m, 1L, which.min)
  hi <- apply(m, 1L, which.max)
  data.frame(
    min = pmin(apply(m, 1L, min), base), max = pmax(apply(m, 1L, max), base),
    variant_min = ifelse(m[cbind(idx, lo)] < base, lab[lo], base_label),
    variant_max = ifelse(m[cbind(idx, hi)] > base, lab[hi], base_label),
    stringsAsFactors = FALSE)
}

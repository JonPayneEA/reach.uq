# ============================================================ #
# Tool:         propagation_integration
# Description:  uq_integrate(): time integration as a weighted sum
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

# Times or steps as numeric seconds. A bare number is taken as seconds.
.as_seconds <- function(x) {
  if (inherits(x, "Date")) return(as.numeric(x) * 86400)
  if (inherits(x, "difftime")) return(as.numeric(x, units = "secs"))
  if (inherits(x, "POSIXt")) return(as.numeric(as.POSIXct(x)))
  if (!is.numeric(x)) .abort("Times must be POSIXct, Date, difftime or numeric seconds.", "uq_error_input")
  as.numeric(x)
}

#' Integrate an uncertain series over time
#'
#' Event volume from discharge \eqn{Q} is the weighted sum
#' \deqn{V = \sum_t w_t Q_t, \qquad u_V^2 = w^T \Sigma_Q\, w}
#' with \eqn{w_t = \Delta t_t} for rectangular integration and, for trapezoidal
#' integration over intervals \eqn{\Delta t_i} between samples,
#' \eqn{w_1 = \Delta t_1/2}, \eqn{w_t = (\Delta t_{t-1} + \Delta t_t)/2},
#' \eqn{w_n = \Delta t_{n-1}/2}. Discharge in m3/s times seconds gives m3. The
#' calculation is matrix-free, so a ten-year 15-minute record is handled without
#' forming its covariance.
#'
#' Persistent (shared) errors accumulate linearly and independent errors as a
#' square root: that distinction is the point of tracking sources.
#'
#' Event detection and the choice of window belong to the calling package. Pass
#' the window as `window`.
#'
#' @param x A [uq_quantity()] series.
#' @param dt Time step in seconds (or a `difftime`): one number, or (rectangular) one per element,
#'   or (trapezoid) one per interval (`length(x) - 1`). Ignored if `time` is given.
#' @param time Optional times, one per element: `POSIXct`, `Date`, `difftime`, or
#'   numeric seconds. Dates and difftimes are converted to seconds.
#' @param rule `"rectangular"` or `"trapezoid"`.
#' @param window Optional integer or logical index of the elements to integrate. It may have
#'   gaps, which add nothing: the trapezoidal rule joins only neighbouring elements.
#'   Weights are zero outside it, and trapezoid end weights apply at its ends.
#' @param id,units Identifier and units of the result. The default units are
#'   those of `x` times seconds, as text.
#' @return A length-one `uq_quantity`.
#' @examples
#' Q <- uq_quantity(rep(5, 100), u = 0.5, units = "m3/s", id = "Q")
#' uq_standard(uq_integrate(Q, dt = 900, units = "m3"))
#' @export
uq_integrate <- function(x, dt = NULL, time = NULL, rule = c("rectangular", "trapezoid"),
                         window = NULL, id = NULL, units = NULL) {
  rule <- match.arg(rule)
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  n <- length(x@estimate)
  sel <- if (is.null(window)) seq_len(n) else seq_len(n)[window]
  if (anyNA(sel) || !length(sel)) .abort("{.arg window} selects no valid elements.", "uq_error_input")
  sel <- sort(unique(sel))
  m <- length(sel)
  # Whether each element but the last is next to the one after it: a gap in the window is no
  # part of the integral.
  joined <- diff(sel) == 1L
  if (!is.null(time)) {
    if (length(time) != n) .abort("{.arg time} needs one value per element.", "uq_error_length")
    tt <- .as_seconds(time)
    if (is.unsorted(tt, strictly = TRUE)) .abort("{.arg time} must be strictly increasing.", "uq_error_input")
    # Each element stands for the time to the next one in the series; the last, for the interval
    # before it.
    iv <- diff(tt)
    dtv <- if (rule == "trapezoid") iv else c(iv, if (n > 1L) utils::tail(iv, 1L) else NA_real_)
  } else {
    if (is.null(dt)) .abort("Give {.arg dt} or {.arg time}.", "uq_error_input")
    dt <- .as_seconds(dt)
    .check_numeric(dt, "dt", finite = TRUE)
    if (any(dt <= 0)) .abort("{.arg dt} must be positive.", "uq_error_input")
    dtv <- dt
  }
  w <- numeric(n)
  if (rule == "rectangular") {
    d <- if (length(dtv) == 1L) rep(dtv, m) else if (length(dtv) == n) dtv[sel] else if (length(dtv) == m) dtv else
      .abort("{.arg dt} must have length 1 or one per element.", "uq_error_length")
    if (anyNA(d)) .abort("A single-element window needs {.arg dt}.", "uq_error_input")
    w[sel] <- d
  } else {
    if (m < 2L) .abort("Trapezoidal integration needs at least two elements.", "uq_error_input")
    iv <- if (length(dtv) == 1L) rep(dtv, m - 1L) else if (length(dtv) == m - 1L) dtv else if (length(dtv) == n - 1L) dtv[sel[-m]] else
      .abort("{.arg dt} must have length 1 or one per interval.", "uq_error_length")
    iv <- iv * joined
    ww <- numeric(m)
    ww[-m] <- ww[-m] + iv / 2
    ww[-1L] <- ww[-1L] + iv / 2
    w[sel] <- ww
  }
  uu <- if (is.null(units)) if (is.na(x@units)) NA_character_ else paste(x@units, "s") else units
  out <- .reduce(x, matrix(w, nrow = 1L), id = if (is.null(id)) .auto_id("int") else id, units = uu)
  .new_quantity(id = out@id, estimate = out@estimate, units = uu, loadings = out@loadings,
                bias = out@bias,
                provenance = list(inputs = x@id, method = "integrate", rule = rule,
                                  n_elements = m),
                method_id = paste0("integrate_", rule), limitations = x@limitations)
}

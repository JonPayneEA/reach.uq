# ============================================================ #
# Tool:         measurement_rainfall
# Description:  Rainfall measurement uncertainty and undercatch correction
# Flode Module: reach.uq
# Tier:         2
# ============================================================ #

#' Undercatch correction with uncertainty
#'
#' If the undercatch fraction \eqn{c} is defined relative to the true rainfall,
#' \deqn{P_{obs} = (1 - c) P_{true} \quad\Rightarrow\quad P_{true} = \frac{P_{obs}}{1-c}}
#' \deqn{\frac{\partial P_{true}}{\partial P_{obs}} = \frac{1}{1-c}, \qquad
#'       \frac{\partial P_{true}}{\partial c} = \frac{P_{obs}}{(1-c)^2}}
#' The direction and meaning of \eqn{c} must match its source. A fraction
#' defined relative to the *observed* rainfall has a different correction and
#' must not be passed here.
#'
#' The undercatch fraction is one source for the gauge: it is the same random
#' variable at every timestep, so its effect on an accumulation is
#' proportional to the total, not to the square root of the count. Pass the
#' same `c_id` for every series corrected with the same fraction.
#'
#' Rainfall cannot be negative. The corrected quantity has lower bound zero, and
#' [uq_sample()] truncates by inverse-CDF transformation, not by clipping.
#'
#' @param p_obs Observed rainfall, a [uq_quantity()].
#' @param c Undercatch fraction in \[0, 1).
#' @param u_c Standard uncertainty of `c`. Required.
#' @param c_id Identifier of the undercatch source.
#' @param id Identifier of the result.
#' @return A `uq_quantity` of true rainfall.
#' @examples
#' p <- uq_quantity(c(0, 2, 5), u = 0.1, units = "mm", id = "gauge1")
#' uq_standard(uq_rainfall_undercatch(p, c = 0.08, u_c = 0.02))
#' @export
uq_rainfall_undercatch <- function(p_obs, c, u_c, c_id = NULL, id = NULL) {
  if (!.is_q(p_obs)) .abort("{.arg p_obs} must be a uq_quantity.", "uq_error_input")
  if (!is.numeric(c) || length(c) != 1L || c < 0 || c >= 1) .abort("{.arg c} must be one number in [0, 1).", "uq_error_input")
  if (missing(u_c)) .abort("{.arg u_c} is required. Missing evidence is not zero.", "uq_error_input")
  if (is.null(c_id)) c_id <- paste0(p_obs@id, "/undercatch")
  cq <- uq_quantity(c, u = u_c, id = c_id, bounds = c(0, 1 - 1e-6), method_id = "undercatch_fraction")
  out <- uq_propagate(
    list(p = p_obs, c = cq),
    fn = function(p, c) p / (1 - c),
    jacobian = function(p, c) list(1 / (1 - c), p / (1 - c)^2),
    id = if (is.null(id)) paste0(p_obs@id, "[true]") else id,
    units = p_obs@units, bounds = c(0, Inf))
  .new_quantity(id = out@id, estimate = out@estimate, units = out@units, loadings = out@loadings,
                independent = out@independent, bounds = c(0, Inf), bias = out@bias, index = out@index,
                provenance = c(out@provenance, list(undercatch_definition = "P_obs = (1 - c) P_true")),
                method_id = "rainfall_undercatch",
                limitations = unique(c(out@limitations,
                  "undercatch fraction assumed relative to true rainfall",
                  "first-order propagation: poor for large u_c")))
}

#' Rainfall measurement uncertainty
#'
#' Builds an uncertain rainfall series from the components you can evidence:
#' \deqn{P_{obs,t} = (1 + b)\,P_{true,t} + \epsilon_t}
#' where the shared multiplicative bias \eqn{b} is `calibration_rel`, the
#' proportional independent error is `random_rel`, and the additive
#' independent error is the resolution term \eqn{d/\sqrt{12}}. Each is optional,
#' and each omitted component is **recorded as not assessed**, not taken as
#' zero. With nothing assessed at all the call is refused (`uq_error_unassessed`):
#' state a component as `0` if it is known to be exact. Rainfall error is not assumed Gaussian, independent through time or
#' independent between gauges: the calibration bias is one source per gauge, and
#' the same `calibration_id` on two gauges makes them share it.
#'
#' The resolution term is on the steps with rain. A reading of zero carries none: with it, the
#' bound at zero would turn the error of every dry step into rain, and a simulated total would
#' come out far too high. Rain too light to register is recorded as not assessed. The term is
#' independent from step to step, so it still overstates the uncertainty of a long total from a
#' tipping bucket, whose error is about one tip however long the record.
#'
#' Rainfall is non-negative. The quantity has lower bound zero. Where the
#' realisation would otherwise be negative, sampling truncates the normal
#' distribution by inverse-CDF transformation. That changes the mean slightly
#' for small values, and that effect is a property of the bound.
#'
#' @param rain Numeric rainfall observations.
#' @param id Gauge identifier.
#' @param units Units (default `"mm"`).
#' @param resolution Measuring increment \eqn{d} (for example the tip size).
#' @param calibration_rel Relative standard uncertainty of a shared calibration
#'   bias (a fraction).
#' @param random_rel Relative standard uncertainty of independent error (a fraction).
#' @param calibration_id Source id of the shared calibration bias.
#' @param undercatch Optional list `list(c = , u = )`, applied with
#'   [uq_rainfall_undercatch()].
#' @param index Optional time index.
#' @return A `uq_quantity`.
#' @examples
#' g <- uq_rainfall(c(0, 1.2, 3.4, 0.2), id = "gauge1", resolution = 0.2,
#'                  calibration_rel = 0.03, random_rel = 0.02,
#'                  undercatch = list(c = 0.06, u = 0.02))
#' g@limitations
#' @export
uq_rainfall <- function(rain, id = NULL, units = "mm", resolution = NULL,
                        calibration_rel = NULL, random_rel = NULL, calibration_id = NULL,
                        undercatch = NULL, index = NULL) {
  .check_numeric(rain, "rain")
  if (any(rain < 0, na.rm = TRUE)) .abort("Rainfall observations must be non-negative.", "uq_error_input")
  if (is.null(id)) id <- .auto_id("rain")
  comps <- list()
  lim <- character()
  add <- function(name, u, ...) {
    comps[[name]] <<- if (is.null(u)) NULL else uq_component(name, standard_uncertainty = u, ...)
    if (is.null(u)) lim <<- c(lim, sprintf("not assessed: %s (treated as unknown, not as zero)", name))
  }
  add("resolution", if (is.null(resolution)) NULL else uq_resolution(resolution))
  add("random_relative", random_rel, scaling = "relative")
  add("calibration_relative", calibration_rel, scaling = "relative",
      dependence_group = if (is.null(calibration_id)) "calibration" else calibration_id)
  if (!length(comps) && is.null(undercatch)) {
    .abort(c("No component of the rainfall uncertainty was assessed.",
             i = "Missing evidence is not zero. Give at least one component, or state {.code calibration_rel = 0} for an exact record."),
           "uq_error_unassessed")
  }
  if (is.null(undercatch)) lim <- c(lim, "not assessed: undercatch (treated as unknown, not as zero)")
  q <- if (length(comps)) {
    uq_from_budget(.uq_budget_class(id = id, components = unname(comps)), rain, id = id,
                   units = units, bounds = c(0, Inf), index = index)
  } else {
    uq_quantity(rain, u = 0, id = id, units = units, bounds = c(0, Inf), index = index)
  }
  if (!is.null(resolution) && any(rain == 0, na.rm = TRUE)) {
    q <- .dry_steps_exact(q, paste0(id, "/resolution"), which(rain == 0))
    lim <- c(lim, "dry steps carry no resolution uncertainty: rain too light to register is not assessed")
  }
  if (!is.null(calibration_id) && length(comps)) {
    # a user-named calibration source is shared across gauges: use it verbatim
    L <- q@loadings
    cn <- colnames(L)
    cn[cn == paste0(id, "/", calibration_id)] <- calibration_id
    colnames(L) <- cn
    q <- .new_quantity(id = q@id, estimate = q@estimate, units = q@units, loadings = L,
                       independent = q@independent, bounds = q@bounds, index = q@index,
                       components = q@components, provenance = q@provenance)
  }
  q <- .new_quantity(id = q@id, estimate = q@estimate, units = q@units, loadings = q@loadings,
                     independent = q@independent, bounds = c(0, Inf), index = q@index,
                     components = q@components, method_id = "rainfall_budget",
                     provenance = q@provenance,
                     limitations = c(q@limitations, lim))
  if (!is.null(undercatch)) {
    q <- uq_rainfall_undercatch(q, c = undercatch$c, u_c = undercatch$u, id = id)
    q <- .new_quantity(id = q@id, estimate = q@estimate, units = q@units, loadings = q@loadings,
                       independent = q@independent, bounds = c(0, Inf), index = index,
                       components = q@components, provenance = q@provenance,
                       method_id = "rainfall_budget",
                       limitations = unique(c(q@limitations, lim)))
  }
  q
}

# The quantity with one source of independent error taken off the steps `dry`. A quantity of one
# element holds its independent sources as loadings.
.dry_steps_exact <- function(q, source, dry) {
  independent <- q@independent
  loadings <- q@loadings
  if (!is.null(independent[[source]])) independent[[source]][dry] <- 0
  if (source %in% colnames(loadings)) loadings[dry, source] <- 0
  .new_quantity(id = q@id, estimate = q@estimate, units = q@units, loadings = loadings,
                independent = independent, bounds = q@bounds, bias = q@bias, index = q@index,
                components = q@components, provenance = q@provenance, limitations = q@limitations)
}

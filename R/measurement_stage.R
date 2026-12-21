# ============================================================ #
# Tool:         measurement_stage
# Description:  Stage measurement uncertainty: independent instrument terms,
#               shared gauge-zero (datum) error
# Flode Module: reach.uq
# Tier:         2
# ============================================================ #

#' Stage measurement uncertainty
#'
#' Builds an uncertain stage series from a profile. With independent components
#' \eqn{u_{instrument}, u_{resolution}, u_{drift}, u_{other}} and a shared datum
#' error \eqn{\delta},
#' \deqn{h^*_t = h_t + \delta + \epsilon_t, \qquad
#'       u_h^2 = u_\delta^2 + u_\epsilon^2, \qquad
#'       \mathrm{Cov}(h^*_i, h^*_j) = u_\delta^2\ (i \ne j)}
#' The datum error is one source, shared by every timestep in a period (or
#' every timestep, with `periods = NULL`). It is preserved when stage is passed
#' through a rating, so two discharges from the same gauge carry the same datum
#' error and a peak-minus-baseline difference gets the right cancellation.
#'
#' Components are those of the profile. Nothing is added. Avoid counting
#' accuracy and resolution twice if the published specification already
#' combines them: include one or the other. Components of the profile with no
#' standard uncertainty stop the call unless `allow_unassessed = TRUE`.
#'
#' @param stage Numeric stage observations.
#' @param profile A `uq_profile` ([uq_instrument_profile()], [uq_read_profile()]).
#' @param id Identifier of this series. Never reuse one `id` for two different
#'   series: it names the element-level noise.
#' @param gauge_id Identifier of the gauge. Datum sources are named
#'   `"<gauge_id>/<group>"`, so two series with the same `gauge_id` share their
#'   datum error. Defaults to `id`.
#' @param units Units of stage.
#' @param periods Optional vector of datum periods, one per observation.
#' @param allow_unassessed Record unassessed components as limitations.
#' @param index Optional time index.
#' @return A `uq_quantity`.
#' @examples
#' p <- uq_instrument_profile("demo", "0.1", "transducer", components = list(
#'   uq_component("accuracy", standard_uncertainty = 0.002),
#'   uq_component("datum", standard_uncertainty = 0.005, dependence_group = "zero")))
#' h <- uq_stage(c(1.2, 1.5, 2.1), p, id = "gauge_A", units = "m")
#' round(uq_covariance(h), 6)
#' @export
uq_stage <- function(stage, profile, id = NULL, units = "m", periods = NULL,
                     allow_unassessed = FALSE, index = NULL, gauge_id = NULL) {
  if (!inherits(profile, "uq_profile")) .abort("{.arg profile} must be a uq_profile.", "uq_error_input")
  if (is.null(id)) id <- .auto_id("stage")
  b <- .uq_budget_class(id = profile$profile_id, components = profile$components)
  q <- uq_from_budget(b, stage, id = id, units = units, periods = periods,
                      allow_unassessed = allow_unassessed, index = index,
                      share_id = if (is.null(gauge_id)) id else gauge_id)
  lim <- q@limitations
  if (profile$status == "illustrative") {
    lim <- c(lim, sprintf("profile %s is illustrative: not evidence of instrument uncertainty", profile$profile_id))
  }
  .new_quantity(id = q@id, estimate = q@estimate, units = q@units, loadings = q@loadings,
                independent = q@independent, bias = q@bias, index = q@index,
                components = q@components,
                provenance = list(profile_id = profile$profile_id, profile_version = profile$profile_version,
                                  profile_status = profile$status),
                method_id = "stage_budget", limitations = lim)
}

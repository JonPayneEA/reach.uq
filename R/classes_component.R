# ============================================================ #
# Tool:         classes_component
# Description:  uq_component (one uncertainty source) and uq_budget (a
#               collection of components)
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

.uq_component_class <- S7::new_class(
  "uq_component", package = "reach.uq",
  properties = list(
    component_id = S7::class_character,
    source_id = S7::class_character,
    name = S7::class_character,
    estimate = S7::class_numeric,
    standard_uncertainty = S7::class_numeric,
    distribution = S7::class_character,
    bias = S7::class_numeric,
    sensitivity = S7::class_numeric,
    units = S7::class_character,
    dependence_group = S7::class_character,
    temporal_model = S7::class_character,
    spatial_model = S7::class_character,
    applicability = S7::class_character,
    provenance = S7::class_list,
    method_id = S7::class_character,
    method_version = S7::class_character,
    scaling = S7::class_character,
    evidence_status = S7::class_character
  ),
  validator = function(self) {
    scalar <- c("component_id", "source_id", "name", "estimate",
                "standard_uncertainty", "distribution", "bias", "sensitivity",
                "units", "dependence_group", "temporal_model", "spatial_model",
                "applicability", "method_id", "method_version", "scaling",
                "evidence_status")
    for (p in scalar) {
      if (length(S7::prop(self, p)) != 1L) return(sprintf("@%s must have length 1", p))
    }
    if (is.na(self@component_id) || !nzchar(self@component_id)) {
      return("@component_id must be a non-empty string")
    }
    u <- self@standard_uncertainty
    if (!is.na(u) && (!is.finite(u) || u < 0)) {
      return("@standard_uncertainty must be finite and non-negative, or NA when not assessed")
    }
    if (!is.finite(self@sensitivity)) return("@sensitivity must be finite")
    if (!self@scaling %in% c("absolute", "relative")) {
      return("@scaling must be 'absolute' or 'relative'")
    }
    if (!self@evidence_status %in% c("assessed", "required", "assumed")) {
      return("@evidence_status must be 'assessed', 'required' or 'assumed'")
    }
    if (self@evidence_status != "required" && is.na(u)) {
      return("a component that is 'assessed' or 'assumed' needs a standard uncertainty")
    }
    NULL
  }
)

#' An individual uncertainty component
#'
#' One identified source of uncertainty in a measurement, with the evidence and
#' the dependence it carries. A component contributes the signed amplitude
#' \eqn{c\,u} to a quantity, where \eqn{c} is the sensitivity coefficient and
#' \eqn{u} the standard uncertainty. With `scaling = "relative"` the amplitude
#' is also multiplied by the absolute reference estimate, element by element.
#'
#' **Dependence.** A component with `dependence_group = NA` is independent from
#' element to element. A component with a `dependence_group` is one latent
#' source shared by every element it is applied to. Two components with the same
#' `dependence_group` are the same source: their amplitudes add coherently, not
#' in quadrature.
#'
#' **Missing evidence.** `standard_uncertainty = NA` marks a source that has not
#' been assessed. It is never read as zero. [uq_from_budget()] refuses an
#' unassessed component unless the caller says to record it as a limitation.
#'
#' @param component_id Stable identifier, unique within a budget.
#' @param source_id Identifier of the underlying physical source, for reporting.
#' @param name Descriptive name.
#' @param standard_uncertainty Standard uncertainty in the quantity's units (or
#'   a relative fraction when `scaling = "relative"`). `NA` means not assessed.
#' @param estimate Component reference value, where one exists.
#' @param distribution Distributional assumption, as text. Informational: it
#'   records how `standard_uncertainty` was derived.
#' @param bias Estimated systematic error, in the quantity's units.
#' @param sensitivity Sensitivity coefficient \eqn{\partial f/\partial x_i}.
#' @param units Physical units.
#' @param dependence_group Latent-source identifier, or `NA` for independent.
#' @param temporal_model,spatial_model Text description of the dependence model.
#' @param applicability Conditions under which the component applies.
#' @param provenance A list of supporting evidence.
#' @param method_id,method_version Scientific method and its version.
#' @param scaling `"absolute"` or `"relative"`.
#' @param evidence_status `"assessed"`, `"assumed"` or `"required"`. Defaults to
#'   `"assessed"` when a standard uncertainty is given and `"required"` when not.
#' @return A `uq_component`.
#' @examples
#' uq_component("datum", standard_uncertainty = 0.003, dependence_group = "gauge_zero",
#'              units = "m")
#' @export
uq_component <- function(component_id, source_id = component_id, name = component_id,
                         standard_uncertainty = NA_real_, estimate = NA_real_,
                         distribution = "unspecified", bias = 0, sensitivity = 1,
                         units = NA_character_, dependence_group = NA_character_,
                         temporal_model = "none", spatial_model = "none",
                         applicability = NA_character_, provenance = list(),
                         method_id = NA_character_, method_version = NA_character_,
                         scaling = c("absolute", "relative"),
                         evidence_status = NULL) {
  scaling <- match.arg(scaling)
  if (is.null(evidence_status)) {
    evidence_status <- if (is.na(standard_uncertainty)) "required" else "assessed"
  }
  .uq_component_class(
    component_id = as.character(component_id), source_id = as.character(source_id),
    name = as.character(name), estimate = as.numeric(estimate),
    standard_uncertainty = as.numeric(standard_uncertainty),
    distribution = distribution, bias = as.numeric(bias),
    sensitivity = as.numeric(sensitivity), units = as.character(units),
    dependence_group = as.character(dependence_group),
    temporal_model = temporal_model, spatial_model = spatial_model,
    applicability = as.character(applicability), provenance = as.list(provenance),
    method_id = as.character(method_id), method_version = as.character(method_version),
    scaling = scaling, evidence_status = evidence_status
  )
}

.uq_budget_class <- S7::new_class(
  "uq_budget", package = "reach.uq",
  properties = list(id = S7::class_character, components = S7::class_list),
  validator = function(self) {
    ok <- vapply(self@components, .is_component, logical(1))
    if (!all(ok)) return("@components must all be uq_component objects")
    ids <- vapply(self@components, function(k) k@component_id, character(1))
    if (anyDuplicated(ids)) {
      return(sprintf("duplicate component_id: %s", paste(unique(ids[duplicated(ids)]), collapse = ", ")))
    }
    NULL
  }
)

#' A collection of uncertainty components
#'
#' A budget lists the identified sources of uncertainty in one measurement. A
#' duplicate `component_id` is an error: it is the usual way for the same
#' source to be counted twice.
#'
#' For a scalar measurand the combined standard uncertainty is
#' \deqn{u^2 = \sum_{g}\Big(\sum_{i \in g} c_i u_i\Big)^2 + \sum_{j\ \mathrm{independent}} (c_j u_j)^2}
#' where \eqn{g} runs over dependence groups. Components in one group add
#' coherently. Use [uq_from_budget()] to turn a budget into a [uq_quantity()]
#' for a vector of estimates.
#'
#' @param ... [uq_component()] objects, or one list of them.
#' @param id Budget identifier.
#' @return A `uq_budget`.
#' @examples
#' b <- uq_budget(
#'   uq_component("accuracy", standard_uncertainty = 0.002),
#'   uq_component("datum", standard_uncertainty = 0.003, dependence_group = "zero")
#' )
#' uq_standard(b)
#' @export
uq_budget <- function(..., id = NULL) {
  comps <- list(...)
  if (length(comps) == 1L && is.list(comps[[1L]]) && !.is_component(comps[[1L]])) {
    comps <- comps[[1L]]
  }
  if (is.null(id)) id <- .auto_id("budget")
  .uq_budget_class(id = id, components = unname(comps))
}

# "0.002 m", "2 %" of the estimate for a relative component, or "not assessed".
.uncertainty_text <- function(x) {
  u <- x@standard_uncertainty
  if (is.na(u)) return("not assessed")
  if (x@scaling == "relative") return(paste0(format(100 * u, digits = 4), "% of the estimate"))
  paste0(format(u, digits = 4), if (!is.na(x@units)) paste0(" ", x@units))
}

S7::method(.s7_print, .uq_component_class) <- function(x, ...) {
  cat(sprintf("<uq_component> %s%s\n", x@component_id,
              if (is.na(x@name) || x@name == x@component_id) "" else paste0("  ", x@name)))
  cat(sprintf("  standard uncertainty: %s\n", .uncertainty_text(x)))
  cat(sprintf("  distribution: %s   sensitivity: %s   bias: %s\n", x@distribution,
              format(x@sensitivity, digits = 4), format(x@bias, digits = 4)))
  if (!is.na(x@dependence_group)) cat(sprintf("  dependence group: %s\n", x@dependence_group))
  cat(sprintf("  evidence: %s\n", x@evidence_status))
  invisible(x)
}

S7::method(.s7_print, .uq_budget_class) <- function(x, ...) {
  n <- length(x@components)
  cat(sprintf("<uq_budget> %s  %d %s\n", x@id, n, if (n == 1L) "component" else "components"))
  if (n) {
    group <- vapply(x@components, function(k) k@dependence_group, "")
    lines <- data.frame(
      id = vapply(x@components, function(k) k@component_id, ""),
      uncertainty = vapply(x@components, .uncertainty_text, ""),
      group = ifelse(is.na(group), "independent", group)
    )
    print(lines, row.names = FALSE, right = FALSE)
  }
  invisible(x)
}

# Signed amplitude of one component for `estimate`, or NULL if unassessed.
.component_amp <- function(comp, estimate) {
  u <- comp@standard_uncertainty
  if (is.na(u)) return(NULL)
  n <- length(estimate)
  scale <- if (comp@scaling == "relative") abs(estimate) else rep(1, n)
  comp@sensitivity * u * scale
}

.budget_variance <- function(b, estimate = 1) {
  grp_amp <- list()
  v <- numeric(length(estimate))
  for (k in b@components) {
    amp <- .component_amp(k, estimate)
    if (is.null(amp)) {
      .abort(c("Component {.val {k@component_id}} has no standard uncertainty.",
               i = "Missing evidence is not zero uncertainty. Assess it or remove it."),
             "uq_error_unassessed")
    }
    g <- k@dependence_group
    if (is.na(g)) {
      v <- v + amp^2
    } else {
      grp_amp[[g]] <- if (is.null(grp_amp[[g]])) amp else grp_amp[[g]] + amp
    }
  }
  for (a in grp_amp) v <- v + a^2
  v
}

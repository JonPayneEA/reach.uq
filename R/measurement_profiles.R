# ============================================================ #
# Tool:         measurement_profiles
# Description:  uq_from_budget() and instrument profiles. A profile lists the
#               components an instrument needs assessed; it carries no default
#               uncertainty values.
# Flode Module: reach.uq
# Tier:         2
# ============================================================ #

#' Turn an uncertainty budget into a quantity
#'
#' Builds a [uq_quantity()] from a [uq_budget()] and a vector of estimates.
#' Each component contributes the amplitude \eqn{c\,u}, multiplied by
#' \eqn{|\hat{x}|} for a relative component:
#'
#' - an independent component (no `dependence_group`) becomes an element-level
#'   independent part, named `"<id>/<component_id>"`;
#' - a component with a `dependence_group` becomes one shared source named
#'   `"<share_id>/<group>"` (per period when `periods` is given), and components
#'   in one group add coherently.
#'
#' Quantities with different `id`s and different `share_id`s share nothing by
#' accident. **Never give two different series the same `id`**: the id names the
#' element-level independent noise, which would then coincide by position. To
#' share a source between series, for example one gauge's datum across two
#' record segments, give them different `id`s and the same `share_id`.
#'
#' A component with no standard uncertainty is an error unless
#' `allow_unassessed = TRUE`, in which case it is recorded in the quantity's
#' `limitations` as not assessed. It is never counted as zero.
#'
#' @param budget A [uq_budget()].
#' @param estimate Numeric estimates.
#' @param id Quantity identifier.
#' @param units Units.
#' @param periods Optional vector, one per element. Shared components get a
#'   separate draw per period (for example one datum error per applicability period).
#' @param allow_unassessed Record unassessed components as limitations instead
#'   of stopping.
#' @param share_id Scope of the shared sources. Defaults to `id`.
#' @param bounds,distribution,index As [uq_quantity()].
#' @return A `uq_quantity` that retains the components in `@components`.
#' @examples
#' b <- uq_budget(
#'   uq_component("resolution", standard_uncertainty = uq_resolution(0.001)),
#'   uq_component("datum", standard_uncertainty = 0.004, dependence_group = "zero")
#' )
#' h <- uq_from_budget(b, c(1.2, 1.5, 1.1), id = "stage", units = "m")
#' uq_standard(h)
#' @export
uq_from_budget <- function(budget, estimate, id = NULL, units = NA_character_, periods = NULL,
                           allow_unassessed = FALSE, bounds = c(-Inf, Inf),
                           distribution = "normal", index = NULL, share_id = NULL) {
  if (!.is_budget(budget)) .abort("{.arg budget} must be a uq_budget.", "uq_error_input")
  .check_numeric(estimate, "estimate")
  n <- length(estimate)
  if (is.null(id)) id <- budget@id
  if (is.null(share_id)) share_id <- id
  if (!is.null(periods) && length(periods) != n) .abort("{.arg periods} needs one entry per element.", "uq_error_length")
  cols <- list()
  indep <- list()
  lim <- character()
  for (k in budget@components) {
    amp <- .component_amp(k, estimate)
    if (is.null(amp)) {
      if (!allow_unassessed) {
        .abort(c("Component {.val {k@component_id}} has no standard uncertainty.",
                 i = "Missing evidence is not zero. Assess it, or set {.code allow_unassessed = TRUE} to record it as a limitation."),
               "uq_error_unassessed")
      }
      lim <- c(lim, sprintf("not assessed: %s (treated as unknown, not as zero)", k@component_id))
      next
    }
    g <- k@dependence_group
    if (is.na(g)) {
      nm <- paste0(id, "/", k@component_id)
      indep[[nm]] <- if (is.null(indep[[nm]])) amp else indep[[nm]] + amp
    } else {
      base <- paste0(share_id, "/", g)
      if (is.null(periods)) {
        cols[[base]] <- if (is.null(cols[[base]])) amp else cols[[base]] + amp
      } else {
        for (p in unique(periods)) {
          nm <- paste0(base, "[", p, "]")
          a <- amp * (periods == p)
          cols[[nm]] <- if (is.null(cols[[nm]])) a else cols[[nm]] + a
        }
      }
    }
  }
  L <- if (length(cols)) {
    M <- do.call(cbind, cols)
    colnames(M) <- names(cols)
    M
  } else NULL
  .new_quantity(id = id, estimate = estimate, units = units, loadings = L, independent = indep,
                distribution = distribution, bounds = bounds, index = index,
                components = budget@components,
                bias = Reduce(`+`, lapply(budget@components, function(k) k@bias)),
                provenance = list(budget = budget@id), limitations = lim)
}

#' Instrument uncertainty profile
#'
#' A profile names the uncertainty components an instrument type needs assessed
#' and how they depend on one another. It is a version-controlled description of
#' *what must be known*, not a store of defaults. **No standard uncertainty is
#' ever filled in for you.** A component with `standard_uncertainty = NA` is
#' reported as unassessed by [uq_stage()] and [uq_rainfall()].
#'
#' @param profile_id,profile_version Identifier and version.
#' @param instrument_type Free text, for example `"pressure_transducer"`.
#' @param components A list of [uq_component()] objects.
#' @param status `"illustrative"`, `"assessed"` or `"approved"`.
#' @param applicability Named list: `quantity`, `units`, and any conditions.
#' @return A `uq_profile` (an S3 list).
#' @examples
#' p <- uq_instrument_profile(
#'   "example_pressure_transducer", "0.1.0", "pressure_transducer",
#'   components = list(
#'     uq_component("instrument_accuracy"),
#'     uq_component("gauge_datum", dependence_group = "gauge_zero")))
#' p$status
#' @export
uq_instrument_profile <- function(profile_id, profile_version, instrument_type, components,
                                  status = c("illustrative", "assessed", "approved"),
                                  applicability = list()) {
  status <- match.arg(status)
  if (!all(vapply(components, .is_component, logical(1)))) {
    .abort("{.arg components} must be uq_component objects.", "uq_error_input")
  }
  ids <- vapply(components, function(k) k@component_id, character(1))
  if (anyDuplicated(ids)) .abort("Duplicate component ids in profile: {.val {unique(ids[duplicated(ids)])}}.", "uq_error_input")
  structure(list(profile_id = profile_id, profile_version = profile_version,
                 instrument_type = instrument_type, components = components,
                 status = status, applicability = applicability),
            class = "uq_profile")
}

#' @export
print.uq_profile <- function(x, ...) {
  cat(sprintf("<uq_profile> %s v%s  [%s]  status: %s\n", x$profile_id, x$profile_version,
              x$instrument_type, x$status))
  for (k in x$components) {
    cat(sprintf("  - %-22s u = %s  %s\n", k@component_id,
                if (is.na(k@standard_uncertainty)) "NOT ASSESSED" else format(k@standard_uncertainty),
                if (is.na(k@dependence_group)) "independent" else paste0("shared: ", k@dependence_group)))
  }
  invisible(x)
}

#' Read an instrument profile from YAML
#'
#' Reads the profile layout used in `inst/measurement_profiles/`. Needs the
#' `yaml` package. A `standard_uncertainty` that is absent, `null` or
#' `unspecified` reads as `NA` (not assessed).
#'
#' @param path Path to a YAML file.
#' @return A `uq_profile`.
#' @examples
#' f <- system.file("measurement_profiles", "example_pressure_transducer.yml", package = "reach.uq")
#' if (nzchar(f) && requireNamespace("yaml", quietly = TRUE)) uq_read_profile(f)
#' @export
uq_read_profile <- function(path) {
  if (!requireNamespace("yaml", quietly = TRUE)) .abort("Package {.pkg yaml} is needed to read profiles.", "uq_error_dependency")
  y <- yaml::read_yaml(path)
  comps <- lapply(y$components, function(k) {
    u <- k$standard_uncertainty
    u <- if (is.null(u) || identical(u, "unspecified") || is.na(suppressWarnings(as.numeric(u)))) NA_real_ else as.numeric(u)
    dg <- k$dependence_group
    if (is.null(dg) && !is.null(k$dependence)) dg <- sub("^shared_.*$", k$component_id, k$dependence)
    if (is.null(dg) || identical(k$dependence, "independent")) dg <- NA_character_
    uq_component(k$component_id, source_id = if (is.null(k$source_id)) k$component_id else k$source_id,
                 standard_uncertainty = u, dependence_group = dg,
                 distribution = if (is.null(k$distribution)) "unspecified" else k$distribution,
                 scaling = if (is.null(k$scaling)) "absolute" else k$scaling,
                 evidence_status = if (is.na(u)) "required" else "assessed")
  })
  uq_instrument_profile(y$profile_id, y$profile_version, y$instrument_type, comps,
                        status = if (is.null(y$status)) "illustrative" else y$status,
                        applicability = if (is.null(y$applicability)) list() else y$applicability)
}

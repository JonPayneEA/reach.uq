# ============================================================ #
# Tool:         classes_result
# Description:  uq_interval (an interval that keeps its interpretation) and
#               uq_result (a stochastic propagation result)
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

.interval_types <- c(
  "expanded_uncertainty", "confidence", "prediction", "credible", "tolerance",
  "quantile", "scenario_range", "physical_bounds"
)

.uq_interval_class <- S7::new_class(
  "uq_interval", package = "reach.uq",
  properties = list(
    lower = S7::class_numeric,
    upper = S7::class_numeric,
    type = S7::class_character,
    level = S7::class_numeric,
    k = S7::class_numeric,
    basis = S7::class_character,
    method_id = S7::class_character,
    id = S7::class_character,
    units = S7::class_character
  ),
  validator = function(self) {
    if (length(self@lower) != length(self@upper)) return("@lower and @upper must have the same length")
    if (length(self@type) != 1L || !self@type %in% .interval_types) {
      return(sprintf("@type must be one of: %s", paste(.interval_types, collapse = ", ")))
    }
    ok <- !(is.na(self@lower) | is.na(self@upper))
    if (any(self@lower[ok] > self@upper[ok])) return("@lower must not exceed @upper")
    if (length(self@level) != 1L) return("@level must have length 1 (NA when no coverage is claimed)")
    if (!is.na(self@level) && (self@level <= 0 || self@level >= 1)) return("@level must be in (0, 1) or NA")
    NULL
  }
)

#' An interval that keeps its meaning
#'
#' A generic pair of lower and upper values is not enough: an expanded
#' uncertainty interval, a confidence interval, a prediction interval, a
#' credible interval, a tolerance interval, a quantile interval, a scenario
#' range and a set of physical bounds answer different questions. A
#' `uq_interval` records which one it is, the coverage level (`NA` when no
#' coverage is claimed), the coverage factor and the basis for the claim.
#'
#' @param lower,upper Interval limits, one pair per element.
#' @param type One of `"expanded_uncertainty"`, `"confidence"`, `"prediction"`,
#'   `"credible"`, `"tolerance"`, `"quantile"`, `"scenario_range"`,
#'   `"physical_bounds"`.
#' @param level Coverage probability in (0, 1), or `NA` when none is asserted.
#' @param k Coverage factor, where one was used.
#' @param basis Text stating what the interval rests on.
#' @param method_id Method that produced it.
#' @param id Identifier of the quantity it describes.
#' @param units Units of the limits.
#' @return A `uq_interval`.
#' @seealso [uq_expanded()], [uq_bounds()]
#' @examples
#' uq_interval(9, 11, type = "expanded_uncertainty", k = 2,
#'             basis = "k * u; coverage not asserted")
#' @export
uq_interval <- function(lower, upper, type, level = NA_real_, k = NA_real_,
                        basis = NA_character_, method_id = NA_character_,
                        id = NA_character_, units = NA_character_) {
  .uq_interval_class(lower = as.numeric(lower), upper = as.numeric(upper), type = type,
                     level = as.numeric(level), k = as.numeric(k),
                     basis = as.character(basis), method_id = as.character(method_id),
                     id = as.character(id), units = as.character(units))
}

S7::method(.s7_print, .uq_interval_class) <- function(x, ...) {
  n <- length(x@lower)
  show <- seq_len(min(n, 6L))
  cat(sprintf("<uq_interval> %s  n = %d  [%s]\n", x@type, n, if (is.na(x@units)) "units not set" else x@units))
  cat(sprintf("  lower: %s%s\n", paste(signif(x@lower[show], 5), collapse = ", "), if (n > 6L) ", ..." else ""))
  cat(sprintf("  upper: %s%s\n", paste(signif(x@upper[show], 5), collapse = ", "), if (n > 6L) ", ..." else ""))
  cat(sprintf("  level: %s   k: %s\n", if (is.na(x@level)) "not asserted" else format(x@level),
              if (is.na(x@k)) "-" else format(x@k)))
  if (!is.na(x@basis)) cat(sprintf("  basis: %s\n", x@basis))
  invisible(x)
}

#' The result of a stochastic propagation
#'
#' Returned by [uq_monte_carlo()], [uq_bootstrap()] and [uq_propagate()] with
#' `method = "monte_carlo"`. It is an S7 object with these properties, read
#' with `@`:
#'
#' - `id`, `units`: identifier and units.
#' - `estimate`: the deterministic output at the input estimates (the statistic on
#'   the original data, for a bootstrap).
#' - `mean`, `sd`: Monte Carlo mean and standard deviation, per output element.
#'   For a bootstrap `sd` is the bootstrap standard error.
#' - `samples`: the valid realisations (`NULL` when `keep = FALSE`).
#' - `n_requested`, `n_valid`, `n_invalid`: realisation counts. Invalid
#'   realisations are excluded from every summary and never replaced by zero.
#' - `batch_means`: mean of each batch, used for convergence assessment.
#' - `rng`: seed, generator kinds and stream scheme.
#' - `batch_size`, `method_id`, `inputs`, `limitations`, `notes`.
#'
#' Summarise with [uq_summary()], interval with [uq_bounds()], assess precision
#' with [uq_convergence()] and audit with [uq_provenance()].
#'
#' @name uq_result
#' @aliases uq_result-class
#' @seealso [uq_monte_carlo()], [uq_bounds()], [uq_convergence()]
NULL

.uq_result_class <- S7::new_class(
  "uq_result", package = "reach.uq",
  properties = list(
    id = S7::class_character,
    units = S7::class_character,
    estimate = S7::class_numeric,
    mean = S7::class_numeric,
    sd = S7::class_numeric,
    samples = S7::class_any,
    valid = S7::class_any,
    n_requested = S7::class_numeric,
    n_valid = S7::class_numeric,
    n_invalid = S7::class_numeric,
    batch_means = S7::class_any,
    rng = S7::class_list,
    batch_size = S7::class_numeric,
    method_id = S7::class_character,
    inputs = S7::class_character,
    limitations = S7::class_character,
    notes = S7::class_list
  ),
  validator = function(self) {
    m <- length(self@mean)
    if (length(self@sd) != m) return("@sd and @mean must have the same length")
    if (!is.null(self@samples)) {
      if (!is.matrix(self@samples) || ncol(self@samples) != m) return("@samples must be a matrix with one column per output element")
    }
    NULL
  }
)

S7::method(.s7_print, .uq_result_class) <- function(x, ...) {
  m <- length(x@mean)
  show <- seq_len(min(m, 6L))
  cat(sprintf("<uq_result> %s  method: %s  outputs: %d\n", x@id, x@method_id, m))
  cat(sprintf("  realisations: %d requested, %d valid, %d invalid\n",
              x@n_requested, x@n_valid, x@n_invalid))
  cat(sprintf("  mean: %s%s\n", paste(signif(x@mean[show], 5), collapse = ", "), if (m > 6L) ", ..." else ""))
  cat(sprintf("  sd:   %s%s\n", paste(signif(x@sd[show], 5), collapse = ", "), if (m > 6L) ", ..." else ""))
  cat(sprintf("  seed: %s  batch size: %s  samples kept: %s\n",
              format(x@rng$seed), format(x@batch_size), if (is.null(x@samples)) "no" else "yes"))
  invisible(x)
}

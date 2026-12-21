# ============================================================ #
# Tool:         provenance
# Description:  Provenance records and a normalised persistence representation
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Provenance of a quantity or result
#'
#' Returns what is needed to audit an uncertainty estimate: identifier, method
#' and version, inputs, the table of sources, the random-number record (for a
#' result), limitations and any supporting evidence recorded at construction.
#' It contains no timestamps, so identical calculations give identical records.
#'
#' @param x A [uq_quantity()] or `uq_result`.
#' @return A list.
#' @examples
#' uq_provenance(uq_quantity(1, u = 0.1, id = "x"))$sources
#' @export
uq_provenance <- function(x) {
  ver <- as.character(utils::packageVersion("reach.uq"))
  if (.is_q(x)) {
    src <- data.frame(source = c(colnames(x@loadings), names(x@independent)),
                      kind = c(rep("shared", ncol(x@loadings)),
                               rep("element-level", length(x@independent))),
                      stringsAsFactors = FALSE)
    return(list(id = x@id, class = "uq_quantity", n = length(x@estimate), units = x@units,
                distribution = x@distribution, bounds = x@bounds,
                method_id = x@method_id, method_version = x@method_version,
                package_version = ver, sources = src, evidence = x@provenance,
                applicability = x@applicability, limitations = x@limitations,
                components = vapply(x@components, function(k) k@component_id, character(1))))
  }
  if (.is_result(x)) {
    return(list(id = x@id, class = "uq_result", method_id = x@method_id, package_version = ver,
                inputs = x@inputs, rng = x@rng, n_requested = x@n_requested,
                n_valid = x@n_valid, n_invalid = x@n_invalid, batch_size = x@batch_size,
                limitations = x@limitations, notes = x@notes))
  }
  .abort("{.arg x} must be a uq_quantity or uq_result.", "uq_error_input")
}

#' Normalised persistence representation
#'
#' Splits a quantity into plain tables suitable for Parquet, Arrow or CSV, with
#' shared source definitions stored once, apart from the observation records. An
#' arbitrary S7 object is not reliably persisted without an explicit schema, so
#' this is the schema:
#'
#' - `observations`: `element`, `index`, `estimate`, `bias`, `units`.
#' - `sources`: one row per source: `source`, `kind`.
#' - `loadings`: long, sparse: `element`, `source`, `value` (non-zero only).
#' - `independent`: long: `element`, `source`, `amplitude`.
#' - `limitations`: `limitation`, one row each.
#' - `marginal`: `value`, the sorted draws of an empirical quantity.
#' - `meta`: quantity-level fields.
#'
#' `uq_from_tables()` rebuilds the estimate, the uncertainty, every source, the
#' marginal distribution and the limitations. The free-form provenance list and
#' the budget components have no table: store [uq_provenance()] beside these if
#' you need them. The original observation records of the data store are never
#' modified.
#'
#' @param x A [uq_quantity()].
#' @param tables A list from `uq_to_tables()`.
#' @return `uq_to_tables()` a list of data frames. `uq_from_tables()` a `uq_quantity`.
#' @examples
#' x <- uq_shared_source(uq_quantity(c(1, 2), u = 0.1, id = "x"), "zero", 0.2)
#' tb <- uq_to_tables(x)
#' all.equal(uq_standard(uq_from_tables(tb)), uq_standard(x))
#' @export
uq_to_tables <- function(x) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  n <- length(x@estimate)
  L <- x@loadings
  lo <- if (ncol(L)) {
    w <- which(L != 0 | is.na(L), arr.ind = TRUE)
    data.frame(element = w[, 1L], source = colnames(L)[w[, 2L]], value = L[w], stringsAsFactors = FALSE)
  } else data.frame(element = integer(), source = character(), value = numeric())
  ind <- do.call(rbind, c(list(data.frame(element = integer(), source = character(), amplitude = numeric())),
    lapply(names(x@independent), function(nm) {
      a <- x@independent[[nm]]
      k <- which(a != 0 | is.na(a))
      data.frame(element = k, source = nm, amplitude = a[k], stringsAsFactors = FALSE)
    })))
  list(
    observations = data.frame(element = seq_len(n),
                              index = if (is.null(x@index)) NA else x@index,
                              estimate = x@estimate, bias = rep_len(x@bias, n),
                              units = x@units, stringsAsFactors = FALSE),
    sources = data.frame(source = c(colnames(L), names(x@independent)),
                         kind = c(rep("shared", ncol(L)), rep("element-level", length(x@independent))),
                         stringsAsFactors = FALSE),
    loadings = lo, independent = ind,
    limitations = data.frame(limitation = x@limitations, stringsAsFactors = FALSE),
    marginal = data.frame(value = as.numeric(x@marginal$values)),
    meta = data.frame(id = x@id, distribution = x@distribution, lower = x@bounds[1L],
                      upper = x@bounds[2L], method_id = x@method_id,
                      method_version = x@method_version, applicability = x@applicability,
                      n = n, stringsAsFactors = FALSE))
}

#' @rdname uq_to_tables
#' @export
uq_from_tables <- function(tables) {
  obs <- tables$observations
  n <- nrow(obs)
  src <- tables$sources
  sh <- src$source[src$kind == "shared"]
  L <- matrix(0, n, length(sh), dimnames = list(NULL, sh))
  lo <- tables$loadings
  if (nrow(lo)) L[cbind(lo$element, match(lo$source, sh))] <- lo$value
  ind <- list()
  for (nm in src$source[src$kind == "element-level"]) {
    a <- numeric(n)
    r <- tables$independent[tables$independent$source == nm, ]
    a[r$element] <- r$amplitude
    ind[[nm]] <- a
  }
  m <- tables$meta
  idx <- if (all(is.na(obs$index))) NULL else obs$index
  .new_quantity(id = m$id, estimate = obs$estimate, units = obs$units[1L],
                loadings = if (length(sh)) L else NULL, independent = ind,
                distribution = m$distribution, bounds = c(m$lower, m$upper),
                bias = obs$bias, index = idx, method_id = m$method_id,
                method_version = m$method_version, applicability = m$applicability,
                marginal = if (NROW(tables$marginal)) list(values = tables$marginal$value) else list(),
                limitations = as.character(tables$limitations$limitation))
}

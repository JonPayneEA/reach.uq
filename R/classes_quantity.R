# ============================================================ #
# Tool:         classes_quantity
# Description:  uq_quantity: an uncertain scalar or vector held as loadings on
#               named independent standard-normal sources, plus a diagonal
#               independent part. Internal linear algebra on that form.
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

# Representation -------------------------------------------------------------
#
#   x_i = estimate_i + sum_k loadings[i, k] * z_k + sum_id amp_id[i] * e_id,i
#
# z_k: one standard-normal variable per loadings column, matched by column
#      name across quantities. Same name, same variable.
# e_id,i: one standard-normal variable per (id, element), element-specific.
#
# A length-one quantity never carries an independent part: it is moved into a
# loadings column named by its id, so a scalar parameter keeps one identity
# whether it is used once or recycled across a series. Element i of a longer
# independent part is named "<id>::<i>" whenever it is converted to a column.
# In a joint vector the elements sit at an offset: the part is then stored as
# "<id><<+k>>", and its element i is named "<id>::<i-k>", so it stays the same
# variable as in the original series. .new_quantity() moves an amplitude into a
# column when both name one variable, so no variable is ever held twice.

.idio_split <- function(nm) {
  k <- regmatches(nm, regexec("^(.*)<<\\+([0-9]+)>>$", nm))[[1L]]
  if (length(k)) list(id = k[2L], off = as.integer(k[3L])) else list(id = nm, off = 0L)
}

.idio_shift <- function(nm, by) {
  s <- .idio_split(nm)
  off <- s$off + as.integer(by)
  if (off == 0L) s$id else sprintf("%s<<+%d>>", s$id, off)
}

# How an independent part is shown to a reader.
.idio_label <- function(nm) {
  vapply(nm, function(k) {
    s <- .idio_split(k)
    if (s$off) sprintf("%s (element-level, from position %d)", s$id, s$off + 1L) else paste0(s$id, " (element-level)")
  }, character(1), USE.NAMES = FALSE)
}

# Source names of elements `pos` of the independent part `nm`.
.idio_names <- function(nm, pos) {
  s <- .idio_split(nm)
  paste0(s$id, "::", pos - s$off)
}

# One variable, one place: where a loadings column and an independent part name
# the same element-level variable, add the amplitude to the column.
.absorb_idio <- function(loadings, independent) {
  cn <- colnames(loadings)
  hit <- grep("::[0-9]+$", cn)
  if (!length(hit) || !length(independent)) return(list(loadings = loadings, independent = independent))
  base <- sub("::[0-9]+$", "", cn[hit])
  elem <- as.integer(sub("^.*::", "", cn[hit]))
  for (nm in names(independent)) {
    s <- .idio_split(nm)
    row <- elem + s$off
    use <- which(base == s$id & row <= nrow(loadings))
    if (!length(use)) next
    at <- cbind(row[use], hit[use])
    loadings[at] <- loadings[at] + independent[[nm]][row[use]]
    independent[[nm]][row[use]] <- 0
  }
  list(loadings = loadings, independent = independent)
}

.uq_quantity_class <- S7::new_class(
  "uq_quantity", package = "reach.uq",
  properties = list(
    id = S7::class_character,
    estimate = S7::class_numeric,
    units = S7::class_character,
    loadings = S7::class_any,
    independent = S7::class_list,
    distribution = S7::class_character,
    bounds = S7::class_numeric,
    marginal = S7::class_list,
    bias = S7::class_numeric,
    index = S7::class_any,
    components = S7::class_list,
    method_id = S7::class_character,
    method_version = S7::class_character,
    provenance = S7::class_list,
    applicability = S7::class_character,
    limitations = S7::class_character
  ),
  validator = function(self) {
    n <- length(self@estimate)
    if (length(self@id) != 1L || is.na(self@id) || !nzchar(self@id)) {
      return("@id must be a non-empty string")
    }
    if (length(self@units) != 1L) return("@units must have length 1")
    L <- self@loadings
    if (!is.matrix(L) || !is.numeric(L)) return("@loadings must be a numeric matrix")
    if (nrow(L) != n) return(sprintf("@loadings has %d rows, expected %d", nrow(L), n))
    if (ncol(L) > 0L) {
      cn <- colnames(L)
      if (is.null(cn) || anyNA(cn) || any(!nzchar(cn)) || anyDuplicated(cn)) {
        return("@loadings columns need unique, non-empty source names")
      }
    }
    ind <- self@independent
    if (length(ind) && (is.null(names(ind)) || anyDuplicated(names(ind)))) {
      return("@independent must be a named list with unique names")
    }
    for (a in ind) {
      if (!is.numeric(a) || length(a) != n) return("@independent amplitudes must be numeric, one per element")
    }
    if (n == 1L && length(ind)) return("a length-one quantity may not carry an independent part")
    if (length(self@bounds) != 2L || isTRUE(self@bounds[1L] > self@bounds[2L])) {
      return("@bounds must be c(lower, upper) with lower <= upper")
    }
    if (!length(self@bias) %in% c(1L, n)) return("@bias must have length 1 or one per element")
    if (!self@distribution %in% c("normal", "lognormal", "uniform", "triangular", "empirical")) {
      return("@distribution must be normal, lognormal, uniform, triangular or empirical")
    }
    NULL
  }
)

.new_quantity <- function(id, estimate, units = NA_character_, loadings = NULL,
                          independent = list(), distribution = "normal",
                          bounds = c(-Inf, Inf), marginal = list(), bias = 0,
                          index = NULL, components = list(),
                          method_id = NA_character_, method_version = NA_character_,
                          provenance = list(), applicability = NA_character_,
                          limitations = character()) {
  n <- length(estimate)
  if (is.null(loadings)) loadings <- matrix(0, n, 0L)
  if (n > 1L) {
    one <- .absorb_idio(loadings, independent)
    loadings <- one$loadings
    independent <- one$independent
  }
  independent <- independent[vapply(independent, function(a) any(is.na(a) | a != 0), logical(1))]
  if (n == 1L && length(independent)) {
    extra <- matrix(unlist(independent, use.names = FALSE), nrow = 1L,
                    dimnames = list(NULL, names(independent)))
    loadings <- .merge_cols(list(loadings, extra), 1L)
    independent <- list()
  }
  if (ncol(loadings)) {
    keep <- vapply(seq_len(ncol(loadings)), function(j) {
      col <- loadings[, j]
      any(is.na(col) | col != 0)
    }, logical(1))
    loadings <- loadings[, keep, drop = FALSE]
  }
  if (!ncol(loadings)) loadings <- matrix(0, n, 0L)
  .uq_quantity_class(
    id = id, estimate = as.numeric(estimate), units = as.character(units),
    loadings = loadings, independent = independent, distribution = distribution,
    bounds = as.numeric(bounds), marginal = marginal, bias = as.numeric(bias),
    index = index, components = components, method_id = as.character(method_id),
    method_version = as.character(method_version), provenance = provenance,
    applicability = as.character(applicability), limitations = as.character(limitations)
  )
}

# Sum matrices that share row count, matching columns by name.
.merge_cols <- function(mats, n) {
  mats <- mats[vapply(mats, ncol, 1L) > 0L]
  if (!length(mats)) return(matrix(0, n, 0L))
  nms <- unique(unlist(lapply(mats, colnames), use.names = FALSE))
  out <- matrix(0, n, length(nms), dimnames = list(NULL, nms))
  for (m in mats) {
    idx <- match(colnames(m), nms)
    out[, idx] <- out[, idx] + m
  }
  out
}

# Element-specific independent part -> loadings columns for the rows in W's
# support. W is m x n; the result is m x (nonzero columns), named "<id>::<i>".
.idio_cols <- function(amp, id, W) {
  amp[is.na(amp)] <- 0
  nz <- which(amp != 0 & colSums(abs(W)) > 0)
  if (!length(nz)) return(matrix(0, nrow(W), 0L))
  out <- W[, nz, drop = FALSE] * rep(amp[nz], each = nrow(W))
  colnames(out) <- .idio_names(id, nz)
  out
}

.variance <- function(x) {
  n <- length(x@estimate)
  L <- x@loadings
  v <- if (ncol(L)) unname(rowSums(L^2)) else numeric(n)
  for (a in x@independent) v <- v + unname(a)^2
  v[is.na(x@estimate)] <- NA_real_
  v
}

# Reduce x by a linear map W (m x n). Matrix-free in the covariance: cost is
# O(m * n * k), never n x n.
.reduce <- function(x, W, id, units = NA_character_, na.rm = FALSE, estimate = NULL) {
  n <- length(x@estimate)
  W <- if (is.matrix(W)) W else matrix(W, nrow = 1L)
  if (ncol(W) != n) .abort("Weights have {ncol(W)} columns but {.arg x} has {n} elements.", "uq_error_length")
  na_in <- is.na(x@estimate)
  if (na.rm && any(na_in)) {
    W[, na_in] <- 0
  }
  est0 <- x@estimate
  est0[na_in] <- 0
  L0 <- x@loadings
  L0[na_in, ] <- 0
  out_na <- (abs(W) > 0) %*% na_in > 0
  est <- as.numeric(W %*% est0)
  est[out_na] <- NA_real_
  Ld <- if (ncol(L0)) W %*% L0 else matrix(0, nrow(W), 0L)
  if (ncol(L0)) colnames(Ld) <- colnames(L0)
  parts <- list(Ld)
  for (nm in names(x@independent)) {
    a <- x@independent[[nm]]
    a[na_in] <- 0
    parts <- c(parts, list(.idio_cols(a, nm, W)))
  }
  L <- .merge_cols(parts, nrow(W))
  bias <- as.numeric(W %*% rep_len(x@bias, n))
  lim <- x@limitations
  if (na.rm && any(na_in)) {
    lim <- c(lim, sprintf("%d missing element(s) dropped from the reduction (na.rm = TRUE)", sum(na_in)))
  }
  if (is.null(estimate)) estimate <- est
  .new_quantity(id = id, estimate = estimate, units = units, loadings = L, bias = bias,
                provenance = list(inputs = x@id, method = "linear_reduction"),
                method_id = "linear_reduction", limitations = lim)
}

# Elementwise linear combination with (possibly vector) coefficients.
.lincomb <- function(qs, cf, id, units = NA_character_, estimate = NULL, const = 0,
                     method_id = "linear_combination", provenance = list()) {
  ns <- vapply(qs, function(q) length(q@estimate), 1L)
  n <- max(ns)
  if (any(ns != 1L & ns != n)) {
    .abort("Inputs have incompatible lengths: {.val {unique(ns)}}. Lengths must be equal or one.",
           "uq_error_length")
  }
  cf <- lapply(cf, function(cc) {
    if (length(cc) == 1L) rep(cc, n) else if (length(cc) == n) cc else
      .abort("A coefficient has length {length(cc)}, expected 1 or {n}.", "uq_error_length")
  })
  est_in <- Map(function(q, cc) cc * rep_len(q@estimate, n), qs, cf)
  est <- Reduce(`+`, est_in) + const
  if (is.null(estimate)) estimate <- est
  mats <- list()
  indep <- list()
  for (j in seq_along(qs)) {
    q <- qs[[j]]
    L <- q@loadings
    if (ns[j] == 1L && n > 1L) L <- L[rep(1L, n), , drop = FALSE]
    if (ncol(L)) {
      Lj <- L * cf[[j]]
      colnames(Lj) <- colnames(q@loadings)
      mats <- c(mats, list(Lj))
    }
    for (nm in names(q@independent)) {
      a <- q@independent[[nm]] * cf[[j]]
      indep[[nm]] <- if (is.null(indep[[nm]])) a else indep[[nm]] + a
    }
  }
  bias <- Reduce(`+`, Map(function(q, cc) cc * rep_len(q@bias, n), qs, cf))
  big <- which(ns == n)[1L]
  .new_quantity(
    id = id, estimate = estimate, units = units, loadings = .merge_cols(mats, n),
    independent = indep, bias = bias, index = qs[[big]]@index,
    provenance = c(list(inputs = vapply(qs, function(q) q@id, character(1))), provenance),
    method_id = method_id,
    limitations = unique(unlist(lapply(qs, function(q) q@limitations)))
  )
}

.pick_units <- function(qs, allow_mixed = FALSE) {
  u <- unique(stats::na.omit(vapply(qs, function(q) q@units, character(1))))
  if (length(u) > 1L && !allow_mixed) {
    .abort(c("Quantities have different units: {.val {u}}.",
             i = "Convert with {.fn uq_convert} first."), "uq_error_units")
  }
  if (length(u)) u[[1L]] else NA_character_
}

# Constructors ---------------------------------------------------------------

#' Construct an uncertain quantity
#'
#' A quantity is a reference estimate and an uncertainty model. `u` is required:
#' write `u = 0` to state that a quantity is exact. Omitting it is an error,
#' because missing evidence is not zero uncertainty.
#'
#' With only `u`, the elements are independent and each carries standard
#' uncertainty `u`. Give `correlation` or `covariance` to describe dependence
#' between elements. Add a source shared with other quantities with
#' [uq_shared_source()].
#'
#' **Identity.** Quantities that share a source identifier share the underlying
#' random variable. The `id` of a quantity names its own independent part. Give
#' explicit, stable `id`s to anything that must keep its identity across
#' sessions or be matched in another package.
#'
#' **Covariance validation.** A supplied `correlation` or `covariance` must be
#' finite, symmetric within `tol`, positive semidefinite within `tol`, and (for
#' correlation) have a unit diagonal. An invalid matrix is rejected. Nothing is
#' repaired silently. A valid singular matrix, such as perfect correlation, is
#' accepted and factorised exactly to its numerical rank.
#'
#' **Missing values.** An `NA` estimate gives `NA` standard uncertainty and
#' propagates as `NA`. It never becomes zero.
#'
#' @param estimate Numeric reference estimate (vector or scalar).
#' @param u Standard uncertainty: length one or one per element, non-negative.
#'   Not needed when `covariance` is given.
#' @param id Stable identifier. Generated for the session when `NULL`.
#' @param units Physical units, as text.
#' @param correlation A correlation matrix, or one number for equicorrelation
#'   between all elements.
#' @param covariance A covariance matrix in squared units. Replaces `u`.
#' @param distribution Marginal distribution used by [uq_sample()] and Monte
#'   Carlo propagation: `"normal"`, `"lognormal"`, `"uniform"` or
#'   `"triangular"`. The mean is `estimate` and the standard deviation is the
#'   standard uncertainty. Dependence between elements is imposed through a
#'   Gaussian copula.
#' @param bounds Physical bounds `c(lower, upper)`. Sampling truncates the
#'   stated distribution by inverse-CDF transformation, not by clipping. The sample mean then differs a little from
#'   `estimate`. That effect is a property of the bounds, not an error.
#' @param bias Estimated systematic error, kept apart from the estimate.
#' @param index Optional time or space index, one per element.
#' @param method_id,method_version Method that produced the uncertainty.
#' @param applicability Conditions under which the model applies.
#' @param provenance A list of supporting evidence.
#' @param limitations Known limitations, as text.
#' @param tol Tolerance for covariance validation.
#' @return A `uq_quantity`.
#' @seealso [uq_shared_source()], [uq_from_budget()], [uq_standard()]
#' @examples
#' x <- uq_quantity(c(10, 20), u = c(2, 3), id = "x")
#' uq_standard(x)
#' # Perfectly correlated elements: the uncertainty of a sum is the sum of the u.
#' y <- uq_quantity(c(10, 20), u = c(2, 3), correlation = 1, id = "y")
#' uq_standard(uq_weighted_sum(y, c(1, 1)))
#' @export
uq_quantity <- function(estimate, u, id = NULL, units = NA_character_,
                        correlation = NULL, covariance = NULL,
                        distribution = c("normal", "lognormal", "uniform", "triangular"),
                        bounds = c(-Inf, Inf), bias = 0, index = NULL,
                        method_id = NA_character_, method_version = NA_character_,
                        applicability = NA_character_, provenance = list(),
                        limitations = character(), tol = 1e-8) {
  distribution <- match.arg(distribution)
  .check_numeric(estimate, "estimate")
  n <- length(estimate)
  if (n < 1L) .abort("{.arg estimate} must have at least one element.", "uq_error_input")
  if (is.null(id)) id <- .auto_id()
  if (!is.null(covariance) && !is.null(correlation)) {
    .abort("Give {.arg covariance} or {.arg correlation}, not both.", "uq_error_input")
  }
  if (!is.null(covariance)) {
    uq_cov_validate(covariance, tol = tol)
    if (nrow(covariance) != n) .abort("{.arg covariance} must be {n} x {n}.", "uq_error_length")
    u <- sqrt(diag(covariance))
  } else {
    if (missing(u)) {
      .abort(c("{.arg u} is required.",
               i = "Write {.code u = 0} to state that a quantity is exact. Missing evidence is not zero."),
             "uq_error_input")
    }
    .check_numeric(u, "u")
    if (!length(u) %in% c(1L, n)) .abort("{.arg u} must have length 1 or {n}.", "uq_error_length")
    u <- rep_len(u, n)
    if (any(u[!is.na(estimate)] < 0 | !is.finite(u[!is.na(estimate)]))) {
      .abort("{.arg u} must be finite and non-negative.", "uq_error_input")
    }
  }
  if (distribution == "lognormal" && any(estimate[!is.na(estimate)] <= 0)) {
    .abort("A lognormal quantity needs a positive estimate.", "uq_error_input")
  }
  units <- as.character(units)
  loadings <- NULL
  independent <- list()
  prov <- provenance
  if (!is.null(correlation) || !is.null(covariance)) {
    if (is.null(covariance)) {
      R <- if (length(correlation) == 1L) {
        lo <- if (n > 1L) -1 / (n - 1) else -1
        if (correlation < lo - tol || correlation > 1 + tol) {
          .abort("Equicorrelation must lie in [{signif(lo, 3)}, 1] for {n} elements.", "uq_error_covariance")
        }
        matrix(correlation, n, n) + diag(1 - correlation, n)
      } else {
        correlation
      }
      uq_cov_validate(R, tol = tol, unit_diagonal = TRUE)
      if (nrow(R) != n) .abort("{.arg correlation} must be {n} x {n}.", "uq_error_length")
      covariance <- u * R * rep(u, each = n)
    }
    fac <- .factorise(covariance, tol = tol)
    loadings <- fac$loadings
    if (ncol(loadings)) colnames(loadings) <- paste0(id, ":corr", seq_len(ncol(loadings)))
    prov$factorisation <- fac$record
  } else {
    independent <- stats::setNames(list(u), id)
  }
  .new_quantity(
    id = id, estimate = estimate, units = units, loadings = loadings,
    independent = independent, distribution = distribution, bounds = bounds,
    bias = bias, index = index, method_id = method_id, method_version = method_version,
    provenance = prov, applicability = applicability, limitations = limitations
  )
}

#' Add a shared uncertainty source to a quantity
#'
#' Adds a systematic component that is the same random variable wherever the
#' same `source_id` appears. For example a gauge-zero error:
#' \deqn{h^*_t = h_t + \delta + \epsilon_t,\quad
#'       \mathrm{Cov}(h^*_i, h^*_j) = u_\delta^2 \ (i \ne j)}
#' Two quantities given the same `source_id` are perfectly correlated through
#' it, and the correlation survives every later combination. A shared source
#' does not diminish as elements accumulate: summing \eqn{N} elements with one
#' shared additive error gives \eqn{u = N u_\delta}, against \eqn{\sqrt{N} u}
#' for independent errors.
#'
#' The amplitude is the same `u` for every element it covers. With
#' `relative = TRUE` it is `u * abs(estimate)`, a proportional error such as a
#' persistent undercatch fraction.
#'
#' @param x A [uq_quantity()].
#' @param source_id Identifier of the shared source. Must not end in `::<digits>`.
#' @param u Standard uncertainty of the shared source, in the units of `x`
#'   (or a fraction when `relative = TRUE`). Length one or one per element.
#' @param groups Optional vector, one per element. Elements in the same group
#'   share one draw. Different groups are independent draws, for example one
#'   datum error per rating applicability period.
#' @param relative Scale the amplitude by `abs(estimate)`.
#' @return A `uq_quantity` with the source added.
#' @examples
#' h <- uq_quantity(c(1.2, 1.4, 1.9), u = 0.002, id = "stage")
#' h <- uq_shared_source(h, "gauge_zero", u = 0.005)
#' round(uq_covariance(h), 6)
#' @export
uq_shared_source <- function(x, source_id, u, groups = NULL, relative = FALSE) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  .check_source_id(source_id)
  n <- length(x@estimate)
  .check_numeric(u, "u", finite = TRUE)
  if (any(u < 0)) .abort("{.arg u} must be non-negative.", "uq_error_input")
  if (!length(u) %in% c(1L, n)) .abort("{.arg u} must have length 1 or {n}.", "uq_error_length")
  amp <- rep_len(u, n)
  if (relative) amp <- amp * abs(x@estimate)
  cols <- list()
  if (is.null(groups)) {
    cols[[source_id]] <- amp
  } else {
    if (length(groups) != n) .abort("{.arg groups} must have one entry per element.", "uq_error_length")
    for (g in unique(groups)) {
      cols[[paste0(source_id, "[", g, "]")]] <- amp * (groups == g)
    }
  }
  M <- do.call(cbind, cols)
  colnames(M) <- names(cols)
  L <- .merge_cols(list(x@loadings, M), n)
  .new_quantity(
    id = x@id, estimate = x@estimate, units = x@units, loadings = L,
    independent = x@independent, distribution = x@distribution, bounds = x@bounds,
    marginal = x@marginal, bias = x@bias, index = x@index, components = x@components,
    method_id = x@method_id, method_version = x@method_version,
    provenance = x@provenance, applicability = x@applicability,
    limitations = x@limitations
  )
}

.check_source_id <- function(source_id) {
  if (!is.character(source_id) || length(source_id) != 1L || is.na(source_id) || !nzchar(source_id)) {
    .abort("{.arg source_id} must be a non-empty string.", "uq_error_input")
  }
  if (grepl("::[0-9]+$", source_id)) {
    .abort("{.arg source_id} may not end in {.code ::<digits>}: that form is reserved for element-level sources.",
           "uq_error_input")
  }
  invisible(source_id)
}

#' Select elements of an uncertain series
#'
#' Subsetting keeps every source, including the element-level ones, so two
#' elements taken from one series stay correctly correlated and an element
#' subtracted from itself gives zero. Element-level independent parts become
#' named sources (`"<id>::<position>"`), which needs an `m x m` block for `m`
#' selected elements. For large windows use [uq_weighted_sum()] or
#' [uq_integrate()] with zero weights outside the window instead.
#'
#' @param x A [uq_quantity()].
#' @param i Integer, logical or negative index.
#' @param id Identifier of the result.
#' @param max_elements Largest selection allowed.
#' @return A `uq_quantity`.
#' @examples
#' q <- uq_quantity(c(5, 9, 6), u = 1, id = "series")
#' rise <- uq_difference(uq_subset(q, 2), uq_subset(q, 1))
#' uq_standard(rise)
#' @export
uq_subset <- function(x, i, id = NULL, max_elements = 5000L) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  n <- length(x@estimate)
  idx <- seq_len(n)[i]
  if (anyNA(idx)) .abort("{.arg i} selects elements that do not exist.", "uq_error_input")
  m <- length(idx)
  if (m > max_elements) {
    .abort(c("Selecting {m} elements exceeds {.arg max_elements} = {max_elements}.",
             i = "Use {.fn uq_weighted_sum} or {.fn uq_integrate} with zero weights outside the window."),
           "uq_error_size")
  }
  W <- matrix(0, m, n)
  W[cbind(seq_len(m), idx)] <- 1
  out <- .reduce(x, W, id = if (is.null(id)) paste0(x@id, "[sub]") else id, units = x@units)
  .new_quantity(
    id = out@id, estimate = x@estimate[idx], units = x@units, loadings = out@loadings,
    distribution = x@distribution, bounds = x@bounds, marginal = x@marginal,
    bias = rep_len(x@bias, n)[idx], index = if (is.null(x@index)) NULL else x@index[idx],
    components = x@components, method_id = x@method_id, method_version = x@method_version,
    provenance = x@provenance, applicability = x@applicability, limitations = x@limitations
  )
}

#' Join quantities into one joint vector
#'
#' Concatenates quantities so they can be propagated together. Shared sources
#' are aligned by name, so dependence between the inputs is preserved. Every
#' element keeps its identity: an element of the joint vector is the same random
#' variable as the element it came from, so the two cancel when subtracted, and a
#' quantity that appears twice is perfectly correlated with itself.
#'
#' @param ... Quantities, optionally named.
#' @param id Identifier of the joint quantity.
#' @return A `uq_quantity` whose elements are those of the inputs in order.
#' @examples
#' a <- uq_quantity(1, u = 0.1, id = "a")
#' b <- uq_quantity(2, u = 0.2, id = "b")
#' uq_standard(uq_combine(a, b))
#' @export
uq_combine <- function(..., id = NULL) {
  qs <- list(...)
  if (length(qs) == 1L && is.list(qs[[1L]]) && !.is_q(qs[[1L]])) qs <- qs[[1L]]
  if (!length(qs) || !all(vapply(qs, .is_q, logical(1)))) {
    .abort("{.fn uq_combine} needs uq_quantity inputs.", "uq_error_input")
  }
  ns <- vapply(qs, function(q) length(q@estimate), 1L)
  off <- c(0L, cumsum(ns))
  N <- sum(ns)
  mats <- list()
  indep <- list()
  for (j in seq_along(qs)) {
    q <- qs[[j]]
    rows <- off[j] + seq_len(ns[j])
    if (ncol(q@loadings)) {
      M <- matrix(0, N, ncol(q@loadings), dimnames = list(NULL, colnames(q@loadings)))
      M[rows, ] <- q@loadings
      mats <- c(mats, list(M))
    }
    for (nm in names(q@independent)) {
      key <- .idio_shift(nm, off[j])
      full <- if (is.null(indep[[key]])) numeric(N) else indep[[key]]
      full[rows] <- full[rows] + q@independent[[nm]]
      indep[[key]] <- full
    }
  }
  .new_quantity(
    id = if (is.null(id)) .auto_id("joint") else id,
    estimate = unlist(lapply(qs, function(q) q@estimate)),
    units = .pick_units(qs, allow_mixed = TRUE),
    loadings = .merge_cols(mats, N), independent = indep,
    bias = unlist(lapply(qs, function(q) rep_len(q@bias, length(q@estimate)))),
    provenance = list(inputs = vapply(qs, function(q) q@id, character(1)), method = "combine"),
    limitations = unique(unlist(lapply(qs, function(q) q@limitations)))
  )
}

#' Convert units or shift a quantity by constants
#'
#' Applies \eqn{y = a x + b}. Uncertainty scales by \eqn{|a|}; the offset
#' \eqn{b} changes the estimate only. Use it for unit conversion (`factor`
#' only) and for datum changes.
#'
#' @param x A [uq_quantity()].
#' @param factor Multiplicative factor \eqn{a}, applied to the estimate and the uncertainty.
#' @param offset Additive constant \eqn{b}.
#' @param units Units of the result.
#' @return A `uq_quantity`.
#' @examples
#' h_mm <- uq_quantity(1500, u = 2, units = "mm", id = "h")
#' uq_standard(uq_convert(h_mm, 0.001, units = "m"))
#' @export
uq_convert <- function(x, factor = 1, offset = 0, units = x@units) {
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  .check_numeric(factor, "factor", finite = TRUE)
  .lincomb(list(x), list(factor), id = paste0(x@id, "[conv]"), units = units, const = offset,
           method_id = "unit_conversion")
}

.format_quantity <- function(x, digits = 4, max_show = 6) {
  n <- length(x@estimate)
  u <- uq_standard(x)
  show <- seq_len(min(n, max_show))
  est <- paste(signif(x@estimate[show], digits), collapse = ", ")
  uu <- paste(signif(u[show], digits), collapse = ", ")
  src <- c(colnames(x@loadings), if (length(x@independent)) .idio_label(names(x@independent)))
  c(sprintf("<uq_quantity> %s  [%s]  n = %d", x@id, if (is.na(x@units)) "units not set" else x@units, n),
    sprintf("  estimate: %s%s", est, if (n > max_show) ", ..." else ""),
    sprintf("  standard uncertainty: %s%s", uu, if (n > max_show) ", ..." else ""),
    sprintf("  distribution: %s%s", x@distribution,
            if (any(is.finite(x@bounds))) sprintf("  bounds: [%g, %g]", x@bounds[1L], x@bounds[2L]) else ""),
    sprintf("  sources: %d", length(src)),
    if (length(x@limitations)) sprintf("  limitations: %d recorded", length(x@limitations)))
}

S7::method(.s7_print, .uq_quantity_class) <- function(x, ...) {
  cat(.format_quantity(x), sep = "\n")
  invisible(x)
}

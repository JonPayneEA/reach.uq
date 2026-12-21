# ============================================================ #
# Tool:         covariance
# Description:  Covariance and correlation validation and construction;
#               factorisation to loadings; dense extraction with a size guard;
#               kernel-based temporal and spatial dependence in low-rank form
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Validate a covariance or correlation matrix
#'
#' Checks that a matrix is finite, square, symmetric within tolerance and
#' positive semidefinite within tolerance. Optionally checks a unit diagonal
#' (a correlation matrix). **The matrix is never altered.** An invalid matrix
#' is rejected with a condition of class `uq_error_covariance`. Any numerical
#' adjustment a caller wants must be made explicitly, and recorded by the caller.
#'
#' The tests do not depend on the units. Symmetry and positive semidefiniteness
#' are tested on the matrix scaled to a unit diagonal, \eqn{R = D^{-1} S D^{-1}}
#' with \eqn{D} the standard deviations: \eqn{\max|R - R^T| \le tol} and
#' \eqn{\lambda_{min}(R) \ge -tol \cdot \lambda_{max}(R)}. A negative variance, or
#' a zero variance with a non-zero covariance, is invalid.
#'
#' @param S A numeric matrix.
#' @param tol Relative tolerance.
#' @param unit_diagonal Require a diagonal of one within `tol`, and entries in
#'   \eqn{[-1, 1]}.
#' @param action `"error"` to abort on failure, `"report"` to return the
#'   outcome without aborting.
#' @return Invisibly, a list with `valid`, `min_eigenvalue` and `max_asymmetry`
#'   (both of the matrix as supplied) and `issues`.
#' @examples
#' uq_cov_validate(matrix(c(4, 6, 6, 9), 2))   # singular but valid
#' uq_cov_validate(matrix(c(1, 2, 2, 1), 2), action = "report")$valid
#' @export
uq_cov_validate <- function(S, tol = 1e-8, unit_diagonal = FALSE, action = c("error", "report")) {
  action <- match.arg(action)
  issues <- character()
  min_eig <- NA_real_
  asym <- NA_real_
  if (!is.matrix(S) || !is.numeric(S) || nrow(S) != ncol(S)) {
    issues <- "not a square numeric matrix"
  } else if (anyNA(S) || any(!is.finite(S))) {
    issues <- "contains non-finite values"
  } else {
    asym <- max(abs(S - t(S)))
    v <- diag(S)
    pos <- v > 0
    d <- ifelse(pos, sqrt(pmax(v, 0)), 1)
    R <- S / d / rep(d, each = nrow(S))
    if (any(v < 0)) issues <- c(issues, "negative variance on the diagonal")
    if (any(S[!pos, ] != 0 & col(S)[!pos, ] != row(S)[!pos, ]) ||
        any(S[, !pos] != 0 & col(S)[, !pos] != row(S)[, !pos])) {
      issues <- c(issues, "zero variance with a non-zero covariance")
    }
    if (max(abs(R - t(R))) > tol) issues <- c(issues, sprintf("not symmetric (max asymmetry %.3g)", asym))
    if (unit_diagonal) {
      if (any(abs(diag(S) - 1) > tol)) issues <- c(issues, "diagonal is not one")
      if (any(abs(S) > 1 + tol)) issues <- c(issues, "entries outside [-1, 1]")
    }
    min_eig <- min(eigen((S + t(S)) / 2, symmetric = TRUE, only.values = TRUE)$values)
    ev <- eigen((R + t(R)) / 2, symmetric = TRUE, only.values = TRUE)$values
    if (min(ev) < -tol * max(abs(ev))) {
      issues <- c(issues, sprintf("not positive semidefinite (smallest eigenvalue %.3g)", min_eig))
    }
  }
  out <- list(valid = !length(issues), min_eigenvalue = min_eig, max_asymmetry = asym, issues = issues)
  if (!out$valid && action == "error") {
    .abort(c("Invalid covariance matrix: {paste(issues, collapse = '; ')}.",
             i = "The matrix was not altered. Repair it explicitly if that is justified."),
           "uq_error_covariance")
  }
  invisible(out)
}

#' Build a covariance matrix from standard uncertainties and correlation
#'
#' \deqn{\Sigma = D R D}
#' with \eqn{D} the diagonal matrix of standard uncertainties and \eqn{R} a
#' correlation matrix. The result is validated with [uq_cov_validate()].
#'
#' @param sd Standard uncertainties.
#' @param cor Correlation matrix, or one number for equicorrelation.
#' @param tol Validation tolerance.
#' @return A covariance matrix in squared units of `sd`.
#' @examples
#' uq_cov_from_cor(c(2, 3), 0.5)
#' @export
uq_cov_from_cor <- function(sd, cor, tol = 1e-8) {
  .check_numeric(sd, "sd", finite = TRUE)
  if (any(sd < 0)) .abort("{.arg sd} must be non-negative.", "uq_error_input")
  n <- length(sd)
  R <- if (length(cor) == 1L && n > 1L) matrix(cor, n, n) + diag(1 - cor, n) else as.matrix(cor)
  if (nrow(R) != n) .abort("{.arg cor} must be {n} x {n}.", "uq_error_length")
  uq_cov_validate(R, tol = tol, unit_diagonal = TRUE)
  S <- sd * R * rep(sd, each = n)
  uq_cov_validate(S, tol = tol)
  S
}

# Eigen-factorise a valid covariance into loadings L with L L' = S. The
# decomposition is of the correlation matrix, so neither the units nor elements
# of very different size decide what is kept. Eigenvalues inside the validation
# tolerance are dropped; the resulting maximum absolute error is recorded, not
# hidden.
.factorise <- function(S, tol = 1e-8) {
  S <- (S + t(S)) / 2
  d <- sqrt(pmax(diag(S), 0))
  inv <- ifelse(d > 0, 1 / d, 0)
  e <- eigen(inv * S * rep(inv, each = nrow(S)), symmetric = TRUE)
  lam <- e$values
  keep <- lam > tol * max(lam)
  L <- d * (e$vectors[, keep, drop = FALSE] %*% diag(sqrt(lam[keep]), sum(keep)))
  err <- if (sum(keep)) max(abs(L %*% t(L) - S)) else max(abs(S))
  list(loadings = L,
       record = list(method = "eigen", rank = sum(keep), n = nrow(S),
                     retained_variance_fraction = if (sum(lam[lam > 0]) > 0) sum(lam[keep]) / sum(lam[lam > 0]) else 1,
                     max_abs_error = err, tolerance = tol))
}

# Loadings for every source, with element-level parts expanded to columns.
.full_loadings <- function(x) {
  n <- length(x@estimate)
  mats <- list(x@loadings)
  for (nm in names(x@independent)) {
    a <- x@independent[[nm]]
    at <- which(is.na(a) | a != 0)
    M <- matrix(0, n, length(at), dimnames = list(NULL, .idio_names(nm, at)))
    M[cbind(at, seq_along(at))] <- a[at]
    mats <- c(mats, list(M))
  }
  .merge_cols(mats, n)
}

#' Dense covariance between uncertain quantities
#'
#' Builds the dense covariance (or correlation) matrix of `x`, or the
#' cross-covariance between `x` and `y`. Dense matrices do not scale: a
#' ten-year 15-minute record has about 350,000 timesteps and a dense double
#' covariance needs about 980 GB. This function refuses sizes above `max_n`.
#' For long series use [uq_weighted_sum()], [uq_integrate()] or [uq_propagate()],
#' which work from the loadings and never form the matrix.
#'
#' Covariance arises only through shared sources, which is why cross-covariance
#' between independent quantities is exactly zero and between quantities built
#' on one source is the product of their loadings.
#'
#' @param x A [uq_quantity()].
#' @param y An optional second [uq_quantity()].
#' @param scale `"covariance"` or `"correlation"` (needs `y = NULL`).
#' @param max_n Largest `length(x) * length(y)` accepted, as a square size.
#' @return A matrix.
#' @examples
#' x <- uq_quantity(c(1, 2), u = c(1, 2), id = "x")
#' x <- uq_shared_source(x, "bias", 0.5)
#' uq_covariance(x)
#' uq_covariance(x, scale = "correlation")
#' @export
uq_covariance <- function(x, y = NULL, scale = c("covariance", "correlation"), max_n = 5000L) {
  scale <- match.arg(scale)
  if (!.is_q(x)) .abort("{.arg x} must be a uq_quantity.", "uq_error_input")
  ny <- if (is.null(y)) length(x@estimate) else length(y@estimate)
  if (max(length(x@estimate), ny) > max_n) {
    .abort(c("A dense covariance of this size is refused ({length(x@estimate)} x {ny}).",
             i = "Use {.fn uq_weighted_sum}, {.fn uq_integrate} or {.fn uq_propagate}, which never form the matrix."),
           "uq_error_size")
  }
  Lx <- .full_loadings(x)
  if (is.null(y)) {
    Ly <- Lx
  } else {
    if (!.is_q(y)) .abort("{.arg y} must be a uq_quantity.", "uq_error_input")
    Ly <- .full_loadings(y)
  }
  cc <- intersect(colnames(Lx), colnames(Ly))
  S <- if (length(cc)) Lx[, cc, drop = FALSE] %*% t(Ly[, cc, drop = FALSE]) else
    matrix(0, nrow(Lx), nrow(Ly))
  nmx <- if (is.null(x@index)) NULL else as.character(x@index)
  nmy <- if (is.null(y)) nmx else if (is.null(y@index)) NULL else as.character(y@index)
  dimnames(S) <- list(nmx, nmy)
  if (scale == "correlation") {
    if (!is.null(y)) .abort("A correlation matrix needs {.code y = NULL}.", "uq_error_input")
    s <- sqrt(diag(S))
    S <- S / outer(s, s)
    S[!is.finite(S)] <- 0
    diag(S)[s > 0] <- 1
  }
  S
}

#' Temporal or spatial dependence in low-rank form
#'
#' Builds an uncertain quantity whose elements are correlated through a
#' distance kernel, in the structured form
#' \deqn{\Sigma \approx L L^T + \mathrm{diag}(d)}
#' The kernel is
#' \deqn{\rho(r) = \exp(-r/\ell)\ \text{(exponential)}, \quad
#'       \rho(r) = \exp(-r^2/(2\ell^2))\ \text{(gaussian)}}
#' where \eqn{r} is the distance between elements and \eqn{\ell} the range. The
#' leading eigenvectors carry the dependence. The diagonal remainder \eqn{d}
#' restores each element's variance exactly, so **marginal uncertainties are
#' exact and only long-range covariance is approximated**. The approximation is
#' recorded in `provenance$factorisation` (rank, retained variance fraction and
#' the largest absolute covariance error). Nothing is adjusted silently.
#'
#' The eigendecomposition is dense, so this constructor is limited to `max_n`
#' elements. For longer records, build the dependence per block (an event, a
#' hydrological year) and combine the blocks with [uq_combine()], or use a
#' shared source for the persistent part with [uq_shared_source()].
#'
#' @param estimate Numeric reference estimates.
#' @param u Standard uncertainty (length one or one per element).
#' @param positions Element positions: a numeric vector (time, or distance along
#'   a line) or a matrix of coordinates, one row per element.
#' @param kernel `"exponential"` or `"gaussian"`.
#' @param range Correlation range \eqn{\ell}, in the units of `positions`.
#' @param retain Fraction of total variance to retain in the loadings. Ignored
#'   when `rank` is given.
#' @param rank Number of leading eigenvectors to keep.
#' @param id,units,bounds,distribution As [uq_quantity()].
#' @param max_n Largest number of elements accepted.
#' @return A `uq_quantity`.
#' @examples
#' t <- 1:50
#' x <- uq_correlated(rep(1, 50), u = 0.1, positions = t, range = 10, id = "wind")
#' x@provenance$factorisation$rank
#' @export
uq_correlated <- function(estimate, u, positions, kernel = c("exponential", "gaussian"),
                          range, retain = 0.999, rank = NULL, id = NULL,
                          units = NA_character_, bounds = c(-Inf, Inf),
                          distribution = "normal", max_n = 5000L) {
  kernel <- match.arg(kernel)
  .check_numeric(estimate, "estimate")
  n <- length(estimate)
  if (n > max_n) {
    .abort(c("{n} elements exceeds {.arg max_n} = {max_n} for a dense eigendecomposition.",
             i = "Build per-block dependence and join with {.fn uq_combine}."), "uq_error_size")
  }
  if (!is.numeric(range) || length(range) != 1L || !is.finite(range) || range <= 0) {
    .abort("{.arg range} must be one positive number.", "uq_error_input")
  }
  if (is.null(id)) id <- .auto_id("corr")
  P <- if (is.matrix(positions)) positions else matrix(positions, ncol = 1L)
  if (nrow(P) != n) .abort("{.arg positions} needs one row per element.", "uq_error_length")
  u <- rep_len(u, n)
  if (any(u < 0 | !is.finite(u))) .abort("{.arg u} must be finite and non-negative.", "uq_error_input")
  D <- as.matrix(stats::dist(P))
  R <- switch(kernel, exponential = exp(-D / range), gaussian = exp(-D^2 / (2 * range^2)))
  S <- u * R * rep(u, each = n)
  e <- eigen((S + t(S)) / 2, symmetric = TRUE)
  lam <- pmax(e$values, 0)
  r <- if (!is.null(rank)) min(rank, n) else {
    cs <- cumsum(lam) / sum(lam)
    if (!is.finite(cs[1L])) 0L else min(which(cs >= retain))
  }
  L <- if (r > 0L) e$vectors[, seq_len(r), drop = FALSE] %*% diag(sqrt(lam[seq_len(r)]), r) else matrix(0, n, 0L)
  rem <- pmax(diag(S) - rowSums(L^2), 0)
  err <- if (r > 0L) max(abs(L %*% t(L) + diag(rem, n) - S)) else max(abs(S))
  L <- unname(L)
  if (ncol(L)) colnames(L) <- paste0(id, ":k", seq_len(ncol(L)))
  .new_quantity(
    id = id, estimate = estimate, units = units, loadings = L,
    independent = stats::setNames(list(sqrt(rem)), id), bounds = bounds,
    distribution = distribution,
    provenance = list(factorisation = list(
      method = "eigen, truncated, diagonal remainder", kernel = kernel, range = range,
      rank = r, n = n, retained_variance_fraction = if (sum(lam) > 0) sum(lam[seq_len(r)]) / sum(lam) else 1,
      max_abs_error = err)),
    method_id = paste0("kernel_", kernel)
  )
}

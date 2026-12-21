# ============================================================ #
# Tool:         monte_carlo
# Description:  uq_monte_carlo(): batched, streaming Monte Carlo propagation
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

.merge_moments <- function(a, b) {
  if (is.null(a)) return(b)
  n <- a$n + b$n
  d <- b$mean - a$mean
  list(n = n, mean = a$mean + d * b$n / n,
       m2 = a$m2 + b$m2 + d^2 * a$n * b$n / n)
}

#' Monte Carlo propagation of uncertainty
#'
#' Draws \eqn{M} coherent realisations of the inputs, evaluates \eqn{y^{(j)} =
#' f(x^{(j)})} and summarises:
#' \deqn{\hat{\mu}_Y = \frac{1}{M}\sum_j y^{(j)},\qquad
#'       \hat{s}_Y^2 = \frac{1}{M-1}\sum_j (y^{(j)} - \hat{\mu}_Y)^2}
#' Mean and variance are accumulated in a streaming fashion across batches, so
#' they need no stored samples. Quantile intervals need the samples
#' (`keep = TRUE`).
#'
#' The input draws follow [uq_sample()]: shared sources are drawn once, from
#' streams keyed by source identifier, so the same source gives the same draws
#' in separate calls with the same `seed` and `batch_size`. The realisations
#' depend on `(seed, batch_size)`, and both are recorded. A realisation whose
#' output is not finite, or for which `fn` fails, is counted in `n_invalid` and
#' excluded from the summaries. It is never replaced by zero. An output element
#' that is missing at the estimates because an input is missing stays `NA` in
#' every summary, and does not void the other elements.
#'
#' Monte Carlo propagation does not need a Jacobian, handles nonlinear and
#' discontinuous \eqn{f} (segmented ratings near a boundary), and gives
#' asymmetric intervals. It does not remove model error: an interval from a
#' propagation is conditional on the input uncertainty model.
#'
#' @param x A [uq_quantity()] or a list of them (names become `fn` argument names).
#' @param fn Function of the realised inputs. By default it is called once per
#'   realisation with one vector per input and returns a numeric vector.
#' @param n Number of realisations.
#' @param seed Integer seed. If `NULL` one is drawn and recorded.
#' @param batch_size Realisations per batch. Memory per batch is
#'   `batch_size * length(input)` doubles.
#' @param vectorised If `TRUE`, `fn` receives, per input, a `batch x length`
#'   matrix and returns a `batch x m` matrix (or a vector of length `batch`).
#' @param args Fixed extra arguments for `fn`.
#' @param keep Keep every valid sample.
#' @param id,units Identifier and units of the result.
#' @param bias_correct As [uq_sample()].
#' @return A `uq_result`.
#' @seealso [uq_bounds()], [uq_convergence()], [uq_summary()]
#' @examples
#' h <- uq_quantity(2, u = 0.01, id = "h")
#' r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 4000, seed = 42)
#' r@sd   # close to 0.4
#' @export
uq_monte_carlo <- function(x, fn, n = 10000L, seed = NULL, batch_size = 1000L,
                           vectorised = FALSE, args = list(), keep = TRUE,
                           id = NULL, units = NA_character_, bias_correct = FALSE) {
  xl <- if (.is_q(x)) list(x) else x
  if (!is.list(xl) || !all(vapply(xl, .is_q, logical(1)))) {
    .abort("{.arg x} must be a uq_quantity or a list of them.", "uq_error_input")
  }
  if (!is.function(fn)) .abort("{.arg fn} must be a function.", "uq_error_input")
  if (!is.numeric(n) || length(n) != 1L || !is.finite(n) || n < 2) {
    .abort("{.arg n} must be one number, at least 2.", "uq_error_input")
  }
  n <- as.integer(n)
  batch_size <- as.integer(min(batch_size, n))
  if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
  if (is.null(id)) id <- .auto_id("mc")
  est <- lapply(xl, function(q) q@estimate)
  call_fn <- function(vals) suppressWarnings(do.call(fn, c(unname_if_unnamed(vals), args)))
  est_in <- if (vectorised) lapply(est, function(e) matrix(e, 1L)) else est
  f0 <- tryCatch(as.numeric(call_fn(est_in)), error = function(e) {
    .abort(c("{.arg fn} failed at the input estimates.", x = conditionMessage(e)), "uq_error_invalid")
  })
  m <- length(f0)
  gap <- is.na(f0) & anyNA(unlist(est, use.names = FALSE))
  nb <- ceiling(n / batch_size)
  mom <- NULL
  kept <- if (keep) vector("list", nb) else NULL
  batch_means <- matrix(NA_real_, nb, m)
  n_invalid <- 0L
  first_error <- NULL
  for (b in seq_len(nb)) {
    M <- min(batch_size, n - (b - 1L) * batch_size)
    S <- .draw_scores(xl, M, seed, b)
    X <- Map(function(q, G) .realise(q, G, bias_correct), xl, S)
    names(X) <- names(xl)
    Y <- matrix(NA_real_, M, m)
    if (vectorised) {
      yy <- tryCatch(suppressWarnings(do.call(fn, c(unname_if_unnamed(X), args))),
                     error = function(e) { first_error <<- conditionMessage(e); NULL })
      if (!is.null(yy) && length(yy) == M * m) Y <- matrix(yy, M, m)
    } else {
      for (r in seq_len(M)) {
        vals <- lapply(X, function(D) D[r, ])
        y <- tryCatch(as.numeric(call_fn(vals)), error = function(e) {
          if (is.null(first_error)) first_error <<- conditionMessage(e)
          NULL
        })
        if (!is.null(y) && length(y) == m) Y[r, ] <- y
      }
    }
    ok <- rowSums(!is.finite(Y[, !gap, drop = FALSE])) == 0L
    n_invalid <- n_invalid + sum(!ok)
    Yv <- Y[ok, , drop = FALSE]
    if (nrow(Yv)) {
      bm <- list(n = nrow(Yv), mean = colMeans(Yv),
                 m2 = colSums(sweep(Yv, 2L, colMeans(Yv))^2))
      mom <- .merge_moments(mom, bm)
      batch_means[b, ] <- bm$mean
      if (keep) kept[[b]] <- Yv
    }
  }
  if (is.null(mom)) .abort("No valid realisation was produced. First error: {first_error}", "uq_error_invalid")
  if (n_invalid > 0L) {
    .warn("{n_invalid} of {n} realisation(s) were invalid and excluded from the summaries.",
          "uq_warning_invalid_evaluation")
  }
  samples <- if (keep) do.call(rbind, kept) else NULL
  if (!is.null(samples)) colnames(samples) <- names(f0)
  .uq_result_class(
    id = id, units = as.character(units), estimate = f0, mean = mom$mean,
    sd = sqrt(mom$m2 / (mom$n - 1)), samples = samples, valid = NULL,
    n_requested = n, n_valid = mom$n, n_invalid = n_invalid,
    batch_means = batch_means[rowSums(is.na(batch_means[, !gap, drop = FALSE])) == 0L, , drop = FALSE],
    rng = .rng_record(seed), batch_size = batch_size, method_id = "monte_carlo",
    inputs = vapply(xl, function(q) q@id, character(1)),
    limitations = c("interval is conditional on the input uncertainty model",
                    "Gaussian copula dependence between inputs"),
    notes = list(first_error = first_error)
  )
}

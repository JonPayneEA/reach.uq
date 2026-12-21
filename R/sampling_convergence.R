# ============================================================ #
# Tool:         sampling_convergence
# Description:  Monte Carlo sampling error of the mean, standard deviation,
#               quantiles and exceedance probabilities
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Monte Carlo sampling error
#'
#' Reports the numerical precision a Monte Carlo result actually achieved, per
#' output element. For approximately independent draws:
#' \deqn{SE(\hat\mu) = \hat{s}/\sqrt{M}, \quad SE(\hat{s}) \approx \hat{s}/\sqrt{2(M-1)}, \quad
#'       SE(\hat{p}) \approx \sqrt{\hat{p}(1-\hat{p})/M}}
#' The standard error of a quantile is estimated from the spread of that
#' quantile across the sequential batches (these are independent), as
#' \eqn{s_q/\sqrt{B}}. The standard-deviation formula assumes near-normal
#' output and is a guide. Rare exceedance probabilities need many more samples
#' than central estimates, and the relative error of \eqn{\hat{p}} is
#' \eqn{\sqrt{(1-p)/(pM)}}.
#'
#' @param x A `uq_result`.
#' @param probs Quantile probabilities.
#' @param threshold Optional threshold; the exceedance probability
#'   \eqn{P(Y > \text{threshold})} is estimated and reported with its error.
#' @param tol Relative tolerance on `se_mean / sd` for the `converged` flag.
#' @param elements Output elements to report (default: the first 20).
#' @return A data frame, one row per element.
#' @examples
#' h <- uq_quantity(2, u = 0.01, id = "h")
#' r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 4000, seed = 1, batch_size = 500)
#' uq_convergence(r, threshold = 40.5)
#' @export
uq_convergence <- function(x, probs = c(0.05, 0.5, 0.95), threshold = NULL, tol = 0.01,
                           elements = NULL) {
  if (!.is_result(x)) .abort("{.arg x} must be a uq_result.", "uq_error_input")
  m <- length(x@mean)
  idx <- if (is.null(elements)) seq_len(min(m, 20L)) else elements
  M <- x@n_valid
  rows <- lapply(idx, function(j) {
    row <- data.frame(element = j, n_valid = M, mean = x@mean[j], sd = x@sd[j],
                      se_mean = x@sd[j] / sqrt(M), se_sd = x@sd[j] / sqrt(2 * (M - 1)))
    row$converged <- is.finite(row$se_mean / row$sd) && row$se_mean / row$sd < tol || row$sd == 0
    if (!is.null(x@samples)) {
      y <- x@samples[, j]
      B <- nrow(x@batch_means)
      qs <- stats::quantile(y, probs, names = FALSE)
      blk <- cut(seq_along(y), breaks = min(max(B, 2L), 20L), labels = FALSE)
      for (k in seq_along(probs)) {
        qb <- vapply(split(y, blk), stats::quantile, numeric(1), probs = probs[k], names = FALSE)
        row[[sprintf("q%g", probs[k] * 100)]] <- qs[k]
        row[[sprintf("se_q%g", probs[k] * 100)]] <- stats::sd(qb) / sqrt(length(qb))
      }
      if (!is.null(threshold)) {
        p <- mean(y > threshold)
        row$p_exceed <- p
        row$se_p_exceed <- sqrt(p * (1 - p) / length(y))
        row$rel_se_p_exceed <- if (p > 0) sqrt((1 - p) / (p * length(y))) else Inf
      }
    }
    row
  })
  do.call(rbind, rows)
}

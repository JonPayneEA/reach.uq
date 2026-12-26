# ============================================================ #
# Tool:         statistics_bootstrap
# Description:  Bootstrap with the appropriate resampling unit
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

#' Bootstrap uncertainty of a statistic
#'
#' For a statistic \eqn{T} evaluated on \eqn{B} resamples,
#' \deqn{SE_{boot} = \sqrt{\frac{1}{B-1}\sum_b (T^{*(b)} - \overline{T^*})^2}}
#' Ordinary independent resampling is wrong for serially dependent data. The
#' resampling unit must match the dependence, and there is no default:
#' `"iid"` (single observations), `"group"` (whole storm events, hydrological
#' years, rating periods or spatial groups) or `"moving_block"` (overlapping
#' temporal blocks of `block_length`).
#'
#' The percentile interval returned by [uq_bounds()] is a bootstrap
#' *quantile interval*. Whether it is a confidence interval depends on the bias
#' and skewness of \eqn{T^*}, and it is not labelled as one.
#'
#' @param x A vector, or a data frame (rows are resampled).
#' @param statistic A function of the resampled data returning a numeric vector.
#' @param type `"iid"`, `"group"` or `"moving_block"`.
#' @param B Number of resamples.
#' @param groups For `"group"`, a vector with one label per observation.
#' @param block_length For `"moving_block"`, the block length.
#' @param seed Integer seed. If `NULL` one is drawn and recorded.
#' @param id,units Identifier and units of the result.
#' @return A `uq_result`. `estimate` is the statistic on the original data,
#'   `mean` and `sd` come from the resamples (`sd` is \eqn{SE_{boot}}), and
#'   `notes$bias` is the bootstrap bias estimate.
#' @examples
#' set.seed(1)
#' x <- rnorm(60)
#' r <- uq_bootstrap(x, mean, type = "iid", B = 500, seed = 3)
#' c(boot = r@sd, analytic = sd(x) / sqrt(60))
#' @export
uq_bootstrap <- function(x, statistic, type = c("iid", "group", "moving_block"), B = 1000L,
                         groups = NULL, block_length = NULL, seed = NULL, id = NULL,
                         units = NA_character_) {
  if (missing(type)) {
    .abort(c("{.arg type} must be stated.",
             i = "Choose the resampling unit: observation, group or block. Dependence decides it."),
           "uq_error_input")
  }
  type <- match.arg(type)
  if (!is.function(statistic)) .abort("{.arg statistic} must be a function.", "uq_error_input")
  nobs <- if (is.data.frame(x)) nrow(x) else length(x)
  take <- function(i) if (is.data.frame(x)) x[i, , drop = FALSE] else x[i]
  if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
  if (is.null(id)) id <- .auto_id("boot")
  if (type == "group") {
    if (is.null(groups) || length(groups) != nobs) .abort("{.arg groups} needs one label per observation.", "uq_error_input")
    ug <- unique(groups)
    members <- split(seq_len(nobs), factor(groups, levels = ug))
  }
  if (type == "moving_block") {
    if (is.null(block_length) || block_length < 1L || block_length > nobs) {
      .abort("{.arg block_length} must be between 1 and the number of observations.", "uq_error_input")
    }
  }
  t0 <- as.numeric(statistic(x))
  m <- length(t0)
  Tstar <- matrix(NA_real_, B, m)
  reach.utils::with_seed(.hash_seed(seed, "bootstrap", 1L), {
    for (b in seq_len(B)) {
      i <- switch(type,
        iid = sample.int(nobs, nobs, replace = TRUE),
        group = unlist(members[sample.int(length(members), length(members), replace = TRUE)], use.names = FALSE),
        moving_block = {
          nblk <- ceiling(nobs / block_length)
          st <- sample.int(nobs - block_length + 1L, nblk, replace = TRUE)
          unlist(lapply(st, function(s) s + seq_len(block_length) - 1L))[seq_len(nobs)]
        })
      Tstar[b, ] <- as.numeric(statistic(take(i)))
    }
  })
  ok <- rowSums(!is.finite(Tstar)) == 0L
  Tv <- Tstar[ok, , drop = FALSE]
  .uq_result_class(
    id = id, units = as.character(units), estimate = t0, mean = colMeans(Tv),
    sd = apply(Tv, 2L, stats::sd), samples = Tv, valid = NULL, n_requested = B,
    n_valid = nrow(Tv), n_invalid = sum(!ok), batch_means = matrix(NA_real_, 0L, m),
    rng = .rng_record(seed), batch_size = B, method_id = paste0("bootstrap_", type),
    inputs = character(), limitations = c(
      "bootstrap standard error describes sampling variability of the statistic only",
      "the resampling unit must match the dependence in the data"),
    notes = list(bias = colMeans(Tv) - t0, block_length = block_length)
  )
}

# ============================================================ #
# Tool:         sampling
# Description:  Coherent realisations of uncertain quantities. One random
#               stream per source, keyed by (seed, source id, batch), so a
#               shared source gives the same draws wherever it appears.
# Flode Module: reach.uq
# Tier:         1
# ============================================================ #

# Element-level streams are keyed "<id>::", so they never meet a source named "<id>".
.idio_stream <- function(id) paste0(id, "::")

# M standard normals for a named stream.
.stream <- function(name, M, seed, batch, ncol = 1L) {
  s <- .hash_seed(seed, name, batch)
  reach.utils::with_seed(s, matrix(stats::rnorm(M * ncol), M, ncol))
}

# Selected columns of a (M x width) stream without holding the whole matrix.
.stream_columns <- function(name, cols, M, seed, batch, chunk = 64L) {
  s <- .hash_seed(seed, name, batch)
  top <- max(cols)
  out <- matrix(0, M, length(cols))
  reach.utils::with_seed(s, {
    done <- 0L
    while (done < top) {
      w <- min(chunk, top - done)
      blk <- matrix(stats::rnorm(M * w), M, w)
      hit <- which(cols > done & cols <= done + w)
      if (length(hit)) out[, hit] <- blk[, cols[hit] - done, drop = FALSE]
      done <- done + w
    }
  })
  out
}

# Standardised Gaussian scores S (M x n) for a list of quantities, with every
# source drawn once and shared by name.
.draw_scores <- function(xl, M, seed, batch) {
  cache <- list()
  keys <- unlist(lapply(xl, function(q) {
    c(sub("::[0-9]+$", "::", colnames(q@loadings)),
      vapply(names(q@independent), function(nm) .idio_stream(.idio_split(nm)$id), ""))
  }), use.names = FALSE)
  keys <- unique(keys)
  .check_streams(keys, vapply(keys, function(k) .hash_seed(seed, k, batch), 1L))
  get_src <- function(nm) {
    if (!is.null(cache[[nm]])) return(cache[[nm]])
    z <- if (grepl("::[0-9]+$", nm)) {
      id <- sub("::[0-9]+$", "", nm)
      i <- as.integer(sub("^.*::", "", nm))
      drop(.stream_columns(.idio_stream(id), i, M, seed, batch))
    } else {
      drop(.stream(nm, M, seed, batch))
    }
    cache[[nm]] <<- z
    z
  }
  lapply(xl, function(q) {
    n <- length(q@estimate)
    G <- matrix(0, M, n)
    L <- q@loadings
    if (ncol(L)) {
      Z <- vapply(colnames(L), get_src, numeric(M))
      Z <- matrix(Z, M, ncol(L))
      G <- G + Z %*% t(L)
    }
    for (nm in names(q@independent)) {
      key <- paste0("idio::", nm, "::", n)
      E <- cache[[key]]
      if (is.null(E)) {
        s <- .idio_split(nm)
        E <- cbind(matrix(0, M, s$off), .stream(.idio_stream(s$id), M, seed, batch, ncol = n - s$off))
        cache[[key]] <<- E
      }
      G <- G + E * matrix(q@independent[[nm]], M, n, byrow = TRUE)
    }
    G
  })
}

#' Draw coherent realisations of uncertain quantities
#'
#' Draws \eqn{M} joint realisations. Every source is drawn once, from a random
#' stream seeded by the base seed, the source identifier and the batch number, so
#' quantities that share a source receive the same draws. Two calls with the same
#' `seed` and the same source identifiers give the same shared draws even when
#' the quantities differ: that is how a rating-parameter error stays common to
#' every flood event and every downstream model.
#'
#' A realisation is built on the Gaussian scale and mapped to each quantity's
#' marginal distribution by its quantile function (a Gaussian copula):
#' \deqn{x = Q\big(\Phi(s)\big),\quad s = (g - \hat{x})/u}
#' with the stated mean and standard deviation. A quantity with finite `bounds`
#' is truncated by inverse-CDF transformation, not clipped. Correlation
#' between non-normal quantities is the Gaussian-scale correlation and differs
#' slightly from the correlation of the transformed values.
#'
#' Memory is `M * n` doubles per quantity. Use `batch` and [uq_monte_carlo()]
#' for long series.
#'
#' @param x A [uq_quantity()] or a list of them.
#' @param n Number of realisations.
#' @param seed Integer seed. If `NULL`, one is drawn and recorded in the
#'   attribute `"seed"`.
#' @param batch Batch number. Different batches give independent draws.
#' @param bias_correct Centre realisations on `estimate - bias` instead of
#'   `estimate`.
#' @return For one quantity, an `n` by `length(x)` matrix. For a list, a list of
#'   such matrices. The attribute `"seed"` records the seed used.
#' @examples
#' h <- uq_quantity(c(1, 1, 1), u = 0.1, id = "h")
#' h <- uq_shared_source(h, "zero", 0.2)
#' s <- uq_sample(h, 5000, seed = 1)
#' round(cor(s)[1, 2], 1)   # shared source: correlated realisations
#' @export
uq_sample <- function(x, n = 1000L, seed = NULL, batch = 1L, bias_correct = FALSE) {
  single <- .is_q(x)
  xl <- if (single) list(x) else x
  if (!is.list(xl) || !all(vapply(xl, .is_q, logical(1)))) {
    .abort("{.arg x} must be a uq_quantity or a list of them.", "uq_error_input")
  }
  if (is.null(seed)) seed <- sample.int(.Machine$integer.max, 1L)
  S <- .draw_scores(xl, n, seed, batch)
  out <- Map(function(q, G) .realise(q, G, bias_correct), xl, S)
  names(out) <- names(xl)
  if (single) {
    out <- out[[1L]]
    attr(out, "seed") <- seed
    out
  } else {
    attr(out, "seed") <- seed
    out
  }
}

# Gaussian-scale draws G (no mean) -> realisations of quantity q.
.realise <- function(q, G, bias_correct = FALSE) {
  est <- q@estimate - if (bias_correct) rep_len(q@bias, length(q@estimate)) else 0
  sd <- sqrt(.variance(q))
  S <- G / matrix(ifelse(sd > 0, sd, 1), nrow(G), ncol(G), byrow = TRUE)
  S[, !(sd > 0) | is.na(sd)] <- 0
  sd0 <- sd
  sd0[is.na(sd0)] <- 0
  est0 <- est
  est0[is.na(est0)] <- 0
  X <- .marginal_transform(q, S, est0, sd0)
  X[, is.na(q@estimate)] <- NA_real_
  X
}

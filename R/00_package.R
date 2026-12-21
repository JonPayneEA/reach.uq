# ============================================================ #
# Tool:         package
# Description:  Package documentation, condition helpers, seeded random
#               streams and small shared utilities
# Flode Module: reach.uq
# Tier:         0
# Dependencies: S7, cli
# ============================================================ #

#' reach.uq: uncertainty quantification for the flode ecosystem
#'
#' The domain packages define physical and statistical relationships.
#' `reach.uq` represents uncertainty and propagates it through those
#' relationships. Application packages interpret the result.
#'
#' The central object is the [uq_quantity()]. It holds a reference estimate and
#' its uncertainty as loadings on named, mutually independent standard-normal
#' sources:
#'
#' \deqn{x_i = \hat{x}_i + \sum_k L_{ik}\, z_k + a_i\, e_i}
#'
#' where \eqn{z_k} are sources shared across elements and across quantities
#' (matched by source identifier), and \eqn{a_i e_i} is an element-specific
#' independent part. The covariance is \eqn{LL^T + \mathrm{diag}(a^2)}. It is
#' never stored densely, so a ten-year 15-minute record needs memory in
#' proportion to its length, not its square.
#'
#' Two uncertain quantities that use the same source identifier are perfectly
#' correlated through that source. Subtracting a quantity from itself therefore
#' gives exactly zero uncertainty.
#'
#' @keywords internal
"_PACKAGE"

.uq_env <- new.env(parent = emptyenv())
.uq_env$counter <- 0L

.s7_print <- S7::new_external_generic("base", "print", "x")

.onLoad <- function(libname, pkgname) {
  S7::methods_register()
  invisible()
}

# Conditions -----------------------------------------------------------------

.abort <- function(msg, class = NULL, .envir = parent.frame()) {
  cli::cli_abort(msg, class = c(class, "uq_error"), .envir = .envir, call = NULL)
}

.warn <- function(msg, class = NULL, .envir = parent.frame()) {
  cli::cli_warn(msg, class = c(class, "uq_warning"), .envir = .envir)
}

# A session-unique identifier for quantities the caller did not name. Supply an
# explicit `id` whenever a quantity must keep its identity across sessions.
.auto_id <- function(prefix = "q") {
  .uq_env$counter <- .uq_env$counter + 1L
  sprintf("%s%03d", prefix, .uq_env$counter)
}

# Seeded random streams ----------------------------------------------------

# Run `expr` under a fixed seed and Mersenne-Twister/Inversion/Rejection, then
# restore the caller's RNG state exactly.
.with_seed <- function(seed, expr) {
  had <- exists(".Random.seed", envir = globalenv(), inherits = FALSE)
  old <- if (had) get(".Random.seed", envir = globalenv(), inherits = FALSE)
  on.exit({
    if (had) {
      assign(".Random.seed", old, envir = globalenv())
    } else if (exists(".Random.seed", envir = globalenv(), inherits = FALSE)) {
      rm(".Random.seed", envir = globalenv())
    }
  }, add = TRUE)
  set.seed(seed, kind = "Mersenne-Twister", normal.kind = "Inversion",
           sample.kind = "Rejection")
  force(expr)
}

# A stable integer seed from (base seed, stream name, batch). Polynomial hash
# in doubles, exact below 2^53. The multiplier exceeds any batch number or code
# point in use, so names or batches that differ in one or two places cannot meet
# (with a small multiplier such as 31, "Aa" and "BB" give one seed). It depends
# on the seed, so a chance collision goes away under another seed.
.hash_seed <- function(seed, name, batch = 1L) {
  m <- 2147483647
  h <- as.numeric(seed) %% m
  r <- 2097169 + 2 * ((h * 48271) %% m %% 524288)
  for (ch in utf8ToInt(name)) h <- (h * r + ch) %% m
  h <- (h * r + as.numeric(batch)) %% m
  as.integer(max(h, 1))
}

# Distinct names on one stream would be silently correlated: refuse instead.
.check_streams <- function(names, seeds) {
  names_u <- !duplicated(names)
  if (anyDuplicated(seeds[names_u])) {
    clash <- names[names_u][seeds[names_u] %in% seeds[names_u][duplicated(seeds[names_u])]]
    .abort(c("Different sources would share random draws under this seed: {.val {clash}}.",
             i = "Use another {.arg seed}."), "uq_error_stream")
  }
  invisible(NULL)
}

.rng_record <- function(seed) {
  list(kind = "Mersenne-Twister", normal_kind = "Inversion",
       sample_kind = "Rejection", seed = seed, stream = "per-source, hashed")
}

.is_q <- function(x) S7::S7_inherits(x, .uq_quantity_class)
.is_result <- function(x) S7::S7_inherits(x, .uq_result_class)
.is_interval <- function(x) S7::S7_inherits(x, .uq_interval_class)
.is_component <- function(x) S7::S7_inherits(x, .uq_component_class)
.is_budget <- function(x) S7::S7_inherits(x, .uq_budget_class)

.check_numeric <- function(x, arg, finite = FALSE) {
  if (!is.numeric(x)) {
    .abort("{.arg {arg}} must be numeric, not {.cls {class(x)[[1L]]}}.", "uq_error_input")
  }
  if (finite && any(!is.finite(x))) {
    .abort("{.arg {arg}} must be finite.", "uq_error_input")
  }
  invisible(x)
}

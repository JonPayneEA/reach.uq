test_that("Monte Carlo reproduces the first-order result for a near-linear model", {
  h <- uq_quantity(2, u = 0.01, id = "h")
  r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 40000, seed = 11)
  expect_equal(r@sd, 0.4, tolerance = 0.02)
  expect_equal(r@mean, 40, tolerance = 1e-3)
  expect_equal(r@estimate, 40)
  expect_equal(r@n_valid, 40000)
})

test_that("results are reproducible and the caller's RNG state is untouched", {
  h <- uq_quantity(c(1, 2), u = 0.1, id = "h")
  set.seed(5); before <- runif(1); set.seed(5)
  a <- uq_monte_carlo(h, function(h) sum(h), n = 500, seed = 3)
  expect_equal(runif(1), before)
  b <- uq_monte_carlo(h, function(h) sum(h), n = 500, seed = 3)
  expect_identical(a@samples, b@samples)
  d <- uq_monte_carlo(h, function(h) sum(h), n = 500, seed = 4)
  expect_false(identical(a@samples, d@samples))
  expect_equal(a@rng$seed, 3)
  expect_equal(a@rng$kind, "Mersenne-Twister")
})

test_that("a seed is drawn and recorded when none is given", {
  h <- uq_quantity(1, u = 0.1, id = "h")
  r <- uq_monte_carlo(h, identity, n = 200)
  again <- uq_monte_carlo(h, identity, n = 200, seed = r@rng$seed)
  expect_identical(r@samples, again@samples)
})

test_that("shared sources give identical draws in separate calls", {
  a <- uq_shared_source(uq_quantity(0, u = 0, id = "a"), "rating", 1)
  b <- uq_shared_source(uq_quantity(5, u = 0, id = "b"), "rating", 2)
  sa <- uq_sample(a, 8, seed = 3)
  sb <- uq_sample(b, 8, seed = 3)
  expect_equal(drop(sb) - 5, 2 * drop(sa))
})

test_that("Monte Carlo preserves shared uncertainty between inputs", {
  stage <- uq_shared_source(uq_quantity(c(1, 3), u = 0, id = "stage"), "datum", 0.01)
  r <- uq_monte_carlo(stage, function(h) h[2] - h[1], n = 20000, seed = 1)
  expect_lt(r@sd, 1e-12)      # a common datum shift cancels in a difference
  s2 <- uq_quantity(c(1, 3), u = 0.01, id = "indep")
  r2 <- uq_monte_carlo(s2, function(h) h[2] - h[1], n = 20000, seed = 1)
  expect_equal(r2@sd, sqrt(2) * 0.01, tolerance = 0.03)
})

test_that("batching does not change the statistics and the streaming moments are exact", {
  h <- uq_quantity(c(1, 2, 3), u = 0.2, id = "h")
  r <- uq_monte_carlo(h, function(h) sum(h^2), n = 3000, seed = 2, batch_size = 700)
  expect_equal(r@mean, mean(r@samples))
  expect_equal(r@sd, sd(r@samples[, 1]))
  expect_equal(nrow(r@batch_means), 5)
  nokeep <- uq_monte_carlo(h, function(h) sum(h^2), n = 3000, seed = 2, batch_size = 700, keep = FALSE)
  expect_null(nokeep@samples)
  expect_equal(nokeep@mean, r@mean)
  expect_equal(nokeep@sd, r@sd)
  expect_error(uq_bounds(nokeep), class = "uq_error_input")
})

test_that("invalid realisations are counted and excluded, never zeroed", {
  h <- uq_quantity(0.5, u = 0.5, id = "h")
  r <- NULL
  expect_warning(r <- uq_monte_carlo(h, function(h) log(h), n = 2000, seed = 1),
                 class = "uq_warning_invalid_evaluation")   # one summary warning, not one per draw
  expect_gt(r@n_invalid, 0)
  expect_equal(r@n_valid + r@n_invalid, 2000)
  expect_true(all(is.finite(r@samples)))
  expect_error(uq_monte_carlo(h, function(h) stop("boom"), n = 10, seed = 1), class = "uq_error_invalid")
})

test_that("vectorised evaluation agrees with per-realisation evaluation", {
  stage <- uq_quantity(c(1, 2, 3), u = 0.05, id = "stage")
  C <- uq_quantity(10, u = 0.4, id = "C")
  f <- function(h, C) C * h^1.5
  fv <- function(h, C) matrix(as.vector(C) * h^1.5, nrow(h), ncol(h))
  a <- uq_monte_carlo(list(h = stage, C = C), f, n = 400, seed = 8)
  b <- uq_monte_carlo(list(h = stage, C = C), fv, n = 400, seed = 8, vectorised = TRUE)
  expect_equal(a@samples, b@samples, ignore_attr = TRUE)
})

test_that("marginal distributions have the stated mean and standard deviation", {
  for (d in c("normal", "lognormal", "uniform", "triangular")) {
    q <- uq_quantity(10, u = 2, distribution = d, id = paste0("q_", d))
    s <- drop(uq_sample(q, 100000, seed = 21))
    expect_equal(mean(s), 10, tolerance = 0.01, info = d)
    expect_equal(sd(s), 2, tolerance = 0.02, info = d)
  }
  l <- drop(uq_sample(uq_quantity(10, u = 5, distribution = "lognormal", id = "l"), 20000, seed = 1))
  expect_true(all(l > 0))
  expect_gt(mean(l > 10), 0.0)
  expect_lt(median(l), 10)                           # skewed: median below mean
  u <- drop(uq_sample(uq_quantity(10, u = 2, distribution = "uniform", id = "u"), 20000, seed = 1))
  expect_lte(max(u), 10 + 2 * sqrt(3) + 1e-9)
  tr <- drop(uq_sample(uq_quantity(10, u = 2, distribution = "triangular", id = "t"), 20000, seed = 1))
  expect_lte(max(tr), 10 + 2 * sqrt(6) + 1e-9)
})

test_that("empirical quantities are sampled from their quantile function", {
  v <- c(9.8, 10, 10.1, 10.4, 9.7, 10.2, 10.0, 9.9)
  e <- uq_empirical(v, id = "e")
  s <- drop(uq_sample(e, 5000, seed = 1))
  expect_gte(min(s), min(v))
  expect_lte(max(s), max(v))
  expect_equal(mean(s), mean(v), tolerance = 0.02)
})

test_that("physical bounds truncate the distribution without clipping", {
  r <- uq_quantity(0.1, u = 0.2, bounds = c(0, Inf), id = "r")
  s <- drop(uq_sample(r, 100000, seed = 1))
  expect_true(all(s >= 0))
  expect_equal(sum(s == 0), 0)                       # no pile-up at the bound: not clipped
  expect_gt(mean(s), 0.1)                            # the documented mean shift
  expect_equal(mean(s), 0.2020, tolerance = 0.01)
  expect_error(uq_sample(uq_quantity(1, u = 1, distribution = "normal", bounds = c(2, 1), id = "bb")), "bounds")
})

test_that("Gaussian copula keeps the requested correlation", {
  x <- uq_quantity(c(10, 20), u = c(1, 2), correlation = 0.7, id = "cc")
  s <- uq_sample(x, 50000, seed = 5)
  expect_equal(cor(s)[1, 2], 0.7, tolerance = 0.02)
})

test_that("convergence diagnostics report achieved precision", {
  h <- uq_quantity(2, u = 0.01, id = "h")
  r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 20000, seed = 1, batch_size = 1000)
  cv <- uq_convergence(r, threshold = 40.4)
  expect_equal(cv$se_mean, r@sd / sqrt(20000))
  expect_equal(cv$se_p_exceed, sqrt(cv$p_exceed * (1 - cv$p_exceed) / 20000))
  expect_true(cv$converged)
  rare <- uq_convergence(r, threshold = 41.5)
  expect_equal(rare$rel_se_p_exceed, sqrt((1 - rare$p_exceed) / (rare$p_exceed * 20000)))
  expect_gt(rare$rel_se_p_exceed, 10 * cv$rel_se_p_exceed)   # a rare exceedance is far less precise
  expect_true(all(c("q5", "se_q5", "q95", "se_q95") %in% names(cv)))
})

test_that("quantile bounds keep their interpretation", {
  h <- uq_quantity(2, u = 0.01, id = "h")
  r <- uq_monte_carlo(h, function(h) 10 * h^2, n = 20000, seed = 3)
  b <- uq_bounds(r, level = 0.9)
  expect_true(S7::S7_inherits(b, reach.uq:::.uq_interval_class))
  expect_equal(b@type, "quantile")
  expect_equal(b@level, 0.9)
  expect_equal(b@lower, 40 - 1.645 * 0.4, tolerance = 0.01)
  expect_equal(b@upper, 40 + 1.645 * 0.4, tolerance = 0.01)
  expect_false(b@type == "confidence")
})

test_that("bootstrap needs an explicit resampling unit and reproduces the standard error", {
  set.seed(1)
  x <- rnorm(80)
  expect_error(uq_bootstrap(x, mean), class = "uq_error_input")
  r <- uq_bootstrap(x, mean, type = "iid", B = 2000, seed = 3)
  expect_equal(r@sd, sd(x) / sqrt(80), tolerance = 0.08)
  expect_equal(r@rng$seed, 3)
  again <- uq_bootstrap(x, mean, type = "iid", B = 2000, seed = 3)
  expect_identical(r@samples, again@samples)
})

test_that("block and group bootstraps respect dependence", {
  set.seed(2)
  e <- as.numeric(arima.sim(list(ar = 0.8), n = 300))
  iid <- uq_bootstrap(e, mean, type = "iid", B = 1500, seed = 1)
  blk <- uq_bootstrap(e, mean, type = "moving_block", block_length = 25, B = 1500, seed = 1)
  expect_gt(blk@sd, 1.5 * iid@sd)                    # iid resampling understates serial dependence
  yr <- rep(1:10, each = 30)
  g <- uq_bootstrap(data.frame(v = e, yr = yr), function(d) mean(d$v), type = "group",
                    groups = yr, B = 500, seed = 1)
  expect_gt(g@sd, iid@sd)
  expect_error(uq_bootstrap(e, mean, type = "group"), class = "uq_error_input")
  expect_error(uq_bootstrap(e, mean, type = "moving_block"), class = "uq_error_input")
})

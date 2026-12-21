power_fit <- function(g) lm(log(y) ~ log(x), g)
at <- function(f) exp(predict(f, data.frame(x = c(1.5, 3, 4.5))))
dat <- function(n = 40, sd = 0.05) {
  set.seed(1); x <- runif(n, 1, 5)
  data.frame(x = x, y = 2 * x^1.5 * exp(rnorm(n, sd = sd)))
}

test_that("resampling bands bracket the fit and are reproducible from the seed", {
  d <- dat()
  a <- uq_refit_bands(d, power_fit, at, n_draws = 300, seed = 4)
  b <- uq_refit_bands(d, power_fit, at, n_draws = 300, seed = 4)
  expect_identical(a, b)
  expect_false(a$withheld)
  expect_true(all(a$lower < a$median & a$median < a$upper))
  centre <- at(power_fit(d))
  expect_true(all(a$lower < centre & centre < a$upper))
  expect_identical(a$n_lost, 0L)
})

test_that("a shared error widens the band to its stated size", {
  d <- dat(sd = 0.001)       # almost no scatter, so resampling adds almost nothing
  base <- unname(at(power_fit(d)))
  shared <- list(u = 0.10, groups = rep(1L, nrow(d)), scale = function(g, k) { g$y <- g$y * k; g },
                 exact_scaling = TRUE, base = base)
  b <- uq_refit_bands(d, power_fit, at, n_draws = 4000, resample = FALSE, shared = shared, seed = 1)
  # exp(N(0, 0.1^2)): the 2.5 and 97.5 percent points are exp(+-1.96 * 0.1) of the curve
  expect_equal(b$upper / base, rep(exp(1.96 * 0.10), 3), tolerance = 0.02)
  expect_equal(b$lower / base, rep(exp(-1.96 * 0.10), 3), tolerance = 0.02)
})

test_that("the exact-scaling shortcut agrees with refitting the scaled data", {
  d <- dat()
  base <- unname(at(power_fit(d)))
  sc <- function(g, k) { g$y <- g$y * k; g }
  fast <- uq_refit_bands(d, power_fit, at, n_draws = 200, resample = FALSE, seed = 9,
                         shared = list(u = 0.07, groups = rep(1L, nrow(d)), scale = sc,
                                       exact_scaling = TRUE, base = base))
  slow <- uq_refit_bands(d, power_fit, at, n_draws = 200, resample = FALSE, seed = 9,
                         shared = list(u = 0.07, groups = rep(1L, nrow(d)), scale = sc))
  # a log-log fit scales its intercept exactly, so the two routes give the same bands
  expect_equal(fast$lower, slow$lower, tolerance = 1e-8)
  expect_equal(fast$upper, slow$upper, tolerance = 1e-8)
})

test_that("independent groups give a narrower band than one shared error", {
  d <- dat()
  sc <- function(g, k) { g$y <- g$y * k; g }
  one <- uq_refit_bands(d, power_fit, at, n_draws = 600, resample = FALSE, seed = 2,
                        shared = list(u = 0.1, groups = rep(1L, nrow(d)), scale = sc))
  many <- uq_refit_bands(d, power_fit, at, n_draws = 600, resample = FALSE, seed = 2,
                         shared = list(u = rep(0.1, 4), groups = rep(1:4, length.out = nrow(d)), scale = sc))
  expect_lt(mean(many$upper - many$lower), mean(one$upper - one$lower))
})

test_that("too many failed refits withhold the bands and are counted", {
  d <- dat()
  flaky <- local({ i <- 0L; function(g) { i <<- i + 1L; if (i %% 2L == 0L) "no fit" else power_fit(g) } })
  b <- uq_refit_bands(d, flaky, at, n_draws = 100, seed = 1)
  expect_true(b$withheld)
  expect_null(b$lower)
  expect_identical(b$n_lost, 50L)
})

test_that("bad input is refused with the package's condition class", {
  d <- dat()
  expect_error(uq_refit_bands("x", power_fit, at), class = "uq_error_input")
  expect_error(uq_refit_bands(d, power_fit, at, resample = FALSE), class = "uq_error_input")
  expect_error(uq_refit_bands(d, power_fit, at, level = 1.2), class = "uq_error_input")
  expect_error(uq_refit_bands(d, power_fit, at, shared = list(u = 0.1)), class = "uq_error_input")
})

test_that("uq_range_variants gives the extremes and who made them", {
  base <- c(1, 2, 3)
  r <- uq_range_variants(list(low = base * 0.9, high = base * c(1, 1.2, 1.1)), base)
  expect_equal(r$min, base * 0.9)
  expect_equal(r$max, base * c(1, 1.2, 1.1))
  expect_identical(r$variant_min, rep("low", 3))
  expect_identical(r$variant_max, c("the rating itself", "high", "high"))
  expect_null(uq_range_variants(list(), base))
  expect_error(uq_range_variants(list(a = 1:2), base), class = "uq_error_length")
  expect_error(uq_range_variants(list(1), base), class = "uq_error_input")
})

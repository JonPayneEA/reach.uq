# One test per defect found in the December 2026 review. Each was checked to fail
# on the code before its fix.

test_that("a covariance keeps its uncertainty whatever the units", {
  for (s in c(1, 1e-3, 1e-6, 1e6)) {
    q <- uq_quantity(c(1, 2), u = s * c(1, 2), correlation = 0.5, id = "s")
    expect_equal(uq_standard(q), s * c(1, 2))
    expect_equal(unname(uq_covariance(q))[1, 2], s^2)
  }
  expect_equal(uq_standard(uq_quantity(c(1, 2), u = 0, correlation = 0.5, id = "z")), c(0, 0))
  mixed <- uq_quantity(c(100, 0.01), covariance = diag(c(100, 1e-4)^2), id = "m")
  expect_equal(uq_standard(mixed), c(100, 1e-4))
})

test_that("covariance validation does not depend on the units", {
  bad <- matrix(c(1, 5, 5, 1), 2)
  skew <- matrix(c(1, 0.2, 0.5, 1), 2)
  good <- matrix(c(4, 6, 6, 9), 2)
  for (s in c(1, 1e-10, 1e10)) {
    expect_false(uq_cov_validate(bad * s, action = "report")$valid)
    expect_false(uq_cov_validate(skew * s, action = "report")$valid)
    expect_true(uq_cov_validate(good * s, action = "report")$valid)
  }
  expect_false(uq_cov_validate(diag(c(1, -1e-10)), action = "report")$valid)
  expect_false(uq_cov_validate(matrix(c(0, 1e-3, 1e-3, 1), 2), action = "report")$valid)
  expect_true(uq_cov_validate(diag(c(0, 1e-12)), action = "report")$valid)
})

test_that("a series minus one of its own elements is exact at that element", {
  x <- uq_quantity(c(5, 9, 6), u = c(1, 2, 3), id = "x")
  d <- uq_difference(x, uq_subset(x, 2))
  expect_equal(uq_standard(d), c(sqrt(5), 0, sqrt(13)))
  expect_equal(uq_standard(d), sqrt(diag(unname(uq_covariance(d)))))
  s <- uq_sample(d, 4000, seed = 1)
  expect_equal(s[, 2], rep(0, 4000))
  expect_equal(uq_standard(uq_ratio(x, uq_subset(x, 2)))[2], 0)
  # the other order of operands, and a chain
  expect_equal(uq_standard(uq_difference(uq_subset(x, 2), x))[2], 0)
  expect_equal(uq_standard(uq_sum(d, uq_subset(x, 2))), c(1, 2, 3))
})

test_that("elements keep their identity through uq_combine()", {
  a <- uq_quantity(c(1, 2), u = 1, id = "a")
  b <- uq_quantity(c(3, 4, 5), u = c(1, 2, 3), id = "b")
  j <- uq_combine(a, b)
  expect_equal(uq_standard(uq_difference(uq_subset(j, 3:5), uq_subset(b, 1:3))), c(0, 0, 0))
  expect_equal(uq_standard(uq_difference(uq_subset(j, 3), uq_subset(b, 3))), sqrt(10))
  expect_equal(unname(uq_covariance(j, b))[3:5, ], diag(c(1, 4, 9)))
  # nested, and the same quantity twice
  jj <- uq_combine(a, j)
  expect_equal(unname(uq_covariance(jj, b))[5:7, ], diag(c(1, 4, 9)))
  expect_equal(unname(uq_covariance(jj, a))[1:4, ], rbind(diag(2), diag(2)))
  expect_identical(uq_components(jj)$source[grepl("position", uq_components(jj)$source)],
                   c("b (element-level, from position 5)", "a (element-level, from position 3)"))
  # Monte Carlo draws agree with the linear algebra
  s <- uq_sample(list(j = j, b = b), 50, seed = 3)
  expect_equal(s$j[, 3:5], s$b)
  # and the shift survives being written to tables
  expect_equal(uq_covariance(uq_from_tables(uq_to_tables(j)), b), uq_covariance(j, b))
})

test_that("different source names never share random draws", {
  for (p in list(c("Aa", "BB"), c("E11", "E0P"))) {
    a <- uq_quantity(1, u = 1, id = p[1])
    b <- uq_quantity(1, u = 1, id = p[2])
    s <- uq_sample(list(a, b), 4000, seed = 1)
    expect_lt(abs(cor(s[[1]], s[[2]])[1]), 0.1)
  }
  # neighbouring names do not reuse each other's batches either
  nm <- c(paste0("rain", 0:9), paste0("g", 1:200))
  h <- unlist(lapply(nm, function(k) vapply(1:100, function(b) .hash_seed(1, k, b), 1L)))
  expect_lte(sum(duplicated(h)), 2)
  # a collision that does happen is an error, not a silent correlation
  expect_error(.check_streams(c("a", "b"), c(7L, 7L)), class = "uq_error_stream")
  expect_silent(.check_streams(c("a", "a"), c(7L, 7L)))
})

test_that("a source named like its quantity is a separate variable in Monte Carlo", {
  x <- uq_shared_source(uq_quantity(c(1, 2), u = 1, id = "a"), "a", 1)
  s <- uq_sample(x, 20000, seed = 1)
  expect_equal(unname(cov(s)), matrix(c(2, 1, 1, 2), 2), tolerance = 0.05)
})

test_that("rainfall with nothing assessed is refused, not reported as exact", {
  expect_error(uq_rainfall(c(1, 2), id = "r"), class = "uq_error_unassessed")
  # a stated zero is evidence, and undercatch alone is an assessment
  expect_equal(uq_standard(uq_rainfall(c(1, 2), id = "r", calibration_rel = 0)), c(0, 0))
  expect_true(all(uq_standard(uq_rainfall(c(1, 2), id = "r", undercatch = list(c = 0.1, u = 0.02))) > 0))
})

test_that("a missing element stays missing in Monte Carlo and does not void the rest", {
  x <- uq_quantity(c(1, NA, 3), u = 0.1, id = "n")
  for (vec in c(FALSE, TRUE)) {
    r <- uq_monte_carlo(x, function(x) x * 2, n = 4000, seed = 1, vectorised = vec)
    expect_identical(r@n_invalid, 0L)
    expect_equal(is.na(r@sd), c(FALSE, TRUE, FALSE))
    expect_equal(r@sd[c(1, 3)], c(0.2, 0.2), tolerance = 0.05)
  }
  b <- uq_bounds(r)
  expect_equal(is.na(b@lower), c(FALSE, TRUE, FALSE))
  expect_equal(is.na(uq_summary(r)$q5), c(FALSE, TRUE, FALSE))
  cv <- uq_convergence(r, threshold = 1)
  expect_equal(is.na(cv$p_exceed), c(FALSE, TRUE, FALSE))
  # a failure that no missing input explains is still counted as invalid
  z <- uq_quantity(0.1, u = 1, id = "z")
  expect_warning(uq_monte_carlo(z, function(z) sqrt(z), n = 100, seed = 1),
                 class = "uq_warning_invalid_evaluation")
  expect_error(uq_monte_carlo(z, function(z) z, n = 1), class = "uq_error_input")
})

test_that("integration over dates and difftimes is in seconds", {
  q <- uq_quantity(c(1, 1, 1), u = 0.1, id = "q", units = "m3/s")
  d <- as.Date("2024-01-01") + 0:2
  expect_equal(uq_integrate(q, time = d)@estimate, 3 * 86400)
  expect_equal(uq_integrate(q, time = d)@estimate, uq_integrate(q, time = as.POSIXct(d))@estimate)
  expect_equal(uq_integrate(q, time = as.difftime(0:2, units = "hours"))@estimate, 3 * 3600)
  expect_equal(uq_integrate(q, dt = as.difftime(15, units = "mins"))@estimate, 3 * 900)
})

test_that("tables carry limitations and an empirical marginal", {
  r <- uq_rainfall(c(1, 2), id = "r", calibration_rel = 0.05)
  expect_gt(length(r@limitations), 0)
  expect_identical(uq_from_tables(uq_to_tables(r))@limitations, r@limitations)
  set.seed(1)
  e <- uq_empirical(rexp(200), id = "e")
  back <- uq_from_tables(uq_to_tables(e))
  expect_equal(uq_sample(back, 100, seed = 2), uq_sample(e, 100, seed = 2))
  # tables written before these two existed still load
  old <- uq_to_tables(r)
  old$limitations <- old$marginal <- NULL
  expect_equal(uq_standard(uq_from_tables(old)), uq_standard(r))
})

test_that("bounds hold for every marginal distribution", {
  for (dist in c("normal", "uniform", "triangular", "lognormal")) {
    x <- uq_quantity(1, u = 1, id = "u", distribution = dist, bounds = c(0.2, 1.5))
    s <- uq_sample(x, 3000, seed = 1)
    expect_true(all(s >= 0.2 & s <= 1.5), info = dist)
    expect_gt(sd(s), 0.1)
  }
  # truncation, not clipping: a uniform truncated at zero is uniform on what is left
  u <- uq_sample(uq_quantity(1, u = 1, id = "u", distribution = "uniform", bounds = c(0, Inf)), 20000, seed = 2)
  expect_equal(mean(u), (1 + sqrt(3)) / 2, tolerance = 0.02)
  expect_error(uq_sample(uq_quantity(1, u = 0.1, id = "u", distribution = "uniform", bounds = c(5, 6)), 10),
               class = "uq_error_input")
})

test_that("uq_refit_bands() with a seed leaves the caller's random state alone", {
  d <- data.frame(x = 1:20, y = 1:20 + sin(1:20))
  f <- function(g) lm(y ~ x, g)
  set.seed(5)
  want <- runif(2)
  set.seed(5)
  got <- runif(1)
  a <- uq_refit_bands(d, f, coef, n_draws = 5, seed = 1)
  got <- c(got, runif(1))
  expect_identical(got, want)
  expect_identical(a, uq_refit_bands(d, f, coef, n_draws = 5, seed = 1))
  # without a seed the draws come from the caller's stream, which reach.rate relies on
  set.seed(1)
  b <- uq_refit_bands(d, f, coef, n_draws = 5)
  expect_equal(b$lower, a$lower)
})

test_that("dry steps add no rain to a simulated total", {
  # Five wet steps of 1 mm among 95 dry ones: 5 mm, not 9.4 mm.
  r <- uq_rainfall(c(rep(0, 95), rep(1, 5)), id = "g", resolution = 0.2)
  m <- uq_monte_carlo(r, sum, n = 4000, seed = 1)
  # u of the total: sqrt(5) * 0.2 / sqrt(12) = 0.1291. The mean's error is that over sqrt(4000).
  expect_equal(uq_standard(uq_weighted_sum(r, rep(1, 100))), sqrt(5) * 0.2 / sqrt(12))
  expect_lt(abs(m@mean - 5), 0.01)
  expect_lt(abs(m@sd - 0.1291), 0.006)
  expect_match(r@limitations, "dry steps", all = FALSE)
  # One reading, and one with a missing value
  expect_equal(uq_standard(uq_rainfall(0, id = "a", resolution = 0.2)), 0)
  expect_equal(uq_standard(uq_rainfall(1, id = "b", resolution = 0.2)), 0.2 / sqrt(12))
  gap <- uq_rainfall(c(0, NA, 1), id = "c", resolution = 0.2, undercatch = list(c = 0.1, u = 0))
  expect_equal(uq_standard(gap)[c(1, 3)], c(0, 0.2 / sqrt(12) / 0.9))
})

test_that("an average with a gauge missing is the average of the others", {
  x <- uq_quantity(c(10, NA, 4), u = 1, id = "x")
  # 0.5 and 0.25 become 2/3 and 1/3: 10 * 2/3 + 4 / 3 = 8, u = sqrt(4 + 1) / 3.
  a <- uq_weighted_sum(x, c(0.5, 0.25, 0.25), na.rm = TRUE, require_unit_sum = TRUE)
  expect_equal(a@estimate, 8)
  expect_equal(uq_standard(a), sqrt(5) / 3)
  expect_match(a@limitations, "scaled up", all = FALSE)
  # Two averages at once, the second wholly on the missing gauge
  both <- uq_weighted_sum(x, rbind(c(0.5, 0.25, 0.25), c(0, 1, 0)), na.rm = TRUE,
                          require_unit_sum = TRUE)
  expect_equal(both@estimate, c(8, NA))
  # A plain sum is not scaled: 5 + 1.
  expect_equal(uq_weighted_sum(x, c(0.5, 0.25, 0.25), na.rm = TRUE)@estimate, 6)
})

test_that("a gap in the window is not part of the integral", {
  q <- uq_quantity(rep(1, 10), u = 1, id = "q")
  at <- 900 * (0:9)
  # Steps 1, 2 and 10: three steps of 900 s, and by trapezium only the pair 1 to 2.
  expect_equal(uq_integrate(q, time = at, window = c(1, 2, 10))@estimate, 2700)
  expect_equal(uq_integrate(q, dt = 900, window = c(10, 1, 2))@estimate, 2700)
  for (how in list(list(time = at), list(dt = 900), list(dt = rep(900, 9)))) {
    out <- do.call(uq_integrate, c(list(q, rule = "trapezoid", window = c(1, 2, 10)), how))
    expect_equal(out@estimate, 900)
  }
  # The last step of a window lasts until the next reading: 10 s + 20 s, not 10 s + 10 s.
  uneven <- uq_quantity(rep(1, 3), u = 1, id = "u")
  expect_equal(uq_integrate(uneven, time = c(0, 10, 30), window = 1:2)@estimate, 30)
})

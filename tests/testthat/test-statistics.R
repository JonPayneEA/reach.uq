test_that("log residual statistics follow the stated formulas", {
  rated <- c(2, 5, 10, 20, 40)
  gauged <- c(2.1, 4.8, 10.5, 19.0, 41.0)
  r <- uq_log_residual_statistics(gauged, rated)
  e <- log(gauged) - log(rated)
  expect_equal(r$mean_log_bias, mean(e))
  expect_equal(r$sd_log, sqrt(sum((e - mean(e))^2) / 4))
  expect_equal(r$divisor, 4)
  expect_equal(r$factor, exp(r$sd_log))
  expect_equal(r$cv, sqrt(exp(r$sd_log^2) - 1))
  expect_false(isTRUE(all.equal(r$factor, r$cv)))        # F and CV are different quantities
  expect_equal(uq_see(gauged, rated), r$sd_log)
  expect_equal(uq_fse(gauged, rated), r$factor)
})

test_that("fitted-rating residuals use n - p, which is not interchangeable with n - 1", {
  rated <- c(2, 5, 10, 20, 40, 60)
  gauged <- rated * exp(c(0.02, -0.03, 0.01, 0.04, -0.02, 0.01))
  e <- log(gauged) - log(rated)
  p0 <- uq_log_residual_statistics(gauged, rated, n_params = 0)
  p3 <- uq_log_residual_statistics(gauged, rated, n_params = 3)
  expect_equal(p3$sd_log, sqrt(sum(e^2) / 3))
  expect_equal(p3$divisor, 3)
  expect_equal(p3$centre, "fitted")
  expect_false(isTRUE(all.equal(p0$sd_log, p3$sd_log)))
  expect_warning(too_few <- uq_log_residual_statistics(gauged[1:3], rated[1:3], n_params = 3),
                 class = "uq_warning_degrees_of_freedom")
  expect_true(is.na(too_few$sd_log))
})

test_that("missing and non-positive pairs are removed before n is counted", {
  rated <- c(2, 5, 10, 20, 40, 60, 0, 1)
  gauged <- c(2.1, NA, 10.5, 19.0, 41.0, 59, 3, -1)
  r <- uq_log_residual_statistics(gauged, rated)
  expect_equal(r$n, 5)                        # 8 pairs, 1 missing, 2 non-positive
  expect_equal(r$n_missing, 1)
  expect_equal(r$n_nonpositive, 2)
  ok <- c(1, 3, 4, 5, 6)
  e <- log(gauged[ok]) - log(rated[ok])
  expect_equal(r$sd_log, sd(e))              # divisor is the cleaned n - 1, not the original length
  expect_equal(r$divisor, 4)
  expect_error(uq_log_residual_statistics(1:3, 1:2), class = "uq_error_length")
})

test_that("SMR is the standard error of the mean log relationship", {
  G <- rbind(c(1, 0.5), c(1, 1.2))
  S <- matrix(c(0.01, 0.002, 0.002, 0.0004), 2)
  expect_equal(uq_smr(G, S), sqrt(diag(G %*% S %*% t(G))))
  expect_error(uq_smr(G, matrix(c(1, 2, 2, 1), 2)), class = "uq_error_covariance")
  expect_error(uq_smr(G, diag(3)), class = "uq_error_length")
})

test_that("log intervals are asymmetric in discharge and say what they are for", {
  i <- uq_log_interval(100, 0.1, k = 2, kind = "residual_variability")
  expect_equal(c(i@lower, i@upper), 100 * exp(c(-0.2, 0.2)))
  expect_gt(i@upper - 100, 100 - i@lower)
  expect_true(is.na(i@level))
  expect_match(i@basis, "residual_variability")
  expect_match(i@basis, "coverage not asserted")
  expect_error(uq_log_interval(100, 0.1), class = "uq_error_input")
  j <- uq_log_interval(100, 0.1, coverage = 0.95, kind = "mean_relationship")
  expect_equal(j@k, qnorm(0.975))
})

test_that("lognormal parameterisation distinguishes mean, median and geometric mean", {
  p <- uq_lognormal_params(mean = 100, cv = 0.2)
  expect_equal(p$sdlog^2, log(1 + 0.2^2))
  expect_equal(p$meanlog, log(100) - p$sdlog^2 / 2)
  expect_equal(p$mean, 100)
  expect_lt(p$median, 100)
  m <- uq_lognormal_params(median = 100, sdlog = 0.3)
  expect_equal(m$median, 100)
  expect_gt(m$mean, 100)
  expect_equal(uq_lognormal_params(gm = 100, sdlog = 0.3)$median, 100)
  expect_error(uq_lognormal_params(mean = 1, median = 1, cv = 1), class = "uq_error_input")
  expect_error(uq_lognormal_params(mean = -1, cv = 1), class = "uq_error_input")
  s <- rlnorm(1e5, p$meanlog, p$sdlog)
  expect_equal(mean(s), 100, tolerance = 0.01)
})

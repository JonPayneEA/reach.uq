# Segmented rating built from closures. In the ecosystem the rating object and
# its evaluation belong to reach.rate; here a closure stands in for it, which is
# exactly the adapter pattern reach.uq expects.

seg_rating <- function(h, C1, a1, b1, C2, a2, b2, h_break) {
  q1 <- C1 * pmax(h - a1, 0)^b1
  q2 <- C2 * pmax(h - a2, 0)^b2
  ifelse(h < h_break, q1, q2)
}

test_that("first-order and Monte Carlo agree away from a segment boundary", {
  h <- uq_quantity(c(1.0, 1.4, 3.0, 3.6), u = 0.005, id = "h")
  pars <- list(C1 = uq_quantity(8, u = 0.1, id = "C1"), a1 = uq_quantity(0.2, u = 0.005, id = "a1"),
               b1 = uq_quantity(1.5, u = 0.02, id = "b1"), C2 = uq_quantity(9.5, u = 0.15, id = "C2"),
               a2 = uq_quantity(0.1, u = 0.005, id = "a2"), b2 = uq_quantity(1.7, u = 0.03, id = "b2"))
  fn <- function(h, C1, a1, b1, C2, a2, b2) seg_rating(h, C1, a1, b1, C2, a2, b2, h_break = 2)
  inp <- c(list(h = h), pars)
  fo <- uq_propagate(inp, fn)
  mc <- uq_monte_carlo(inp, fn, n = 20000, seed = 4)
  expect_equal(uq_standard(fo), mc@sd, tolerance = 0.03)
})

test_that("near a boundary the first-order derivative is misleading and Monte Carlo is not", {
  # a rating with a step at h = 2 (a discontinuity): the derivative sees none of it
  fn <- function(h) ifelse(h < 2, 10 * h, 10 * h + 4)
  h <- uq_quantity(2.001, u = 0.01, id = "hb")
  fo <- uq_propagate(h, fn)
  mc <- uq_monte_carlo(h, fn, n = 20000, seed = 2)
  expect_equal(uq_standard(fo), 0.1, tolerance = 1e-3)
  expect_gt(mc@sd, 5 * uq_standard(fo))
})

test_that("shared rating parameters couple separate flood events", {
  C <- uq_quantity(10, u = 1, id = "rating_C")
  b <- uq_quantity(1.6, u = 0.05, id = "rating_b")
  peak1 <- uq_propagate(list(h = uq_quantity(2.5, u = 0.005, id = "h1"), C = C, b = b), function(h, C, b) C * h^b)
  peak2 <- uq_propagate(list(h = uq_quantity(3.1, u = 0.005, id = "h2"), C = C, b = b), function(h, C, b) C * h^b)
  rho <- uq_covariance(uq_combine(peak1, peak2), scale = "correlation")[1, 2]
  expect_gt(rho, 0.9)
  indep <- uq_propagate(list(h = uq_quantity(3.1, u = 0.005, id = "h3"),
                             C = uq_quantity(10, u = 1, id = "C_other"),
                             b = uq_quantity(1.6, u = 0.05, id = "b_other")), function(h, C, b) C * h^b)
  rho0 <- uq_covariance(uq_combine(peak1, indep), scale = "correlation")[1, 2]
  expect_equal(unname(rho0), 0)
})

test_that("a ratio of two discharges from one rating has far less uncertainty than from two", {
  h1 <- uq_quantity(2, u = 0, id = "ha"); h2 <- uq_quantity(3, u = 0, id = "hb2")
  C <- uq_quantity(10, u = 1, id = "Cs")
  q1 <- uq_propagate(list(h = h1, C = C), function(h, C) C * h^2)
  q2 <- uq_propagate(list(h = h2, C = C), function(h, C) C * h^2)
  shared <- uq_ratio(q2, q1)
  C2 <- uq_quantity(10, u = 1, id = "Cs2")
  q2b <- uq_propagate(list(h = h2, C = C2), function(h, C) C * h^2)
  indep <- uq_ratio(q2b, q1)
  expect_equal(uq_standard(shared), 0, tolerance = 1e-9)     # C cancels exactly
  expect_gt(uq_standard(indep), 0.1)
})

test_that("reach.rate is used when present", {
  skip_if_not_installed("reach.rate")
  expect_true(is.function(getExportedValue("reach.rate", "apply_rating")))
})

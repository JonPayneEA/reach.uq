test_that("numerical and analytical Jacobians agree for a power-law rating", {
  h <- uq_quantity(c(1.5, 2, 2.6), u = 0.01, id = "h")
  pars <- list(C = uq_quantity(10, u = 0.2, id = "C"), a = uq_quantity(0.1, u = 0.005, id = "a"),
               b = uq_quantity(1.6, u = 0.03, id = "b"))
  fn <- function(h, C, a, b) C * (h - a)^b
  jac <- function(h, C, a, b) {
    d <- h - a
    list(C * b * d^(b - 1), d^b, -C * b * d^(b - 1), C * d^b * log(d))
  }
  inp <- c(list(h = h), pars)
  qa <- uq_propagate(inp, fn, jacobian = jac)
  qn <- uq_propagate(inp, fn)
  expect_equal(uq_standard(qn), uq_standard(qa), tolerance = 1e-6)
  expect_equal(unname(uq_covariance(qn)), unname(uq_covariance(qa)), tolerance = 1e-5)
  # hand calculation at the first element
  d <- 1.5 - 0.1
  J <- c(10 * 1.6 * d^0.6, d^1.6, -10 * 1.6 * d^0.6, 10 * d^1.6 * log(d))
  u <- c(0.01, 0.2, 0.005, 0.03)
  expect_equal(uq_standard(qa)[1], sqrt(sum((J * u)^2)))
})

test_that("rating parameter uncertainty stays shared across the series", {
  h <- uq_quantity(c(1.5, 2, 2.6), u = 0, id = "h")
  C <- uq_quantity(10, u = 1, id = "C")
  Q <- uq_propagate(list(h = h, C = C), function(h, C) C * h^2)
  R <- uq_covariance(Q, scale = "correlation")
  expect_equal(unname(R), matrix(1, 3, 3), tolerance = 1e-9)
  comp <- uq_components(Q)
  expect_equal(comp$source, "C")
})

test_that("a shared datum error cancels in a peak minus baseline difference after the rating", {
  stage <- uq_shared_source(uq_quantity(c(1, 3), u = 0, id = "stage"), "datum", 0.01)
  Q <- uq_propagate(stage, function(h) 10 * h^2)
  # peak (h = 3) minus baseline (h = 1): the datum shifts both, with different gradients
  R <- uq_difference(uq_subset(Q, 2), uq_subset(Q, 1))
  expect_equal(uq_standard(R), abs(60 - 20) * 0.01, tolerance = 1e-6)
})

test_that("monotone sources through chained propagation are conserved", {
  x <- uq_quantity(2, u = 0.1, id = "x")
  y <- uq_propagate(x, function(x) 3 * x)
  z <- uq_propagate(y, function(y) y + 1)
  expect_equal(uq_standard(z), 0.3, tolerance = 1e-6)
  expect_equal(uq_standard(uq_difference(y, uq_convert(x, 3))), 0, tolerance = 1e-6)
})

test_that("nonlinear propagation is first-order accurate for small uncertainty", {
  x <- uq_quantity(5, u = 0.001, id = "x")
  y <- uq_propagate(x, exp)
  expect_equal(uq_standard(y), exp(5) * 0.001, tolerance = 1e-6)
  big <- uq_quantity(1, u = 0.5, id = "bx")
  yb <- uq_propagate(big, exp)
  mc <- uq_monte_carlo(big, exp, n = 20000, seed = 1)
  expect_gt(abs(mc@sd - uq_standard(yb)) / mc@sd, 0.05)   # first-order is visibly off here
})

test_that("physical bounds switch the difference scheme and are never violated", {
  seen <- numeric()
  f <- function(x) { seen <<- c(seen, x); sqrt(x) }
  x <- uq_quantity(1e-8, u = 1e-9, bounds = c(0, Inf), id = "x")
  y <- uq_propagate(x, f, step = 1e-3)
  expect_true(all(seen >= 0))
  expect_true(is.finite(uq_standard(y)))
  at_bound <- uq_quantity(0, u = 0.1, bounds = c(0, Inf), id = "z")
  seen <- numeric()
  r <- uq_propagate(at_bound, function(x) { seen <<- c(seen, x); x^2 + x }, step = 1e-5)
  expect_true(all(seen >= 0))
  expect_equal(uq_standard(r), 0.1, tolerance = 1e-4)    # derivative 1 at zero
})

test_that("invalid evaluations warn and yield NA, never zero", {
  x <- uq_quantity(c(-1, 4), u = 0.1, id = "x")
  ws <- character()
  y <- withCallingHandlers(
    uq_propagate(x, function(x) suppressWarnings(log(x))),
    warning = function(w) { ws <<- c(ws, class(w)); invokeRestart("muffleWarning") })
  expect_true("uq_warning_invalid_evaluation" %in% ws)
  expect_true(is.na(uq_standard(y)[1]))
  expect_equal(uq_standard(y)[2], 0.1 / 4, tolerance = 1e-6)
})

test_that("numerical differentiation warns when the step is not converged", {
  x <- uq_quantity(0.3, u = 0.01, id = "x")
  expect_warning(uq_propagate(x, function(x) sin(1000 * x), step = 1e-2),
                 class = "uq_warning_convergence")
  expect_no_warning(uq_propagate(x, function(x) sin(1000 * x), step = 1e-7))
})

test_that("general mode handles outputs that depend on every input", {
  x <- uq_quantity(c(1, 2, 3), u = c(0.1, 0.2, 0.3), id = "x")
  f <- function(x) c(sum(x), prod(x))
  y <- uq_propagate(x, f, structure = "general")
  expect_equal(y@estimate, c(6, 6))
  J <- rbind(c(1, 1, 1), c(6, 3, 2))
  S <- J %*% diag(c(0.01, 0.04, 0.09)) %*% t(J)
  expect_equal(unname(uq_covariance(y)), S, tolerance = 1e-5)
  yj <- uq_propagate(x, f, structure = "general", jacobian = function(x) J)
  expect_equal(unname(uq_covariance(yj)), S, tolerance = 1e-12)
  expect_error(uq_propagate(x, f), class = "uq_error_length")     # elementwise needs matching length
})

test_that("multiple outputs from one series keep their joint covariance", {
  s <- uq_shared_source(uq_quantity(c(1, 2, 3), u = 0.1, id = "s"), "z", 0.2)
  W <- rbind(c(0, 0, 1), c(1, 0, 0))                       # peak and baseline
  pb <- uq_weighted_sum(s, W)
  expect_equal(uq_standard(uq_weighted_sum(pb, c(1, -1))), sqrt(2) * 0.1)
})

test_that("time integration weights follow the rule", {
  Q <- uq_quantity(rep(2, 5), u = 0, id = "Q")
  expect_equal(uq_integrate(Q, dt = 10)@estimate, 100)
  expect_equal(uq_integrate(Q, dt = 10, rule = "trapezoid")@estimate, 80)
  Qv <- uq_quantity(c(0, 2, 4), u = 0, id = "Qv")
  expect_equal(uq_integrate(Qv, time = c(0, 10, 30), rule = "trapezoid")@estimate, 10 + 60)
  w <- uq_integrate(uq_quantity(rep(1, 10), u = 1, id = "w"), dt = 5, window = 3:6)
  expect_equal(uq_standard(w), 5 * sqrt(4))
  tz <- uq_integrate(uq_quantity(rep(1, 10), u = 1, id = "w2"), dt = 5, rule = "trapezoid", window = 3:6)
  expect_equal(tz@estimate, 15)
  expect_error(uq_integrate(Q), class = "uq_error_input")
  expect_error(uq_integrate(Q, dt = -1), class = "uq_error_input")
})

test_that("event volume: discharge m3/s times seconds gives m3", {
  Q <- uq_quantity(rep(10, 96), u = 0.5, units = "m3/s", id = "Qv")
  V <- uq_integrate(Q, dt = 900, units = "m3")
  expect_equal(V@estimate, 10 * 900 * 96)
  expect_equal(V@units, "m3")
})

test_that("water balance keeps shared terms and standardises", {
  P <- uq_shared_source(uq_quantity(900, u = 0, id = "P", units = "mm"), "rain_bias", 30)
  ET <- uq_shared_source(uq_quantity(300, u = 0, id = "ET", units = "mm"), "rain_bias", 10)
  Q <- uq_quantity(500, u = 25, id = "Q", units = "mm")
  dS <- uq_quantity(0, u = 20, id = "dS", units = "mm")
  B <- uq_water_balance(P, Q, ET, dS)
  expect_equal(B@estimate, 100)
  expect_equal(uq_standard(B), sqrt((30 - 10)^2 + 25^2 + 20^2))
  expect_equal(uq_standardised(B), 100 / uq_standard(B))
  expect_true(is.na(uq_standardised(uq_quantity(1, u = 0, id = "zz"))))
})

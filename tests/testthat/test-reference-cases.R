# Reference cases A to H of the specification (section 45.2).

test_that("A: independent sum", {
  s <- uq_sum(uq_quantity(10, u = 2, id = "x"), uq_quantity(20, u = 3, id = "y"))
  expect_equal(uq_standard(s), sqrt(13))
  expect_equal(s@estimate, 30)
})

test_that("B and C: perfectly correlated sum and difference", {
  x <- uq_quantity(c(10, 20), u = c(2, 3), correlation = 1, id = "c")
  expect_equal(uq_standard(uq_weighted_sum(x, c(1, 1))), 5)
  expect_equal(uq_standard(uq_weighted_sum(x, c(1, -1))), 1, tolerance = 1e-12)
})

test_that("B and C also hold for separate quantities correlated by uq_correlate", {
  x <- uq_quantity(10, u = 2, id = "x")
  y <- uq_correlate(x, uq_quantity(20, u = 3, id = "y"), rho = 1)
  expect_equal(uq_standard(uq_sum(x, y)), 5)
  expect_equal(uq_standard(uq_difference(x, y)), 1, tolerance = 1e-12)
})

test_that("D: shared uncertainty cancels, independent copies do not", {
  x <- uq_quantity(10, u = 2, id = "x")
  expect_equal(uq_standard(uq_difference(x, x)), 0)
  x2 <- uq_quantity(10, u = 2, id = "x2")
  expect_equal(uq_standard(uq_difference(x, x2)), sqrt(8))
  v <- uq_quantity(c(1, 2, 3), u = 0.5, id = "v")
  expect_equal(uq_standard(uq_difference(v, v)), c(0, 0, 0))
})

test_that("E: rating derivative, analytical and numerical", {
  h <- uq_quantity(2, u = 0.01, units = "m", id = "h")
  q_a <- uq_propagate(h, function(h) 10 * h^2, jacobian = function(h) list(20 * h))
  q_n <- uq_propagate(h, function(h) 10 * h^2)
  expect_equal(q_a@estimate, 40)
  expect_equal(uq_standard(q_a), 0.4)
  expect_equal(uq_standard(q_n), 0.4, tolerance = 1e-6)
  expect_equal(q_n@provenance$jacobian, "numerical")
})

test_that("F: catchment rainfall, independent and perfectly correlated gauges", {
  g <- uq_combine(uq_quantity(10, u = 2, id = "g1"), uq_quantity(12, u = 2, id = "g2"))
  expect_equal(uq_standard(uq_weighted_sum(g, c(0.5, 0.5), require_unit_sum = TRUE)), sqrt(2))
  gc <- uq_quantity(c(10, 12), u = 2, correlation = 1, id = "gc")
  expect_equal(uq_standard(uq_weighted_sum(gc, c(0.5, 0.5))), 2)
  expect_error(uq_weighted_sum(g, c(0.5, 0.6), require_unit_sum = TRUE), class = "uq_error_weights")
})

test_that("G: flood response at correlation 0, 0.5 and 1", {
  expected <- c(sqrt(125), sqrt(75), 5)
  for (i in 1:3) {
    rho <- c(0, 0.5, 1)[i]
    p <- uq_quantity(100, u = 10, id = "peak")
    b <- uq_correlate(p, uq_quantity(50, u = 5, id = "base"), rho)
    expect_equal(uq_standard(uq_difference(p, b)), expected[i], tolerance = 1e-12)
  }
})

test_that("H: cumulative uncertainty, independent against shared", {
  ind <- uq_quantity(rep(1, 100), u = 1, id = "ind")
  expect_equal(uq_standard(uq_weighted_sum(ind, rep(1, 100))), 10)
  sys <- uq_shared_source(uq_quantity(rep(1, 100), u = 0, id = "sys0"), "sys", 1)
  expect_equal(uq_standard(uq_weighted_sum(sys, rep(1, 100))), 100)
  # the two together, still without an n x n matrix
  both <- uq_shared_source(ind, "sys2", 1)
  expect_equal(uq_standard(uq_weighted_sum(both, rep(1, 100))), sqrt(100 + 100^2))
})

test_that("mathematical properties", {
  x <- uq_quantity(c(4, 9), u = c(1, 2), id = "x")
  # identity, zero uncertainty, scaling, unit conversion
  expect_equal(uq_standard(uq_convert(x, 1)), uq_standard(x))
  z <- uq_quantity(5, u = 0, id = "z")
  expect_equal(uq_standard(uq_sum(z, z)), 0)
  expect_equal(uq_standard(uq_convert(x, 3)), 3 * uq_standard(x))
  expect_equal(uq_standard(uq_convert(x, -3, offset = 7)), 3 * uq_standard(x))
  expect_equal(uq_convert(x, 3, offset = 7)@estimate, 3 * x@estimate + 7)
  mm <- uq_quantity(1500, u = 2, units = "mm", id = "mm")
  m <- uq_convert(mm, 0.001, units = "m")
  expect_equal(c(m@estimate, uq_standard(m)), c(1.5, 0.002))
  expect_equal(m@units, "m")
})

test_that("units are enforced for sums", {
  a <- uq_quantity(1, u = 0.1, units = "m", id = "a")
  b <- uq_quantity(1, u = 0.1, units = "mm", id = "b")
  expect_error(uq_sum(a, b), class = "uq_error_units")
})

test_that("product and ratio follow the first-order formulas", {
  x <- uq_quantity(10, u = 1, id = "x")
  y <- uq_quantity(5, u = 0.5, id = "y")
  p <- uq_product(x, y)
  expect_equal(uq_standard(p)^2, 5^2 * 1 + 10^2 * 0.25)
  r <- uq_ratio(x, y)
  expect_equal(r@estimate, 2)
  expect_equal(uq_standard(r)^2, 1 / 25 + 100 * 0.25 / 625)
  # with covariance through a shared source: formula for the ratio
  s <- uq_shared_source(uq_quantity(10, u = 0, id = "x0"), "common", 1)
  t <- uq_shared_source(uq_quantity(5, u = 0, id = "y0"), "common", 0.5)
  cov_xy <- 1 * 0.5
  expect_equal(uq_standard(uq_ratio(s, t))^2,
               1 / 25 + 100 * 0.25 / 625 - 2 * 10 / 125 * cov_xy)
})

test_that("ratio warns when the denominator can approach zero", {
  x <- uq_quantity(1, u = 0.1, id = "x")
  y <- uq_quantity(0.2, u = 0.1, id = "y")
  expect_warning(uq_ratio(x, y), class = "uq_warning_denominator")
  expect_error(uq_ratio(x, uq_quantity(0, u = 0, id = "zero")), class = "uq_error_input")
})

test_that("a scalar parameter keeps one identity when recycled across a series", {
  h <- uq_quantity(c(1, 2, 3), u = 0, id = "h")
  C <- uq_quantity(10, u = 1, id = "C")
  Q <- uq_product(h, C)
  S <- uq_covariance(Q)
  # all three discharges share C: perfect correlation
  expect_equal(unname(uq_covariance(Q, scale = "correlation")), matrix(1, 3, 3))
  expect_equal(uq_standard(Q), c(1, 2, 3))
  # and the sum is 6 * u(C), not sqrt(1 + 4 + 9) * u(C)
  expect_equal(uq_standard(uq_weighted_sum(Q, rep(1, 3))), 6)
})

test_that("a scalar used twice is one source", {
  C <- uq_quantity(10, u = 1, id = "C")
  expect_equal(uq_standard(uq_difference(uq_convert(C, 2), C)), 1)
  expect_equal(uq_standard(uq_sum(C, C)), 2)
})

test_that("elements of one series stay correlated through subsetting", {
  s <- uq_shared_source(uq_quantity(c(5, 9, 6), u = 1, id = "ser"), "zero", 2)
  rise <- uq_difference(uq_subset(s, 2), uq_subset(s, 1))
  expect_equal(uq_standard(rise), sqrt(2))                  # shared zero cancels, noise adds
  expect_equal(uq_standard(uq_difference(uq_subset(s, 2), uq_subset(s, 2))), 0)
  expect_error(uq_subset(s, 4), class = "uq_error_input")
  big <- uq_quantity(rep(1, 6000), u = 1, id = "bg")
  expect_error(uq_subset(big, 1:6000), class = "uq_error_size")
})

test_that("combine preserves dependence and keeps duplicates perfectly correlated", {
  a <- uq_shared_source(uq_quantity(1, u = 0.1, id = "a"), "common", 0.3)
  b <- uq_shared_source(uq_quantity(2, u = 0.2, id = "b"), "common", 0.3)
  j <- uq_combine(a, b)
  expect_equal(unname(uq_covariance(j))[1, 2], 0.09)
  dup <- uq_combine(a, a)
  expect_equal(uq_standard(uq_weighted_sum(dup, c(1, -1))), 0)
  v <- uq_quantity(c(1, 2), u = 1, id = "v")
  dv <- uq_combine(v, v)
  expect_equal(unname(uq_covariance(dv, scale = "correlation")[1, 3]), 1)
  expect_equal(uq_standard(uq_weighted_sum(dv, c(1, 0, -1, 0))), 0)
})

test_that("shared source identifiers are validated", {
  x <- uq_quantity(1, u = 1, id = "x")
  expect_error(uq_shared_source(x, "bad::3", 1), class = "uq_error_input")
  expect_error(uq_shared_source(x, "", 1), class = "uq_error_input")
  expect_error(uq_shared_source(x, "s", -1), class = "uq_error_input")
})

test_that("groups give one independent draw per period", {
  h <- uq_quantity(rep(1, 4), u = 0, id = "h")
  h <- uq_shared_source(h, "datum", 0.01, groups = c("p1", "p1", "p2", "p2"))
  R <- uq_covariance(h, scale = "correlation")
  expect_equal(unname(R[1, 2]), 1)
  expect_equal(unname(R[1, 3]), 0)
})

test_that("relative shared sources scale with the estimate", {
  p <- uq_quantity(c(2, 4), u = 0, id = "p")
  p <- uq_shared_source(p, "undercatch", 0.1, relative = TRUE)
  expect_equal(uq_standard(p), c(0.2, 0.4))
  expect_equal(uq_standard(uq_weighted_sum(p, c(1, 1))), 0.6)
})

test_that("missing values propagate as NA, never as zero", {
  x <- uq_quantity(c(1, NA, 3), u = 0.5, id = "x")
  expect_equal(uq_standard(x), c(0.5, NA, 0.5))
  expect_true(is.na(uq_standard(uq_weighted_sum(x, c(1, 1, 1)))))
  r <- uq_weighted_sum(x, c(1, 1, 1), na.rm = TRUE)
  expect_equal(uq_standard(r), sqrt(0.5))
  expect_match(r@limitations, "missing element", all = FALSE)
  expect_equal(uq_summary(x)$note[2], "missing estimate")
})

test_that("u is required: missing evidence is not zero", {
  expect_error(uq_quantity(1), class = "uq_error_input")
  expect_equal(uq_standard(uq_quantity(1, u = 0)), 0)
  expect_error(uq_quantity(1, u = -1), class = "uq_error_input")
  expect_error(uq_quantity(1, u = NA_real_), class = "uq_error_input")
  expect_error(uq_quantity("a", u = 1), class = "uq_error_input")
})

test_that("a lognormal quantity must be positive", {
  expect_error(uq_quantity(c(1, -1), u = 0.1, distribution = "lognormal"), class = "uq_error_input")
})

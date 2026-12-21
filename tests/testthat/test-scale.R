test_that("a ten-year 15-minute record is handled without a dense covariance", {
  skip_on_cran()
  n <- 350640L                                  # ten years at 15 minutes
  Q <- uq_quantity(rep(5, n), u = 0.5, units = "m3/s", id = "Q")
  Q <- uq_shared_source(Q, "rating", 0.1, relative = TRUE)
  V <- uq_integrate(Q, dt = 900, units = "m3")
  expected <- sqrt(n * (0.5 * 900)^2 + (0.1 * 5 * n * 900)^2)
  expect_equal(uq_standard(V), expected, tolerance = 1e-9)
  expect_lt(as.numeric(object.size(Q)) / 2^20, 200)    # megabytes, not the 980 GB a dense matrix needs
  expect_error(uq_covariance(Q), class = "uq_error_size")
})

test_that("propagation through a long series is elementwise and cheap", {
  skip_on_cran()
  n <- 100000L
  h <- uq_quantity(seq(0.5, 3, length.out = n), u = 0.005, id = "h")
  h <- uq_shared_source(h, "datum", 0.01)
  C <- uq_quantity(10, u = 0.2, id = "C")
  Q <- uq_propagate(list(h = h, C = C), function(h, C) C * h^1.6)
  expect_equal(length(Q@estimate), n)
  i <- 5000
  d <- h@estimate[i]
  J <- c(10 * 1.6 * d^0.6, d^1.6)
  expect_equal(uq_standard(Q)[i], sqrt((J[1]^2) * (0.005^2 + 0.01^2) + (J[2] * 0.2)^2), tolerance = 1e-6)
})

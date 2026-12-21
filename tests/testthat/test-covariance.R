test_that("valid covariance matrices pass, including singular ones", {
  expect_true(uq_cov_validate(matrix(c(4, 6, 6, 9), 2))$valid)      # singular
  expect_true(uq_cov_validate(diag(3))$valid)
})

test_that("invalid covariance matrices are rejected, never repaired", {
  bad <- matrix(c(1, 2, 2, 1), 2)                                   # eigenvalue -1
  expect_error(uq_cov_validate(bad), class = "uq_error_covariance")
  expect_false(uq_cov_validate(bad, action = "report")$valid)
  expect_error(uq_cov_validate(matrix(c(1, 0.5, 0.4, 1), 2)), class = "uq_error_covariance")  # asymmetric
  expect_error(uq_cov_validate(matrix(c(1, NA, NA, 1), 2)), class = "uq_error_covariance")
  expect_error(uq_cov_validate(matrix(1:6, 2)), class = "uq_error_covariance")
  expect_error(uq_cov_validate(matrix(c(2, 0, 0, 2), 2), unit_diagonal = TRUE), class = "uq_error_covariance")
  keep <- bad
  try(uq_cov_validate(keep), silent = TRUE)
  expect_identical(keep, bad)
  expect_error(uq_quantity(c(1, 2), u = c(1, 1), correlation = bad), class = "uq_error_covariance")
  expect_error(uq_quantity(c(1, 2), covariance = bad), class = "uq_error_covariance")
})

test_that("covariance is built as D R D and recovered from loadings", {
  S <- uq_cov_from_cor(c(2, 3), 0.5)
  expect_equal(S, matrix(c(4, 3, 3, 9), 2))
  q <- uq_quantity(c(1, 2), covariance = S, id = "q")
  expect_equal(unname(uq_covariance(q)), S, tolerance = 1e-12)
  expect_equal(q@provenance$factorisation$rank, 2L)
  expect_lt(q@provenance$factorisation$max_abs_error, 1e-10)
})

test_that("equicorrelation bounds are enforced", {
  expect_error(uq_quantity(c(1, 2, 3), u = 1, correlation = -0.9), class = "uq_error_covariance")
  q <- uq_quantity(c(1, 2, 3), u = 1, correlation = 0.5, id = "e")
  expect_equal(unname(uq_covariance(q, scale = "correlation"))[1, 2], 0.5)
})

test_that("dense covariance is refused above the size guard", {
  big <- uq_quantity(rep(1, 6000), u = 1, id = "big")
  expect_error(uq_covariance(big), class = "uq_error_size")
})

test_that("datum structure: shared error gives constant off-diagonal covariance", {
  h <- uq_shared_source(uq_quantity(c(1, 2, 3), u = 0.002, id = "stage"), "gauge_zero", 0.005)
  S <- uq_covariance(h)
  expect_equal(S[1, 2], 0.005^2)
  expect_equal(S[1, 3], 0.005^2)
  expect_equal(diag(S), rep(0.005^2 + 0.002^2, 3))
})

test_that("kernel dependence keeps marginal variances exact and records the truncation", {
  x <- uq_correlated(rep(0, 60), u = 0.2, positions = 1:60, range = 8, retain = 0.95, id = "k")
  expect_equal(uq_standard(x), rep(0.2, 60), tolerance = 1e-12)
  f <- x@provenance$factorisation
  expect_lt(f$rank, 60)
  expect_gte(f$retained_variance_fraction, 0.95)
  full <- uq_correlated(rep(0, 60), u = 0.2, positions = 1:60, range = 8, rank = 60, id = "k2")
  R <- uq_covariance(full, scale = "correlation")
  expect_equal(unname(R[1, 2]), exp(-1 / 8), tolerance = 1e-8)
  expect_equal(unname(R[1, 10]), exp(-9 / 8), tolerance = 1e-8)
  # spatial: coordinates
  xy <- cbind(c(0, 1, 5), c(0, 0, 0))
  sp <- uq_correlated(c(1, 1, 1), u = 1, positions = xy, kernel = "gaussian", range = 2, rank = 3, id = "sp")
  expect_equal(unname(uq_covariance(sp)[1, 3]), exp(-25 / 8), tolerance = 1e-8)
})

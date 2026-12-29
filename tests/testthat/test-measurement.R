stage_profile <- function(u_inst = 0.002, u_datum = 0.005) {
  uq_instrument_profile("demo", "0.1", "transducer", components = list(
    uq_component("accuracy", standard_uncertainty = u_inst),
    uq_component("datum", standard_uncertainty = u_datum, dependence_group = "zero")))
}

test_that("stage: instrument terms combine in quadrature, datum is shared", {
  h <- uq_stage(c(1.2, 1.5, 2.1), stage_profile(), id = "A", units = "m")
  expect_equal(uq_standard(h), rep(sqrt(0.002^2 + 0.005^2), 3))
  S <- uq_covariance(h)
  expect_equal(S[1, 2], 0.005^2)
  expect_equal(S[2, 3], 0.005^2)
  expect_equal(h@units, "m")
  # a single scalar budget agrees with the closed form
  b <- uq_budget(uq_component("a", standard_uncertainty = 0.002), uq_component("d", standard_uncertainty = 0.005))
  expect_equal(uq_standard(b), sqrt(0.002^2 + 0.005^2))
})

test_that("components in one dependence group add coherently, not in quadrature", {
  b <- uq_budget(uq_component("z1", standard_uncertainty = 3, dependence_group = "g"),
                 uq_component("z2", standard_uncertainty = 4, dependence_group = "g"),
                 uq_component("n", standard_uncertainty = 12))
  expect_equal(uq_standard(b), sqrt(7^2 + 12^2))
  neg <- uq_budget(uq_component("z1", standard_uncertainty = 3, dependence_group = "g"),
                   uq_component("z2", standard_uncertainty = 3, sensitivity = -1, dependence_group = "g"))
  expect_equal(uq_standard(neg), 0)
})

test_that("two gauges do not share a datum unless told to", {
  a <- uq_stage(c(1, 2), stage_profile(), id = "gaugeA")
  b <- uq_stage(c(1, 2), stage_profile(), id = "gaugeB")
  expect_equal(uq_covariance(a, b)[1, 1], 0)
  # same id: the same gauge, so the same datum
  a2 <- uq_stage(c(3, 4), stage_profile(), id = "gaugeA_later", gauge_id = "gaugeA")
  a1 <- uq_stage(c(1, 2), stage_profile(), id = "gaugeA_early", gauge_id = "gaugeA")
  expect_equal(uq_covariance(a1, a2)[1, 1], 0.005^2)   # shared datum, independent noise
})

test_that("datum periods give independent errors per period", {
  h <- uq_stage(rep(1, 4), stage_profile(), id = "G", periods = c("p1", "p1", "p2", "p2"))
  S <- uq_covariance(h)
  expect_equal(S[1, 2], 0.005^2)
  expect_equal(S[1, 3], 0)
})

test_that("an unassessed component is never counted as zero", {
  p <- uq_instrument_profile("blank", "0.1", "transducer", components = list(
    uq_component("accuracy"), uq_component("datum", dependence_group = "zero", standard_uncertainty = 0.01)))
  expect_error(uq_stage(c(1, 2), p), class = "uq_error_unassessed")
  h <- uq_stage(c(1, 2), p, allow_unassessed = TRUE, id = "x")
  expect_match(h@limitations, "not assessed: accuracy", all = FALSE)
  expect_equal(uq_standard(h), c(0.01, 0.01))
  expect_equal(p$components[[1]]@evidence_status, "required")
  expect_error(uq_budget(uq_component("a"))@components |> uq_budget() |> uq_standard(), class = "uq_error_unassessed")
})

test_that("illustrative profiles say so in the result", {
  h <- uq_stage(1, stage_profile(), id = "s")
  expect_equal(h@provenance$profile_status, "illustrative")
})

test_that("duplicate component ids are rejected", {
  expect_error(uq_budget(uq_component("a", standard_uncertainty = 1), uq_component("a", standard_uncertainty = 2)))
  expect_error(uq_instrument_profile("p", "1", "t", list(uq_component("a"), uq_component("a"))), class = "uq_error_input")
})

test_that("profiles read from YAML carry no invented values", {
  skip_if_not_installed("yaml")
  f <- system.file("measurement_profiles", "example_pressure_transducer.yml", package = "reach.uq")
  if (!nzchar(f)) f <- file.path("..", "..", "inst", "measurement_profiles", "example_pressure_transducer.yml")
  p <- uq_read_profile(f)
  expect_equal(p$status, "illustrative")
  expect_true(all(is.na(vapply(p$components, function(k) k@standard_uncertainty, 0))))
  expect_equal(p$components[[2]]@dependence_group, "gauge_zero")
  expect_error(uq_stage(1, p), class = "uq_error_unassessed")
})

test_that("Type B conversions and resolution", {
  expect_equal(uq_type_b(0.6, "rectangular"), 0.6 / sqrt(3))
  expect_equal(uq_type_b(0.6, "triangular"), 0.6 / sqrt(6))
  expect_equal(uq_type_b(0.6, "normal", k = 2), 0.3)
  expect_equal(uq_resolution(0.01), 0.01 / sqrt(12))
  expect_error(uq_type_b(0.6), class = "uq_error_input")            # distribution must be stated
  expect_error(uq_type_b(0.6, "normal"), class = "uq_error_input")  # k required
})

test_that("Type A evaluation and the autocorrelation warning", {
  x <- c(10.1, 9.9, 10.2, 10.0, 9.8)
  a <- uq_type_a(x)
  expect_equal(a$u_mean, sd(x) / sqrt(5))
  expect_equal(a$df, 4)
  expect_equal(uq_type_a(c(x, NA))$n_missing, 1)
  set.seed(1)
  ar <- as.numeric(arima.sim(list(ar = 0.9), n = 200))
  expect_warning(uq_type_a(ar), class = "uq_warning_autocorrelation")
  expect_error(uq_type_a(1), class = "uq_error_input")
})

test_that("rainfall undercatch: first-order result matches the specified derivatives", {
  p <- uq_quantity(c(2, 5, 10), u = 0.1, units = "mm", id = "g1")
  t <- uq_rainfall_undercatch(p, c = 0.2, u_c = 0.02)
  expect_equal(t@estimate, c(2, 5, 10) / 0.8)
  J_p <- 1 / 0.8
  J_c <- c(2, 5, 10) / 0.8^2
  expect_equal(uq_standard(t), sqrt((J_p * 0.1)^2 + (J_c * 0.02)^2), tolerance = 1e-9)
  expect_equal(t@bounds, c(0, Inf))
  expect_error(uq_rainfall_undercatch(p, c = 1, u_c = 0.1), class = "uq_error_input")
  expect_error(uq_rainfall_undercatch(p, c = 0.1), class = "uq_error_input")   # u_c required
})

test_that("rainfall: the calibration bias is shared and accumulation is proportional", {
  g <- uq_rainfall(rep(2, 100), id = "g", calibration_rel = 0.05, random_rel = 0.1, resolution = 0.2)
  u_ind <- sqrt((0.1 * 2)^2 + uq_resolution(0.2)^2)
  tot <- uq_weighted_sum(g, rep(1, 100))
  expect_equal(uq_standard(tot), sqrt(100 * u_ind^2 + (100 * 2 * 0.05)^2), tolerance = 1e-9)
  expect_true(is.finite(uq_standard(g)[1]))
})

test_that("rainfall: omitted components are recorded as not assessed", {
  g <- uq_rainfall(c(0, 1, 2), id = "g", resolution = 0.2)
  expect_match(paste(g@limitations, collapse = " "), "not assessed: calibration_relative")
  expect_match(paste(g@limitations, collapse = " "), "not assessed: undercatch")
  expect_equal(g@bounds, c(0, Inf))
  expect_error(uq_rainfall(c(-1, 1), id = "n"), class = "uq_error_input")
})

test_that("rainfall: gauges that name the same calibration source share it", {
  a <- uq_rainfall(c(2, 2), id = "ga", calibration_rel = 0.1, calibration_id = "sensor_batch")
  b <- uq_rainfall(c(4, 4), id = "gb", calibration_rel = 0.1, calibration_id = "sensor_batch")
  c0 <- uq_rainfall(c(4, 4), id = "gc", calibration_rel = 0.1)
  expect_equal(uq_covariance(a, b)[1, 1], 0.2 * 0.4)
  expect_equal(uq_covariance(a, c0)[1, 1], 0)
  g <- uq_combine(a, b)
  expect_equal(uq_standard(uq_weighted_sum(g, c(0.25, 0.25, 0.25, 0.25))), 0.25 * (2 * 0.2 + 2 * 0.4))
})

test_that("rainfall realisations are non-negative and are not clipped", {
  g <- uq_rainfall(c(0, 0.2, 0.2), id = "tiny", resolution = 0.5, random_rel = 0.3)
  s <- uq_sample(g, 20000, seed = 1)
  expect_true(all(s >= 0))
  expect_equal(sum(s[, 2:3] == 0), 0)
})

test_that("catchment rainfall: shared gauge bias does not average out", {
  gs <- lapply(1:4, function(i) uq_rainfall(10, id = paste0("g", i), random_rel = 0.1, calibration_rel = 0.05,
                                            calibration_id = "common_bias"))
  G <- do.call(uq_combine, gs)
  pc <- uq_weighted_sum(G, rep(0.25, 4), require_unit_sum = TRUE)
  expect_equal(uq_standard(pc), sqrt(4 * (0.25 * 1)^2 + (10 * 0.05)^2), tolerance = 1e-9)
})

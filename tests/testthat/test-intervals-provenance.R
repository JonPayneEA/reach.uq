test_that("expanded uncertainty does not claim coverage", {
  x <- uq_quantity(10, u = 0.5, id = "x")
  i <- uq_expanded(x, k = 2)
  expect_equal(c(i@lower, i@upper), c(9, 11))
  expect_true(is.na(i@level))
  expect_equal(i@type, "expanded_uncertainty")
  j <- uq_expanded(x, coverage = 0.95)
  expect_equal(j@k, qnorm(0.975))
  expect_match(j@basis, "Gaussian")
  expect_equal(uq_bounds(x, level = 0.9)@level, 0.9)
})

test_that("an expanded interval crossing a physical bound is reported, not clipped", {
  x <- uq_quantity(0.1, u = 0.2, bounds = c(0, Inf), id = "x")
  i <- uq_expanded(x)
  expect_lt(i@lower, 0)
  expect_match(i@basis, "beyond the physical bounds")
})

test_that("intervals validate their type, order and level", {
  expect_error(uq_interval(1, 2, type = "bogus"))
  expect_error(uq_interval(3, 2, type = "quantile"))
  expect_error(uq_interval(1, 2, type = "quantile", level = 1.5))
  for (t in c("confidence", "prediction", "credible", "tolerance", "scenario_range", "physical_bounds")) {
    expect_equal(uq_interval(1, 2, type = t)@type, t)
  }
})

test_that("relative uncertainty is undefined near zero", {
  s <- uq_summary(uq_quantity(c(0, 5), u = c(0.1, 0.5), id = "x"))
  expect_true(is.na(s$relative[1]))
  expect_match(s$note[1], "undefined near zero")
  expect_equal(s$relative[2], 0.1)
})

test_that("components report exact source shares", {
  h <- uq_shared_source(uq_quantity(c(1, 2), u = 0.01, id = "h"), "zero", 0.02)
  cmp <- uq_components(h)
  expect_equal(sum(cmp$share), 1)
  expect_equal(cmp$variance[cmp$source == "zero"], 0.02^2)
  expect_equal(cmp$variance[cmp$source == "h (element-level)"], 0.01^2)
  tb <- uq_components(uq_budget(uq_component("a", standard_uncertainty = 1)))
  expect_equal(tb$component_id, "a")
})

test_that("validation flags problems without repairing them", {
  v <- uq_validate(uq_quantity(c(1, 2), u = 0.1, id = "x"))
  expect_true(attr(v, "valid"))
  bad <- uq_quantity(c(-1, 2), u = 0.1, bounds = c(0, Inf), id = "b")
  vb <- uq_validate(bad)
  expect_false(attr(vb, "valid"))
  expect_false(vb$passed[vb$check == "estimates within physical bounds"])
})

test_that("provenance is deterministic and names every source", {
  h <- uq_shared_source(uq_quantity(c(1, 2), u = 0.1, id = "h"), "zero", 0.2)
  p <- uq_provenance(h)
  expect_equal(sort(p$sources$source), sort(c("zero", "h")))
  expect_identical(uq_provenance(h), uq_provenance(h))
  r <- uq_monte_carlo(h, function(h) sum(h), n = 100, seed = 1)
  pr <- uq_provenance(r)
  expect_equal(pr$rng$seed, 1)
  expect_equal(pr$inputs, "h")
  expect_equal(pr$n_valid, 100)
})

test_that("the persistence tables round-trip a quantity exactly", {
  h <- uq_stage(c(1.2, 1.5, 2.1), uq_instrument_profile("p", "1", "t", components = list(
    uq_component("a", standard_uncertainty = 0.002),
    uq_component("d", standard_uncertainty = 0.005, dependence_group = "zero"))),
    id = "stage", units = "m", index = c(10, 20, 30))
  tb <- uq_to_tables(h)
  expect_named(tb, c("observations", "sources", "loadings", "independent", "limitations", "marginal", "meta"))
  expect_equal(nrow(tb$sources), 2)                         # shared definitions stored once
  back <- uq_from_tables(tb)
  expect_equal(back@estimate, h@estimate)
  expect_equal(unname(uq_covariance(back)), unname(uq_covariance(h)))
  expect_equal(back@index, h@index)
  expect_equal(back@units, "m")
  # an observation table carries no uncertainty definitions
  expect_false(any(c("source", "value") %in% names(tb$observations)))
})

test_that("printing does not error", {
  expect_output(print(uq_quantity(1, u = 0.1, id = "x")), "uq_quantity")
  expect_output(print(uq_expanded(uq_quantity(1, u = 0.1, id = "x"))), "uq_interval")
  r <- uq_monte_carlo(uq_quantity(1, u = 0.1, id = "x"), identity, n = 50, seed = 1)
  expect_output(print(r), "uq_result")
  expect_output(print(uq_log_residual_statistics(c(1, 2, 3.1), c(1, 2.2, 3))), "uq_log_residuals")
})

shown <- function(x) utils::capture.output(print(x))

test_that("a component prints its uncertainty with its units", {
  out <- shown(uq_component("datum", standard_uncertainty = 0.003, units = "m",
                            dependence_group = "zero"))
  expect_equal(out[1:2], c("<uq_component> datum", "  standard uncertainty: 0.003 m"))
  expect_true("  dependence group: zero" %in% out)
  expect_match(shown(uq_component("x", scaling = "relative", standard_uncertainty = 0.02))[2],
               "2% of the estimate", fixed = TRUE)
})

test_that("a component not yet assessed says so, and is not shown as zero", {
  out <- shown(uq_component("weed"))
  expect_equal(out[2], "  standard uncertainty: not assessed")
  expect_equal(out[length(out)], "  evidence: required")
})

test_that("a budget lists its components", {
  b <- uq_budget(uq_component("accuracy", standard_uncertainty = 0.002),
                 uq_component("datum", dependence_group = "zero"), id = "stage")
  out <- shown(b)
  expect_equal(out[1], "<uq_budget> stage  2 components")
  expect_match(out[3], "accuracy +0.002 +independent")
  expect_match(out[4], "datum +not assessed +zero")
  expect_equal(shown(uq_budget(id = "none")), "<uq_budget> none  0 components")
})

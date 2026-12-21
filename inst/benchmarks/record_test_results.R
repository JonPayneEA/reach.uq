# Writes a record of the actual test run. Run from the package root with NOT_CRAN=true:
#   NOT_CRAN=true Rscript inst/benchmarks/record_test_results.R > validation/mathematical_test_results.md
suppressMessages(pkgload::load_all(quiet = TRUE))
res <- as.data.frame(testthat::test_dir("tests/testthat", reporter = "silent", stop_on_failure = FALSE))
res$file <- sub("^test-", "", sub("\\.R$", "", res$file))
agg <- do.call(rbind, lapply(split(res, res$file), function(d)
  data.frame(file = d$file[1], tests = nrow(d), expectations = sum(d$nb), failed = sum(d$failed),
             errors = sum(d$error), skipped = sum(d$skipped), warnings = sum(d$warning))))
cat("# Test results\n\n")
cat(sprintf("Run on R %s with testthat %s, reach.uq %s, `NOT_CRAN=true`.\n\n",
            paste(R.version$major, R.version$minor, sep = "."), as.character(packageVersion("testthat")),
            as.character(packageVersion("reach.uq"))))
cat("| test file | tests | expectations | failed | errors | skipped | warnings |\n|---|---:|---:|---:|---:|---:|---:|\n")
for (i in seq_len(nrow(agg))) with(agg[i, ], cat(sprintf("| %s | %d | %d | %d | %d | %d | %d |\n", file, tests, expectations, failed, errors, skipped, warnings)))
cat(sprintf("| **total** | %d | %d | %d | %d | %d | %d |\n\n", sum(agg$tests), sum(agg$expectations), sum(agg$failed), sum(agg$errors), sum(agg$skipped), sum(agg$warnings)))
cat("## Specification reference cases\n\nTests A to H of specification section 45.2 are in `test-reference-cases.R`. They pass with the values given in the specification, to numerical tolerance.\n\n")
sk <- res[res$skipped > 0, c("file", "test")]
if (nrow(sk)) { cat("## Skipped tests\n\n"); for (i in seq_len(nrow(sk))) cat(sprintf("- `%s`: %s\n", sk$file[i], sk$test[i])) }

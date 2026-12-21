# Implementation decisions

Each entry gives the decision, the reason and the consequence. Entries marked **Open** need the owner.

| ID | Decision | Reason | Consequence |
|---|---|---|---|
| D-01 | Represent uncertainty as loadings on named independent sources plus an optional independent part. | Keeps dependence through arithmetic and propagation. Memory scales with n times the number of shared sources. | Covariance is never dense. Ten years at 15 minutes integrates in 2.1 s. A dense equivalent would need about 984 GB. |
| D-02 | Package depends only on S7, cli, stats and utils. | No cycles. Domain packages inject closures. | No direct call into reach.rate or reach.hydro. |
| D-03 | Specification functions and classes not implemented: `uq_realisations`, `uq_series`, `uq_field`, `uq_dependence`, `uq_distribution`, `uq_stage_budget`, `uq_stage_instrument`, `uq_stage_datum`, `uq_rainfall_budget`, `uq_rainfall_resolution`, `uq_rating_residuals`. | Each role is covered by an implemented function (`uq_stage`, `uq_rainfall`, `uq_log_residual_statistics`, `uq_sample`). A separate class for each would add surface with no test requirement. | Revisit if a consumer needs the specified name. |
| D-04 | `uq_propagate` first-order returns a `uq_quantity`. `uq_monte_carlo` returns a `uq_result`. | A linearised result stays composable. A simulation summary is not a Gaussian. | The two cannot be mixed without an explicit step. |
| D-05 | The caller must state `u`, the Type B distribution, the bootstrap type and the interval kind. | Silent defaults hide scientific choices. | Calls are longer. Errors are classed `uq_error_input`. |
| D-06 | A missing estimate gives a missing variance. | Reading `NA` as zero understates uncertainty. | Summaries return `NA` for such elements. |
| D-07 | Monte Carlo uses per-source seeded streams and a Gaussian copula. | Reproducible, independent of the order of sources, and consistent between subset and full draws. | The copula fixes ranks, not Pearson correlation of the transformed variables. See scientific limitations. |
| D-08 | `uq_correlated` uses dense eigendecomposition capped at `max_n = 5000`. | Exact marginal variances through a diagonal remainder. | Larger fields need a different method. Not implemented. |
| D-09 | A source id ending in `::<digits>` is reserved. | Element-level expansion uses that form. | Ids that match are refused. |
| D-10 | reach.uq does not import reach.utils. | `R CMD check` reported it unused. reach.utils assertions raise unclassed errors, while reach.uq tests classed conditions. | Gap G-04. Reconsider if logging or datetime helpers are needed. |
| D-11 | No native code. | Benchmarks do not justify it. | Revisit if a profile shows a hot loop. |
| D-12 | No GitHub Actions workflow added. | A workflow cannot be tested from this session. reach.rate's `R-CMD-check` workflow is the model to copy. | Gap G-16. **Open.** |
| D-13 | UKCEH methods were not implemented. | Source and licence absent. | See `ukceh_method_inventory.md`. |
| D-14 | Parametric bootstrap, Morris and Sobol sensitivity, radar rainfall and PE uncertainty are not implemented. | Specification section 29 forbids reimplementing what reach.hydro already has. The others lack supplied equations. | Listed in `scientific_limitations.md`. |
| D-15 | Event peak-timing uncertainty is not packaged. | It is non-linear. Use `uq_monte_carlo` with a user function. | Documented in the integration vignette. |
| D-16 | Two series must not share an `id`. Element-level noise is tied to position under an id. | Found during testing: same `id` gave identical noise. | `share_id` in `uq_from_budget` and `gauge_id` in `uq_stage` make sharing explicit. |
| D-17 | `NAMESPACE` and `man/` are generated. `R/00_package.R` sorts first so that `.s7_print` exists at load. | S7 external generic must precede methods. | Do not rename that file. |
| D-18 | Spelling is UK English. Strings carry no em dashes. | Project style. | Checked by grep. |
| D-19 | Covariance checks and factorisation work on the matrix scaled to a unit diagonal. | An absolute tolerance dropped real variance: a covariance with u near 1e-5 became zero. | Results do not depend on units. |
| D-20 | An element-level variable is stored once. Elements of a joint vector carry their offset. | `x - x[i]` and `uq_combine()` treated one variable as two. | Element identity holds through subtraction, combination, sampling and tables. |
| D-21 | Two source names that hash to one random stream are an error. | A collision silently correlates independent sources in Monte Carlo. | Rare refusals (`uq_error_stream`), resolved by another seed. Draws for a given seed differ from versions before December 2026. |
| D-22 | `uq_rainfall()` with nothing assessed is refused. | It reported u = 0, which reads as exact. | Callers state `0` for an exact record. |

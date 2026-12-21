# Integration gap register

Each gap states what is missing, what it blocks, and who decides. Status is current at 21 December 2026.

| ID | Gap | Blocks | Owner | Status |
|---|---|---|---|---|
| G-01 | Ecosystem classes are named `Flode*`. The specification names `uq_*`. reach.uq exports `uq_*()` constructors and keeps the generators internal. | Consistency only. | Jon Payne | Closed. Decision (Jon Payne): keep `uq_*`. No `Flode*` rename or aliases. |
| G-02 | No UKCEH WP3 source file is on the machine. Only a secondary mapping note in reach.hydro. | Phase 2 UKCEH methods, all 12 verification items, UKCEH comparison tests. | Jon Payne | **Blocked.** Needs the files. |
| G-03 | No licence or permission statement for UKCEH code or data. | Any reuse of UKCEH code, even by translation. | Jon Payne, UKCEH | **Blocked.** Independent implementation from published equations is what reach.uq does now. |
| G-04 | reach.uq does not use reach.utils. Its assertions raise unclassed errors, its logging is unused, its datetime helpers are not needed. | Ecosystem consistency of messages. | Jon Payne | Open. Reconsider when reach.uq needs logging for long runs. |
| G-05 | reach.rate exposes no function that returns rating parameter covariance as a matrix. `FlodeRating` not read in full. | A `rating_predict_uq()` adapter in reach.rate. | reach.rate | Open. Investigate before writing the reach.rate integration specification. |
| G-06 | reach.rate's `rating_uncertainty()` returns bands, not coherent draws. reach.uq needs draws, or parameter covariance, to keep shared sources across events. | Event-coherent rating uncertainty. | reach.rate | Open. Needs a draws accessor, or an `FlodeUncertainty` export of the draw matrix. |
| G-07 | reach.io stores ratings in `FlodeRatingCurve`, duplicating reach.rate's rating classes. | Which rating object an adapter should accept. | reach.io, reach.rate | Pre-existing. Not reach.uq's to resolve. |
| G-08 | The three provenance schemes (reach.io register, reach.rate `FlodeEvidence`, reach.hydro `feh_provenance`) share no schema. | A common provenance record. | reach.utils | Open. reach.uq records provenance as a plain list and offers `uq_to_tables()`. |
| G-09 | flode is absent. Package loading, re-export and version reporting are unknown. | flode integration (specification section 41). | flode | **Blocked.** Nothing was written. |
| G-10 | reach.meteo, reach.basin, reach.network, reach.postproc, reach.ensemble, reach.validate, reach.viz are absent. | Phase 7. | Each package | **Blocked.** |
| G-11 | The reach.hydro mapping note lists `reach.hydro.feh`. The specification says it does not exist. | A wrong dependency in documentation. | reach.hydro | Open. Correct the note. |
| G-12 | reach.hydro has no eighth module. `RTMDG_Fitting.md` proposes one. | Operational Delivery reporting. | reach.hydro | Open. Not assumed. |
| G-13 | `reach.rate` has no `rating_predict_uq()`. The specification's workflow uses that name. | The workflow example. | reach.rate | Open. The name is proposed. See `integration/reach_rate_integration.md`. |
| G-14 | No ISO 748, 4373 or 1438 text is available to check the standards claims. Titles and editions are unverified. | Any claim of compliance. | Jon Payne | Open. reach.uq claims no compliance. |
| G-15 | R CMD check could not be run on Windows. reach.io documents Windows-specific file-handling rules. | Windows support claim. | CI | Open. reach.uq does no file I/O beyond reading a YAML profile. |
| G-16 | reach.uq has no GitHub Actions workflow. | Automated checks. | reach.uq | Open. See `documentation/implementation_decisions.md` D-12. |

# Existing API inventory

Counts come from `grep -c "^export("` on each NAMESPACE file on 21 December 2026. Lists are the exports relevant to uncertainty, taken verbatim from the NAMESPACE files. Internal functions were not enumerated.

| Package | Version | `export()` | S3 methods | R files | Test files | Vignettes |
|---|---|---:|---:|---:|---:|---:|
| reach.utils | 0.1.0 | 57 | 0 | 11 | 10 | 1 |
| reach.io | 0.1.3.9000 | 69 | 0 | 25 | 20 | 6 |
| reach.rate | 0.2.0 | 89 | 3 | 46 | 49 | 17 |
| reach.hydro | 0.77.0 | 348 | 103 | 165 | 113 | 46 |
| reach.uq (this work) | 0.0.0.9000 | 51 | 2 | 21 | 10 | 3 |

## reach.utils

Datetime: `as_utc`, `parse_datetime`, `snap_to_datetime`, `floor_to`, `seq_datetime`, `water_year`, `water_year_bounds`, `water_year_seq`, `split_water_years`, `complete_water_years`, `label_season`, `format_duration`.
Assertions: `assert_numeric`, `assert_scalar`, `assert_length`, `assert_same_length`, `assert_choice`, `assert_posixct`.
Config: `load_config`, `validate_config`, `merge_configs`, `get_config_val`, `config_from_env`, `expand_config_paths`.
Logging: `log_info`, `log_warn`, `log_error`, `log_debug`, `log_section`, `log_timed`, `log_progress`, `log_to_file`.
QC: `qc_series`, `check_bounds`, `check_flatline`, `check_monotonic`, `check_na_runs`, `check_rate_of_change`, `check_duplicates`, `detect_gaps`.
Scaffolding: `create_project`, `create_script`, `create_function`, `create_report`, `run_pipeline`, `register_activity`.

## reach.io

Classes: `FlodeRainfall_15min`, `FlodeRainfall_Daily`, `FlodeFlow_15min`, `FlodeFlow_Daily`, `FlodeLevel_15min`, `FlodeLevel_Daily`, `FlodePotEvap_*`, `FlodeRatingCurve`, `FlodeRatingSet`.
Rating store: `apply_rating`, `apply_inverse_rating`, `save_rating`, `load_rating`, `list_ratings`, `check_limb_continuity`, `fix_limb_continuity`.
Provenance: `write_provenance_record`, `make_dataset_id`. Register path: `<root>/register/hydrometric_data_register.csv`.
Peak flows: `download_nrfa_peak_flows`.
Quality flags (Silver, moving to reach.validate): 1 Good, 2 Estimated, 3 Suspect, 4 Rejected.

## reach.rate

Classes: `FlodeRating`, `FlodeSegmentedRating`, `FlodeRatingTable`, `FlodeRatingBase`, `FlodeEvidence`, `FlodeAssessment`, `FlodeUncertainty`, `FlodeSensitivity`.
Fitting: `fit_rating`, `rate_optimise`, `rate_optimise_constrained`, `rate_optimise_segmented`, `rate_from_cross_section`, `extend_rating_low`, `graft_rating`.
Application: `apply_rating`, `apply_rating_inverse`, `apply_rating_versioned`, `apply_rating_interval`, `rate_level`.
Uncertainty: `rating_uncertainty`, `uncertainty_bands`, `rating_bootstrap`, `bootstrap_to_table`, `rating_sensitivity`, `sensitivity_results`, `sensitivity_summary`, `plot_rating_interval`.
Support and extrapolation: `rating_support`, `flag_extrapolated_limbs`, `rating_diagnostics`, `flag_influential_gaugings`.
Structures with GUM-style uncertainty: `weir_discharge_rectangular`, `weir_discharge_vnotch`, `weir_discharge_cipoletti`, `flume_discharge_parshall`.
Provenance: `rating_provenance`, `rating_history`, `rating_lifecycle`, `as_flode_evidence`, `evidence_source_types`.

## reach.hydro (uncertainty and hydrometry subset of 348)

Uncertainty: `input_uncertainty`, `calibrate_bayes`, `posterior_band`, `pdm_sensitivity`.
Hydrometry: `water_balance`, `balance_diagnosis`, `gauge_response`.
Events: `find_events`, `rainfall_events`, `screen_events`, `event_scores`, `run_events`, `events_report`, `score_responses`, `split_responses`.
Skill: `gof_metrics`, `brier_score`, `crps_ensemble`, `ensemble_scores`.
FEH: `qmed_cds`, `qmed_gauged`, `qmed_donor_transfer`, `qmed_donor_adjust`, `qmed_urban`, `pooling_group`, `pooling_discordancy`, `pooled_growth_curve`, `growth_factor`, `feh_pooled`, `annual_maxima`, `as_amax`, `PoolingGroup`, `PooledGrowthCurve`.
Prior helpers: `prior_uniform`, `prior_normal`, `prior_lognormal`.

## Names reach.uq must not collide with

reach.uq exports only `uq_*` names. None of the 495 names above begins `uq_`. No collision.

## Specification names that do not match what exists

The specification's example `rating_predict_uq()` does not exist in reach.rate. The nearest existing functions are `rating_uncertainty()` and `apply_rating_interval()`. The specification's `reach.hydro.feh` does not exist. No specification example was treated as an existing API.

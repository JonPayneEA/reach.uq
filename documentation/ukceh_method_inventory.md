# UKCEH method inventory

**Status: every entry is blocked. No UKCEH source file was supplied.**

The only information on the machine is a secondary note, `reach.hydro/inst/notes/reach_hydro_UKCEH_uncertainty_mapping.md` (566 lines). It lists script names and describes them as scientific reference material requiring verification. It gives no equations and no licence terms. The method column below states what the note says each script is for. It does not state what the script does.

| Script (per mapping note) | Described purpose | Evidence available | reach.uq status |
|---|---|---|---|
| `combined_uncertainty_functions.R` | Combining uncertainty components | Name only | Blocked. The generic combination in `uq_budget` and `uq_propagate` is independent work from GUM-style equations and is not a port. |
| `FEH_POOLING_2025.R` | FEH pooling | Name only | Blocked. reach.hydro owns FEH. |
| `Uncertainty_In_Pooling_Group.R` | Uncertainty in pooling groups | Name only | Blocked. |
| `getting_ratings_and_gaugings.R` | Data retrieval | Name only | Blocked. reach.io and reach.rate own data and ratings. |
| `Rating_curve_FSE_general.R` | Fractional standard error of a rating | Name only | Blocked. `uq_fse` implements the supplied equation. Whether UKCEH defines it identically is unknown. |
| `Stage_slider_general.R` | Stage uncertainty | Name only | Blocked. `uq_stage` is independent. |
| `metric_calculation.R` | Metrics | Name only | Blocked. |
| `Traffic_Lights.R` | Classification of uncertainty | Name only | Blocked. |
| `Rain_uncert_calculator` (server.R, ui.R) | Rainfall uncertainty | Name only | Blocked. `uq_rainfall` is independent. |
| `ISO_sources.csv` | Source table | Name only | Blocked. Content unknown. |
| `NRFA_uncertainty_tab_outline3.csv` | NRFA uncertainty table | Name only | Blocked. Content unknown. |

## What reach.uq does implement from the supplied equations

The log-residual statistics (section 9 of the mathematical specification) follow the supplied specification text. They are tested against hand-calculated cases. They are not tested against UKCEH output, so the claim "matches UKCEH" is not made.

## What unblocks this

1. The script files, in a location this session can read.
2. A statement on licence and permission for reuse, or confirmation that independent implementation from published equations is the intended route (gap G-03).
3. Reference outputs from the UKCEH tools for fixed inputs, so that comparison tests can be written.

## Twelve reported defects

The specification lists twelve defects in the UKCEH code. None is reproduced, because the code is absent. Each remains an open verification item in `ukceh_verification_report.md`.

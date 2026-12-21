# reach.hydro integration

**Status: specification only. Nothing in reach.hydro was changed.**

reach.hydro has 348 exports and its own uncertainty tools: `input_uncertainty`, `calibrate_bayes`, `posterior_band`, `pdm_sensitivity`. reach.uq does not replace them (see `documentation/uncertainty_capability_inventory.md`).

Candidates:

- `rain_rating.R` already receives reach.rate functions through an injected list. A matching injection for reach.uq would let rainfall and rating error share sources across events.
- `water_balance` could return an uncertainty through `uq_water_balance`.
- FEH functions would call `uq_bootstrap` for resampling, if the owner wants it.

The mapping note in reach.hydro names a package `reach.hydro.feh` that does not exist. Correct it (G-11). The eighth module is proposed only (G-12).

Neither candidate was prototyped.

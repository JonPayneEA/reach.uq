# reach.io integration

**Status: specification only. Nothing in reach.io was changed.**

reach.io is input and output only. It should not import reach.uq. Candidates:

- Map `uq_provenance` to the register written by `write_provenance_record()` (G-08). The register is a CSV at `<root>/register/hydrometric_data_register.csv`. Changing its columns affects every written file.
- Store `uq_to_tables()` output as Parquet through the existing Bronze writer. This needs a new data type in `DATA_TYPE_CODES` and `setup_hydro_store()`.

reach.io documents Windows file-handling rules. reach.uq does no file writes, so it cannot test them (G-15).

Neither candidate was prototyped.

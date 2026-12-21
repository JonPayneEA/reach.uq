# Dependency graph

Taken from the `Imports`, `Depends`, `Suggests` and `Remotes` fields of the DESCRIPTION files on 21 December 2026. Not taken from the specification's intended diagram.

## Actual

```mermaid
graph LR
  utils[reach.utils]
  io[reach.io]
  rate[reach.rate]
  hydro[reach.hydro]
  postproc[reach.postproc, absent]
  uq[reach.uq]
  io -->|Imports| utils
  hydro -.->|Suggests| io
  hydro -.->|Suggests| postproc
  rate -.->|none| utils
  uq -.->|none| utils
```

| Package | Imports (reach.* only) | Suggests (reach.* only) | Other notable imports |
|---|---|---|---|
| reach.utils | none | none | lubridate, yaml, jsonlite, cli |
| reach.io | reach.utils | none | S7, data.table, arrow, httr, future |
| reach.rate | none | none | S7, data.table, ggplot2, minpack.lm, logger |
| reach.hydro | none | reach.postproc (>= 0.13.0), reach.io | S7, checkmate, collapse, data.table, cpp11 |
| reach.uq | none | none | S7, cli |

reach.rate dropped reach.io from `Suggests` so that CI could resolve dependencies (git history: "Drop reach.io from Suggests so CI can resolve dependencies"). Cross-package tests in reach.uq must therefore be skipped when a sibling is not installable.

## Intended (specification section 5)

reach.utils, then reach.uq, then the domain and application packages. This is a direction of scientific reuse and not a literal graph. The literal graph has no edge into reach.uq from any existing package.

## Constraints on reach.uq

- reach.uq imports no `reach.*` package.
- A domain package may list reach.uq in `Suggests` and call it behind a `requireNamespace()` check, as reach.hydro already does for reach.io.
- A domain package that wants a hard dependency on reach.uq adds an edge `domain -> uq`. Because reach.uq imports nothing from the ecosystem, no cycle can form.

## Not established

Dependencies of reach.meteo, reach.basin, reach.network, reach.postproc, reach.ensemble, reach.validate, reach.viz and flode. None is present.

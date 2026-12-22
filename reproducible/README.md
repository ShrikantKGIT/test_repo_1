# HazardGraph reproducible pipeline

Parameter-driven R `targets` rebuild of the HazardGraph research codebase (`revak18/Hurricane_Risk_Assessment`, baseline commit `83ebfd9`): a retrospective, uncertainty-aware environmental risk assessment framework, not a validated operational prediction system. The primary analysis is the outcome-independent cohort of 32 Texas storms (profile `tx_independent_2004_2024`); Louisiana (41 storms) and North Carolina (65 storms) run with every parameter frozen from Texas (geographic transferability); the original 12 storms run from the research inputs as a regression set only.

**Status: Phase 6 complete.** 18 modules in `R/`, the pipeline `_targets.R`, the runner `run.R`, the integrated tests `tests/test_pipeline.R` and the Colab notebook `HazardGraph_run.ipynb`. Results, tests and limitations: `PHASE6_REPORT.md`.

## Two modes

| Mode | For | What it does |
| --- | --- | --- |
| Full (`hg_run(profile)`) | Experts verifying the framework | Rebuilds a profile end to end from frozen, checksummed inputs and writes a versioned history release (private) |
| Delta (`hg_run(profile, mode = "delta", release = , storms = , options = )`) | Operations and planning teams | Loads a history release and recomputes only new or revised storms and storms whose historical evidence changes; results equal a full rebuild |

A new NRC, FRS or Census snapshot is a new release built in full mode.

## Reproducing the research

Requirements: a Google account with read access to the private HazardGraph Drive project (frozen provider snapshots, the research R runtime archive and the regression references) and a Google Colab session with the R kernel. Nothing else is installed by hand.

1. Open `HazardGraph_run.ipynb` in Colab (File > Open notebook > GitHub, `ShrikantKGIT/test_repo_1`, path `reproducible/HazardGraph_run.ipynb`). Set Runtime > Change runtime type > R.
2. In the settings cell keep `repo_commit` as pinned and set `profile` (`tx_independent_2004_2024`, `la_independent_2004_2024` or `nc_independent_2004_2024`). One copy per state; copies can run in parallel. Keep `logic_tests = TRUE` in one copy only.
3. Run all cells and sign in to Drive once. The notebook:
   - restores the research runtime (`Colab_R_libraries/colab_r_libraries.zip`, built by `AMADEUS_INSTALLER_for_R_runtime.ipynb`; R 4.6.2, AMADEUS commit `308b153`) and installs the packages the archive lacks from the dated CRAN snapshot `packagemanager.posit.co/cran/__linux__/noble/2026-12-19`, plus `stormwindmodel` 0.1.5.9 and `weathermetrics` 1.2.2 from pinned Git commits,
   - fetches every input from its frozen Drive copy (`manifests/frozen_inputs.csv`) and checks its md5 or sha256, and the seven pinned PROJ grids (`manifests/proj_grids.csv`); the PROJ grid service stays off,
   - runs full mode in stages (inputs, environment, history, certification, regression for Texas, reporting); the store is saved to `HazardGraph_rebuild_runs/pipeline_store/` every 20 minutes and after each stage,
   - runs delta mode from the new release, runs `hg_test_pipeline()` and publishes aggregate reports to `HazardGraph_rebuild_runs/<run id>/`.
4. If the session stops, run all cells again: finished targets are restored and skipped.
5. After all three states have published, set `assemble = TRUE` in the last cell (`hg_assemble`) to rebuild the cross-state tables.

## Pipeline

Full mode: 58 targets for Texas (7 with dynamic branching) and 50 for Louisiana and North Carolina (5 dynamic); delta mode: 44-45 targets (3 dynamic). Data flow: provider files (file targets) -> storms and cohort -> FRS and TRI inventories -> storm environments -> NRC incidents, registry links and storm attribution -> historical evidence -> scores -> certification, exact turnover, Monte Carlo, validation and sensitivity -> history release and delta check -> reporting. `PIPELINE.md` holds the dependency graph. Module `08_proximity` serves the North Carolina prototype profile and is exercised by its test logic only.

## Results in this repository

`tables/phase6/<cohort>/` (cohort32 = Texas, la_cohort, nc_cohort: cohort and data sources, methodology, certification, turnover, solver verification, sensitivity, nominal attainability, limitations, delta check, headline findings, claims-to-evidence register; Texas adds quarantined outcome evidence and the 12-storm regression), `tables/phase6/cross_state/` (headlines, cohorts and tests by state), `figures/phase6/<cohort>/`, `manifests/phase6_runs/<cohort>/` (run manifest, target metadata, dependency graph, tests, package versions, PROJ grid and input checks) and `renv.lock`. Facility- and incident-level data stay in the private run folders.

## Scientific scope

Certified rank bounds, guaranteed top-k membership and exact turnover are mathematical statements conditional on the scoring model, the profile parameters and the admissible candidate assignments (B8 = 0.92 links, provisional). They are not evidence of environmental risk, hurricane causation, predictive accuracy or ranking superiority. Louisiana and North Carolina show transferability with frozen parameters, not predictive validation. TCEQ outcome evidence is quarantined; missing-incident budgets are provisional (SB44); exact turnover is missing for 11 Louisiana storms above the state-pair limit (SB46). Every unresolved blocker is listed in `manifests/scientific_blocker_status.csv`.

## Repository contents

| Path | Contents |
| --- | --- |
| `R/` | Modules 01_setup to 18_reporting |
| `_targets.R`, `run.R`, `tests/test_pipeline.R` | Pipeline, runner and integrated tests |
| `HazardGraph_run.ipynb` | Colab notebook: one state per session (full run, delta run, tests, publication) and cross-state assembly |
| `PIPELINE.md` | Dependency graph and targets |
| `renv.lock` | Package versions of the verified runtime |
| `tables/phase6/`, `figures/phase6/` | Phase 6 results for Texas, Louisiana and North Carolina and the cross-state tables (aggregates only) |
| `manifests/phase6_runs/` | Run manifests, target metadata, dependency graphs, test results, package versions and input checks of the three runs |
| `manifests/phase6_verification.csv` | Phase 6 checks |
| `manifests/frozen_inputs.csv` | Frozen copies of the provider inputs with checksums (private Drive) |
| `manifests/data_rights.csv` | Redistribution terms of each dataset |
| `tests/logic/` | testthat logic for modules 01-18; `fixtures*.csv` list the private inputs a run downloads |
| `PHASE6_REPORT.md` | Final assembly, end-to-end run, tests, regression status and limitations |
| `BUILD_SPEC.md` | Requirements, module contracts, authoritative methodology, reproducibility gaps, phase plan |
| `PHASE3A_REPORT.md` | Phase 3A findings, blockers and Phase 4 readiness |
| `config/study.yml` | Universal assumptions and profiles: `nc_ian_2022`, `tx_harvey_2017`, `tx_12_storms`, `nrc_national_2004_2025`, `tx_independent_2004_2024`, `la_independent_2004_2024`, `nc_independent_2004_2024` (both extend the Texas profile) |
| `config/sources.csv` | External data sources with provenance status |
| `config/schemas.yml` | Table contracts and primary keys |
| `manifests/coverage.csv` | Original capabilities mapped to destination modules |
| `manifests/regression_references.csv` | Frozen research outputs with checksums |
| `manifests/source_inventory.csv` | Original scripts and notebooks with checksums |
| `manifests/drive_inventory.csv` | Drive project file metadata (no contents) |
| `manifests/dependencies.csv` | Runtime and package requirements |
| `manifests/evidence_register.csv` | Items that need human verification, with acceptance criteria |
| `manifests/source_snapshots.csv` | Registered source snapshots with checksums and verification status |
| `manifests/phase2_verification.csv` | Phase 2 tests and results |
| `manifests/phase3_verification.csv` | Phase 3 tests, inputs, expected and observed values, outcomes and verification category |
| `manifests/phase3a_verification.csv` | Phase 3A checks with method, expected and observed values and outcome |
| `manifests/phase4_verification.csv` | Phase 4 checks for historical evidence and scoring |
| `tables/phase4/` | Phase 4 paper tables: cohort storms, comparator overlap, weighting sensitivity, original-versus-corrected comparison and audits (aggregates only) |
| `PHASE4_REPORT.md` | Phase 4 results, regression differences and remaining blockers |
| `manifests/phase5_verification.csv` | Phase 5 checks for certification, turnover, validation, solver verification and sensitivity |
| `tables/phase5/` | Phase 5 paper tables for the 12-storm regression cohort and the 32-storm cohort: certification, rank intervals, turnover against Monte Carlo, sensitivity, policies, solver checks, leakage and quarantined recall (aggregates only) |
| `PHASE5_REPORT.md` | Phase 5 results, supplement (nominal attainability, rank discrepancy audit, rebuilt research analyses), regression differences and remaining blockers |
| `tables/phase5/headline_findings.csv` | Every Phase 5 headline with numerator, denominator, unit and aggregation |
| `manifests/scientific_blocker_status.csv` | Every scientific blocker as PASS, FAIL, QUARANTINED, PROVISIONAL, PENDING or BLOCKED, with evidence |
| `manifests/supportable_claims.csv` | Scientific claims as supportable, not supportable or pending on verified evidence, with the records behind each |
| `manifests/human_verification_summary.csv` | Decisions that need independent human verification, by task, priority and reason (case-level list kept private, EV28) |
| `manifests/validation_feasibility.csv` | External validation outcome counts and interval bounds after excluding unresolved NRC overlaps |
| `manifests/proj_grids.csv` | Pinned PROJ transformation grids with source, sha256 and private copy |
| `manifests/snapshot_reconciliation.csv` | Authoritative snapshot checksums against the package records |
| `manifests/snapshot_members.csv` | Package members with provider URL, access time and sha256 |
| `manifests/source_lineage.csv` | Research copies classified as exact reproductions or replacements |
| `manifests/bibliography.csv`, `.bib` | Provider and method references |
| `config/sticknet_harvey.csv` | Provisional Harvey StickNet peak winds (notebook and published-summary record sets) |

Data stays in the private Drive project. This public repository holds code, configuration, metadata and aggregate results only.

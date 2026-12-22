# HazardGraph reproducible pipeline

Parameter-driven R `targets` rebuild of the HazardGraph research codebase (`revak18/Hurricane_Risk_Assessment`, baseline commit `83ebfd9`). The primary analysis is the corrected outcome-independent cohort of 32 Texas storms (profile `tx_independent_2004_2024`); the original 12 storms run from the research inputs as a regression set only.

**Status: Phase 6 (final assembly).** 18 modules in `R/`, the pipeline `_targets.R`, the runner `run.R`, the integrated tests `tests/test_pipeline.R` and the Colab notebook `HazardGraph_run.ipynb`. Results and limitations: `PHASE6_REPORT.md`, `PHASE5_REPORT.md`, `reports/limitations.md`.

## Reproducing the research

Requirements: a Google account with read access to the private HazardGraph Drive project (frozen provider snapshots, the research R runtime archive and the regression references) and a Google Colab session with the R kernel. Nothing else is installed by hand.

1. Open `HazardGraph_run.ipynb` in Colab (File > Open notebook > GitHub, `ShrikantKGIT/test_repo_1`, path `reproducible/HazardGraph_run.ipynb`), or the copy in `HazardGraph_rebuild_runs`. Set Runtime > Change runtime type > R.
2. In the settings cell keep `repo_commit` as pinned (the code commit the results were produced with) and `profile = "tx_independent_2004_2024"`.
3. Run all cells. Sign in to Drive once when asked and tick the Drive access box. The notebook:
   - restores the research runtime (`Colab_R_libraries/colab_r_libraries.zip`, built by `AMADEUS_INSTALLER_for_R_runtime.ipynb`; R 4.6.2, AMADEUS commit `308b153`),
   - clones the repository at the pinned commit and installs the packages the archive lacks from the dated CRAN snapshot `packagemanager.posit.co/cran/__linux__/noble/2026-12-19`, plus `stormwindmodel` 0.1.5.9 and `weathermetrics` 1.2.2 from pinned Git commits (`run.R`, `hg_run_packages`),
   - downloads every input listed in `tests/logic/fixtures*.csv` and checks it against its recorded md5 or sha256 (`hg_fetch_fixtures`, `hg_fetch_inputs`), and the seven pinned PROJ grids (`manifests/proj_grids.csv`, `hg_fetch_grids`); the PROJ grid service stays off,
   - runs `hg_run()`: `targets::tar_make()` in six stages (inputs, environment, history, certification, regression, reporting); after each stage the store is saved to `HazardGraph_rebuild_runs/pipeline_store/`,
   - runs `hg_test_pipeline()` and publishes `reports/` to `HazardGraph_rebuild_runs/<run id>/`.
4. If the session stops, run all cells again: the store is restored from Drive and finished targets are skipped. A rerun with unchanged code and inputs builds nothing.

Locally (R 4.6 with the packages in `renv.lock`): set `HG_ROOT` to this folder, place the snapshots and fixtures, then `source("run.R"); hg_run(paths = hg_run_paths("<work dir>"), resume = FALSE)` and `source("tests/test_pipeline.R"); hg_test_pipeline(store = "<work dir>/hg_store")`.

## Pipeline

`_targets.R` declares 56 targets (6 with dynamic branching: storm environments, certification and supplement for each of the 32 cohort storms, the 12 regression storms twice, and one branch per NRC year). Data flow: provider files (file targets) -> storms and cohort -> FRS and TRI inventories -> storm environments -> NRC incidents, registry links and storm attribution -> historical evidence -> scores -> certification, exact turnover, Monte Carlo, validation and sensitivity -> reporting. `PIPELINE.md` holds the dependency graph and the target list. Module `08_proximity` serves the North Carolina prototype profile and is exercised by its test logic only.

## Outputs (`reports/`)

`tables/` (cohort and data sources, methodology, certification, turnover, solver verification, sensitivity, nominal attainability, quarantined outcome evidence, headline findings, claims-to-evidence register, 12-storm regression), `figures/` (certification classes, exact turnover against Monte Carlo, weighting and beta sensitivity), `bibliography.bib` and `bibliography.csv` (data sources, methods, software), `limitations.md`, `qa_report.md`, `run_manifest.json`, `targets_meta.csv`, `pipeline_graph.md`, `renv.lock`, `test_results.csv`, `test_pipeline.csv`, `report_manifest.csv` (sha256 of every report file). Facility- and incident-level data stay in the private run folders.

## Scientific scope

Certified rank bounds, guaranteed top-k membership and exact turnover are mathematical statements conditional on the scoring model, the profile parameters and the admissible candidate assignments (B8 = 0.92 links, provisional). They are not evidence of environmental risk, hurricane causation, predictive accuracy or ranking superiority. TCEQ outcome evidence is quarantined; missing-incident budgets are provisional (SB44). Every unresolved blocker is listed in `manifests/scientific_blocker_status.csv` and `reports/limitations.md`.

## Repository contents

| Path | Contents |
| --- | --- |
| `R/` | Modules 01_setup to 18_reporting |
| `_targets.R`, `run.R`, `tests/test_pipeline.R` | Pipeline, runner and integrated tests |
| `HazardGraph_run.ipynb` | Minimal Colab notebook for a clean end-to-end run |
| `PIPELINE.md` | Dependency graph and targets |
| `renv.lock` | Package versions of the verified runtime |
| `reports/` | Final tables, figures, bibliography, claims register, limitations and QA reports |
| `tests/logic/` | testthat logic for modules 01-18; `fixtures*.csv` list the private inputs a run downloads |
| `PHASE6_REPORT.md` | Final assembly, end-to-end run, tests, regression status and limitations |
| `BUILD_SPEC.md` | Requirements, module contracts, authoritative methodology, reproducibility gaps, phase plan |
| `PHASE3A_REPORT.md` | Phase 3A findings, blockers and Phase 4 readiness |
| `config/study.yml` | Universal assumptions and profiles: `nc_ian_2022`, `tx_harvey_2017`, `tx_12_storms`, `nrc_national_2004_2025`, `tx_independent_2004_2024` |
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

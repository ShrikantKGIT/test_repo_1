# HazardGraph reproducible pipeline

This folder holds the parameter-driven R `targets` rebuild of the HazardGraph research codebase (`revak18/Hurricane_Risk_Assessment`, baseline commit `83ebfd9`).

**Current status: Phase 5.** `R/` holds modules 01-17: Phase 5 added certification, turnover, validation, solver verification and sensitivity (13-17); see `PHASE5_REPORT.md`, `BUILD_SPEC.md` section 17 and `manifests/phase5_verification.csv`. Phase 4 (modules 11 and 12, historical evidence and scoring) is recorded in `PHASE4_REPORT.md` and `BUILD_SPEC.md` section 16; Phase 3A audited the source snapshots, review packages and the outcome-independent Texas cohort (`PHASE3A_REPORT.md`). Module 18 and the orchestration files do not exist yet.

| Path | Contents |
| --- | --- |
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
| `tests/logic/` | Executable testthat logic for modules 01-10, kept as text until the test script is assembled; `fixtures.csv` and `fixtures_phase3a.csv` list the private inputs a Colab run downloads |
| `R/` | Modules 01_setup to 12_scoring |

Runtime target: Google Colab R kernel restored from `Colab_R_libraries/colab_r_libraries.zip` (built by `AMADEUS_INSTALLER_for_R_runtime.ipynb`).

Data stays in the private Drive project. This public repository holds code, configuration and metadata only.

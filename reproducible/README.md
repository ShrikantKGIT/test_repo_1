# HazardGraph reproducible pipeline

This folder holds the parameter-driven R `targets` rebuild of the HazardGraph research codebase (`revak18/Hurricane_Risk_Assessment`, baseline commit `83ebfd9`).

**Current status: Phase 3.** `R/` holds modules 01-10 (setup, utilities, acquisition, facility inventories, incident intake, storms, environment, proximity, exposure and matching). They were tested against known-answer fixtures and frozen references outside the Colab runtime; results and blockers are in `BUILD_SPEC.md` sections 13-14 and `manifests/phase2_verification.csv` and `manifests/phase3_verification.csv`. Modules 11-18 and the orchestration files do not exist yet.

| Path | Contents |
| --- | --- |
| `BUILD_SPEC.md` | Requirements, module contracts, authoritative methodology, reproducibility gaps, phase plan |
| `config/study.yml` | Universal assumptions and profiles: `nc_ian_2022`, `tx_harvey_2017`, `tx_12_storms`, `nrc_national_2004_2025` |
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
| `config/sticknet_harvey.csv` | Provisional Harvey StickNet peak winds (notebook and published-summary record sets) |
| `tests/logic/` | Executable testthat logic for modules 01-10, kept as text until the test script is assembled |
| `R/` | Modules 01_setup to 10_matching |

Runtime target: Google Colab R kernel restored from `Colab_R_libraries/colab_r_libraries.zip` (built by `AMADEUS_INSTALLER_for_R_runtime.ipynb`).

Data stays in the private Drive project. This public repository holds code, configuration and metadata only.

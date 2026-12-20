# HazardGraph reproducible pipeline

This folder holds the parameter-driven R `targets` rebuild of the HazardGraph research codebase (`revak18/Hurricane_Risk_Assessment`, baseline commit `83ebfd9`).

**Current status: Phase 2.** `R/` holds modules 01-05 (setup, utilities, acquisition, facility inventories and incident intake). They were tested against controlled fixtures and frozen references outside the Colab runtime; results and blockers are in `BUILD_SPEC.md` section 13 and `manifests/phase2_verification.csv`. Modules 06-18 and the orchestration files do not exist yet.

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
| `R/` | Modules 01_setup to 05_incidents |

Runtime target: Google Colab R kernel restored from `Colab_R_libraries/colab_r_libraries.zip` (built by `AMADEUS_INSTALLER_for_R_runtime.ipynb`).

Data stays in the private Drive project. This public repository holds code, configuration and metadata only.

# Test logic

Executable test logic for modules 01-10, kept as `.txt` files so that no standalone R scripts are added before Phase 6. The files are testthat code; Phase 6 assembles `test_pipeline.R` from them. A CSV of results is not a substitute for these files.

| File | Covers |
|---|---|
| `helper-load.txt` | sources `R/01`-`R/10`, resolves fixture roots, disables PROJ network grid downloads |
| `test-00-unresolved.txt` | verification steps that cannot run here; always reported as skipped |
| `test-01-setup.txt` ... `test-05-incidents.txt` | Phase 2 modules (release confirmation now explicitly unknown, see EV19) |
| `test-06-storms.txt` ... `test-10-matching.txt` | Phase 3 modules: known-answer fixtures plus regressions against frozen research outputs |
| `mock-service.txt` | Python 3 local HTTP service for the acquisition adapters in `test-03-acquire.txt` |

## Running

```r
Sys.setenv(HG_ROOT = "<path>/reproducible",      # this folder's grandparent
           HG_DATA = "<scratch folder outside the repository>",
           HG_FIXTURES = "<private fixture root>",  # optional; fixture tests skip without it
           HG_REFS = "<frozen regression references>")
setwd(file.path(Sys.getenv("HG_ROOT"), "tests", "logic"))
source("helper-load.txt")
for (f in sort(list.files(".", "^test-.*\\.txt$"))) testthat::test_file(f, env = new.env(parent = globalenv()))
```

In Colab, run the AMADEUS runtime installer first; the tests do not install packages. Optional packages (stormwindmodel, stringdist, prism, geosphere, RANN) are needed only by the modules that use them.

## Fixtures

Fixtures are copies of original research inputs and outputs. They are not committed because the repository is public. `HG_FIXTURES` holds `drive/` (raw snapshots, county files, TRI and MRDS tables, HURDAT2, state boundaries, CDL raster, 2022 NRC review tables), `p3/` (frozen storm, wind, environment, proximity, matching and attribution tables, named as in `manifests/phase3_verification.csv`), `tceq/` (pinned scrape archives `incidents.csv.zip` and `incident_contaminants.csv.zip`) and `drive_scripts/` (original Drive script 48 for direct comparisons). `HG_REFS` holds the regression references listed in `manifests/regression_references.csv` under their flattened Drive paths. `fixtures.csv` lists every fixture path with its Drive file ID or pinned GitHub URL, size, md5 and sha256, so a Colab session with Drive access can rebuild the fixture root and check it; the files themselves stay private.

## Reading results

A skipped test whose reason starts with `BLOCKED:` is unresolved, not passed. Regression tests compare against frozen outputs whose own evidence status is recorded in `manifests/evidence_register.csv`; reproducing a provisional label does not verify it.

# Phase 6 report: final pipeline assembly and verification

Positioning: HazardGraph is a retrospective, uncertainty-aware environmental risk assessment framework. It is not a validated operational prediction system. Certified bounds, guarantees and exact turnover are mathematical results conditional on the scoring model, the profile parameters and the admissible candidate assignments.

## 1. Scope

Phase 6 connects the 18 modules into one parameter-driven `targets` pipeline with two modes, runs it end to end for Texas (primary), Louisiana and North Carolina, and publishes aggregate results.

| Mode | Purpose | What it does |
|---|---|---|
| Full (`HG_MODE=full`, default) | Expert verification and reproducibility | Rebuilds a profile from frozen provider inputs and writes a versioned history release (private, facility-level) |
| Delta (`HG_MODE=delta`) | Operations and planning use | Loads a named history release, recomputes new or revised storms and every storm whose historical evidence changes, and writes a new release |

A new NRC, FRS or Census snapshot is a new release built in full mode. Delta runs reject storms that need TRI years outside the release.

## 2. Scripts

| File | Lines |
|---|---|
| `R/01_setup.R` to `R/18_reporting.R` (18 modules) | 3,566 |
| `_targets.R` (pipeline) | 208 |
| `run.R` (runner, publication, assembly) | 233 |
| `tests/test_pipeline.R` (integrated tests) | 57 |
| Total | 4,064 |

No additional standalone R scripts. Colab notebooks: `HazardGraph_run.ipynb` (one state per session; full run, delta run, tests, publication; optional cross-state assembly).

## 3. Targets and dependencies

| Profile | Mode | Targets | Dynamic | Edges |
|---|---|---|---|---|
| `tx_independent_2004_2024` | full | 58 | 7 | 168 |
| `tx_independent_2004_2024` | delta | 45 | 3 | 111 |
| `la_independent_2004_2024`, `nc_independent_2004_2024` | full | 50 | 5 | 139 |
| `la_independent_2004_2024`, `nc_independent_2004_2024` | delta | 44 | 3 | 109 |

Dynamic branches: one per cohort storm (environment, certification, supplement), one per NRC year (files and parsed years) and, for Texas, one per regression storm. Texas adds TCEQ outcome evidence (quarantined) and the 12-storm regression. Every module except `08_proximity` feeds a target. `PIPELINE.md` holds the graph.

## 4. Runs

| State | Run | Commit | Storms | Storm-days | Facility-storm rows | Full | Delta | Release |
|---|---|---|---|---|---|---|---|---|
| TX | `pipeline_20261222T171030Z` | `14f80cf` | 32 | 258 | 1,008,278 | 68.1 min | 11.0 min | `hg_release_cohort32_full_7ce2378854` |
| LA | `pipeline_20261222T192504Z` | `73094bd` | 41 | 349 | 792,122 | 38.9 min | 11.2 min | `hg_release_la_cohort_full_307d51f6c5` |
| NC | `pipeline_20261222T212300Z` | `5057ded` | 65 | 603 | 904,094 | 61.4 min | 8.1 min | `hg_release_nc_cohort_full_151e8abcb5` |

The three commits differ only in code paths each earlier state never reached (component enumeration and turnover overflow for LA; storms without eligible facilities for NC); Texas results equal the committed Phase 5 tables. The runtime (`renv.lock`) is identical in all three runs. Cross-state assembly: commit `2121054`, package `phase6_package_20261222T232057Z`.

## 5. Results (top 50; consequence / release)

| Finding | TX | LA | NC |
|---|---|---|---|
| Top-50 places | 1,525 | 1,940 | 3,188 |
| Guaranteed in top 50 | 1,259 (82.6%) / 1,306 (85.6%) | 1,775 (91.5%) / 1,810 (93.3%) | 3,184 (99.9%) / 3,184 (99.9%) |
| Storms with any assignment-dependent facility | 23 / 22 of 32 | 32 / 32 of 41 | 4 / 4 of 64 |
| Storms whose top 50 can change (with exact turnover) | 23 of 32 / 22 of 32 | 21 of 30 / 22 of 31 | 4 of 64 / 4 of 64 |
| Median / largest exact maximum turnover | 11 / 31 ; 9.5 / 23 | 3 / 9 ; 2.5 / 12 | 1 / 1 ; 1 / 1 |
| Storms where sampling found less than the exact maximum | 17 of 23 / 17 of 22 | 6 of 21 / 3 of 22 | 0 of 4 / 0 of 4 |
| Certified turnover bound attained | 28 of 32 / 28 of 32 | 29 of 30 / 31 of 31 | 64 of 64 / 64 of 64 |
| Contributing historical options | 3,565 | 2,618 | 196 |
| Leakage violations | 0 | 0 | 0 |
| Integer program agrees with certified bounds | 69 of 69 | 95 of 95 | 22 of 22 |
| Bound witnesses replay | 405 of 405 | 590 of 590 | 61 of 61 |

Full tables: `tables/phase6/cross_state/headline_findings_by_state.csv` and `tables/phase6/<cohort>/`. The differences between states are descriptive; they occur alongside very different amounts of linked historical evidence, and no causal explanation is established (SC45). Recall against TCEQ outcomes stays quarantined and exists for Texas only.

## 6. Tests

| Group | TX | LA | NC |
|---|---|---|---|
| Test logic, modules 01-18 (172 blocks, frozen data) | pass | (state-independent; run once) | (run once) |
| Structure: valid script, acyclic graph, module coverage | pass | pass | pass |
| Resume: interrupted run, unchanged rerun | pass | pass | pass |
| Full run: nothing outdated, nothing errored | pass | pass | pass |
| Delta equals full; removed record touches later storms only | pass | pass | pass |
| End-to-end delta run equals the full run | pass | pass | pass |
| 12-storm regression and Phase 5 equality | pass | n/a | n/a |

32 of 32 checks pass (`tables/phase6/cross_state/tests_by_state.csv`, `manifests/phase6_verification.csv`). The delta checks of TX and LA were recomputed from the saved stores in N3 after a comparison fix (timing columns are excluded).

## 7. Changes made during the runs

| Commit | Change | Effect on results |
|---|---|---|
| `14f80cf` | NRC input files declared as a per-year file pattern (current `targets` releases forbid branching over a file stem) | none |
| `bb6b56f` | TRI years 2005, 2012, 2014, 2017, 2021 added, checked against the Zenodo record checksums | inputs for LA and NC |
| `57513e6`, `73094bd` | Exact integer keys for state deduplication (identical states in 300 of 300 random checks), memory-based enumeration cap, turnover pair-limit overflow fixed, per-storm tables joined with NA for absent columns, components above a limit recorded as limitations | TX unchanged; LA storms AL032021, AL092021 (Ida), AL142021 and AL062024 certified |
| `38ceee8` | Delta check compares tables without timing columns | test only |
| `5057ded` | A cohort storm with no eligible facility in reach yields an empty environment | one NC storm (2018) has 0 facilities |
| `2121054`, `ba64624` | Cross-state assembly, frozen copies of the added TRI years | none |

## 8. Limitations and blockers

- SB46 (provisional): exact turnover is not computed for 11 Louisiana storms (10 for release) whose components exceed the 4e6 state-pair limit; their certification is complete.
- SB47: Louisiana and North Carolina show geographic transferability with frozen parameters, not predictive validation.
- SB48 (pending): human verification of a stratified sample of 99 registry links is drawn (private); reviews are outstanding. Verification improves matching credibility; it does not establish causation or ranking accuracy.
- SB49 (partial): redistribution rights checked for HURDAT2, PRISM, EDGI TRI (CC0) and NRC; FRS and Census are US government works not checked against a terms page. Only aggregates are published (`manifests/data_rights.csv`).
- Carried forward: B8 = 0.92 links provisional (SB11); miss budgets in double precision (SB44, provisional); TCEQ outcome evidence quarantined; the 12-storm set is a regression reference only; no superiority, causation or prediction claims.
- NRC records are initial reports that were not validated by a response agency.
- North Carolina has little linked historical evidence (196 contributing options), so its rankings depend little on the assignment.

## 9. Reproduction

1. Open `HazardGraph_run.ipynb` in Colab with the R runtime; keep `repo_commit` as pinned and set `profile` to `tx_independent_2004_2024`, `la_independent_2004_2024` or `nc_independent_2004_2024`.
2. Run all cells (read access to the private Drive project is required). The notebook restores the research runtime, fetches the frozen inputs with checksum checks, runs full mode (resumable; the store is saved every 20 minutes and after each stage), runs delta mode from the new release, runs the integrated tests and publishes aggregate reports to `HazardGraph_rebuild_runs/<run id>/`.
3. After all three states have published, set `assemble = TRUE` in the last cell to rebuild the cross-state tables and package.
4. Delta use: `hg_run(profile, mode = "delta", release = "<release name>", storms = c("AL092024"), options = "<corrected options .rds>")`.

## 10. Records

`tables/phase6/` (per-state tables, cross-state tables, bibliography), `figures/phase6/`, `manifests/phase6_runs/` (run manifests, target metadata, dependency graphs, tests, package versions, PROJ grid and input checks), `manifests/phase6_verification.csv`, `manifests/frozen_inputs.csv`, `manifests/data_rights.csv`, `manifests/scientific_blocker_status.csv` (SB46-SB49), `manifests/supportable_claims.csv` (SC43-SC46), `renv.lock`.

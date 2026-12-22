# HazardGraph reproducible pipeline: build specification

Status: **Phase 3 implemented; verification partial.** Modules 01-10 exist. Modules 06-10 were tested in R 4.3.3 against known-answer fixtures and frozen references (section 14); several regressions are blocked by unavailable inputs, and none of the modules has run in the Colab R 4.6.2 runtime, so Phase 3 does not meet the completion rule in section 12. Modules 11-18, `_targets.R`, `run.R`, the assembled test script and the notebook are not implemented. Reproducing a frozen output does not verify the scientific evidence behind it (section 9).

## 1. Research baseline

| Item | Value |
| --- | --- |
| Source repository | `revak18/Hurricane_Risk_Assessment` |
| Baseline commit | `83ebfd97c710eb43022cd9fdcbf789b959c0cf3e` (2026-12-19 17:54:53 -0500) |
| Drive project | `Science_Fair/ScienceFairProject2027/HazardGraph` |
| Drive inventory date | 2026-12-19 (910 files, 73 folders, 4.24 GB; three illustration images in the project root are not research artifacts and are excluded) |
| Original code | 44 GitHub R files, 7 Drive-only R scripts, 2 archived Drive scripts, 4 notebooks |
| Latest research results | `Amadeus_Cloud_Downloads/processed/historical_evidence/`, last modified 2026-12-19 16:59 UTC |

Inventories: `manifests/source_inventory.csv` (code, with sha256), `manifests/drive_inventory.csv` (all Drive files, metadata only), `manifests/regression_references.csv` (frozen references), `manifests/coverage.csv` (capability mapping), `manifests/dependencies.csv`, `manifests/evidence_register.csv`, `config/sources.csv`.

## 2. Mandatory requirements

1. Do not modify, delete, move or overwrite any existing files in the original GitHub repository or Google Drive project.
2. Create the new implementation exclusively in the destination repository.
3. Every piece of data, transformation, calculation, matching decision, comparison, experiment, statistical analysis, mathematical result, research table and figure must be reproducible.
4. During research development, several searches, comparisons and analyses were performed by an LLM. Identify these wherever possible and reconstruct them using verifiable source data and programmatic procedures.
5. LLM-generated factual claims must not be treated as scientific evidence. Do not fabricate data, sources, matching decisions or validation results. Where independent human verification is necessary, preserve the original evidence, documented decisions and acceptance criteria as versioned research inputs.
6. Every external dataset must have traceable provenance: source organization, URL or API, query parameters, dataset version, temporal coverage, acquisition date, schema and content checksum.
7. Existing processed datasets and research results can be used as regression references, but must not silently substitute for reproducible upstream processing.
8. Preserve all scientifically meaningful research capabilities. Distinguish obsolete experiments from authoritative implementations. Document any decision not to migrate an existing analysis.
9. Make the software parameter-driven. Changing the hurricane, state, year, geographic region, scoring weight, buffer distance, threshold or inspection budget must not require rewriting scientific code.
10. Minimize script count and source lines through reusable functions. Do not create separate scripts for individual storms, years, datasets or experimental scenarios.
11. Keep scripts compact and human-readable. Use exactly one concise comment at the beginning of each logical segment and one concise completion statement per major processing stage. Avoid decorative separators, verbose comments, unnecessary variables, repeated imports and duplicated functions.
12. Do not sacrifice scientific correctness, meaningful QA checks, source-specific logic, exact numerical computation or mathematical guarantees to reduce code length.
13. Use targets to manage genuine computational dependencies, not simply to execute numbered scripts sequentially.
14. Do not claim successful execution, scientific verification or reproducibility unless it has actually been demonstrated.
15. The destination repository is public. Do not commit credentials, tokens, private Google Drive contents, sensitive evidence or restricted data.

Additional build rules for this repository:

- All scripts run in the Google Colab R runtime restored from `Colab_R_libraries/colab_r_libraries.zip`, built by `AMADEUS_INSTALLER_for_R_runtime.ipynb` (cells 2-5).
- Code, comments and documentation in this repository carry no tool or generator attribution.
- 21 R scripts in total (18 modules, `_targets.R`, `run.R`, `tests/test_pipeline.R`). Any additional R script needs a documented technical or scientific reason in this file.
- Reproducing a calculation and establishing its scientific validity are reported separately. A regression match shows that the new code reproduces the saved output; it does not show that the output is scientifically correct.

## 3. Destination structure

```
reproducible/
  _targets.R  run.R  README.md  BUILD_SPEC.md  renv.lock (generated in Phase 2 from the verified runtime)
  config/      study.yml  sources.csv  schemas.yml
  R/           01_setup.R ... 18_reporting.R
  tests/       test_pipeline.R
  evidence/    versioned human-verification inputs (public-safe only; see section 9)
  manifests/   coverage, inventories, references, dependencies, evidence register
  HazardGraph_run.ipynb
```

## 4. Authoritative methodology (latest, 2026-12-19)

The latest research results come from research log cells 337-356 and the inputs they read. These define the methods the new pipeline must reproduce first.

- **Facility universe (Texas).** EPA FRS Texas registry entries with a registry year no later than the storm year and a minimum track distance of 200 km or less. There are 535,261 facility-storm rows across 12 storms.
- **Environmental score.** Within each storm, W, R and P are percent ranks of modeled maximum sustained wind (stormwindmodel), PRISM storm-total rainfall and population within 1 km. C is TRI reporter status for the storm's TRI year. The consequence formulation is E = (W+R+C+P)/4. The release formulation is E = (W+R+C)/3.
- **Historical evidence.** NRC incidents are matched to FRS facilities and attributed to earlier storms. An incident is admissible only when it occurred before the target storm and its storm ended before the target storm. Each assignment option contributes w(D), where D counts the facility's prior storm exposures within 200 km. The original weighting is w = 1/(1+D). The alternatives are 1, 1/D and 1/sqrt(D). L_min, L_nom and L_max are the attainable lower, nominal and upper historical scores.
- **Priority.** S = E + beta·L with beta = 1. Ranks are descending, with ties broken by REGISTRY_ID in radix order.
- **Certification.** The incident-facility assignment graph is decomposed into components, and attainable component states are enumerated with integer-exact scores. Each facility gets exact lower and upper ranks and is classed guaranteed, dependent or outside for k = 50 and k = 500. Brute-force checks cover small components. Exact rational or algebraic comparison is used where scores involve 1/sqrt(D).
- **Turnover.** The exact worst-case top-50 turnover is computed by component dynamic programming over feasible cutoffs, with witness assignments. The probability that the maximum is attained comes from probability-weighted state enumeration.
- **Validation.** The outcome set is 132 TCEQ air-emission event facility-storm pairs, 49 of which overlap NRC records. The pipeline reports recall@50 and @500 for ten ranking methods across all storms, the 11 non-Harvey storms and the NRC-overlap strata. It also runs three inspection policies (Nominal, Certified-first, Worst-bound-first), exact sign and sign-flip tests, a storm-cluster bootstrap (10,000 replicates, seed 2027), leave-one-storm-out runs and budget sensitivity (10-500).
- **North Carolina prototype.** 776 NC TRI facilities × 3 buffers (300/500/1000 m) are joined with eight source families and Hurricane Ian screening. The screening scores from script 42 remain screening indices.

Superseded methods are kept in `coverage.csv` with `migration_status = superseded`. They include the floating-point exact-rank results (cells 294-300), the Harvey-only environmental score (cells 260-266), the first figure set (cells 318-321) and the Harvey DP stages whose intermediate files were never saved to Drive.

## 5. Module responsibilities and implementation contracts

All functions take explicit arguments (a profile list from `config/study.yml` and upstream artifacts) and return either a data frame that matches a `config/schemas.yml` contract or a path with a manifest entry. No function reads global state, Drive folder IDs or hard-coded storm, state or year values. Prefix `hg_` is reserved for package-level functions.

| Module | Responsibility | Core interfaces (contract) | Inputs → outputs (schemas) |
| --- | --- | --- | --- |
| 01_setup | Runtime verification, package and system dependency checks, configuration loading | `hg_config(profile)`; `hg_runtime_report(cfg)`; `hg_check_packages(cfg, groups)`; `hg_archive_check(cfg, zip)`; `hg_restore_archive(cfg, zip)`; `hg_drive_auth(cfg)`; `hg_init(profile)` | study.yml, runtime manifest → validated profile list, runtime report |
| 02_utils | File I/O with schema validation, checksums, manifests, QA tables, normalisation, ranking, geodesy | `hg_read(path, schema)`; `hg_write(x, path, schema, inputs)`; `hg_sha256(path)`; `hg_qa(stage, checks)`; `hg_norm_name()`, `hg_norm_address()`, `hg_norm_company()`; `hg_rank(score, id)`; `hg_gc_km(lat1, lon1, lat2, lon2)` | any → manifest_entry, qa_check |
| 03_acquire | Generic acquisition with paging, retries, caching, integrity checks and Drive synchronisation | `hg_acquire(ctx, source_id, mode = frozen/refresh)`; `hg_fetch_http`; `hg_fetch_arcgis`; `hg_fetch_socrata`; `hg_fetch_git`; `hg_resolve_links`; `hg_drive_restore`; `hg_drive_publish`; `hg_source_status(ctx)` | sources.csv, source_snapshots.csv → acquisition_record + raw files |
| 04_facilities | Facility and hazard inventories, historical TRI, chemical flags, regulatory identifiers | `hg_tri_tables(file, year, state)`; `hg_facility_counties`; `hg_hazard_layer(file, source_id, counties, crs, variant)`; `hg_mrds`; `hg_frs_inventory(path, states)`; `hg_program_flags`; `hg_facility_eligibility(fac, year)`; `hg_tri_history_records`; `hg_tri_history(records, years)`; `hg_regulatory_crosswalk` | raw → facility, hazard_feature_source |
| 05_incidents | NRC and TCEQ intake, update-chain reconciliation, materials and screening | `hg_nrc_year(workbook, year, rules)`; `hg_nrc_load`; `hg_nrc_links`; `hg_nrc_screen`; `hg_nrc_materials`; `hg_nrc_national(years)`; `hg_tceq_spills`; `hg_tceq_air`; `hg_review_records(path, kind)` | raw → incident, incident_material |
| 06_storms | HURDAT2 parsing, catalogs, windows, wind radii, observations, storm eligibility | `hg_hurdat2(file)`; `hg_storm_catalog(tracks, years)`; `hg_storm_windows(tracks)`; `hg_state_exposure(tracks, states)`; `hg_radii_exposure(track, points)`; `hg_wind_obs(source, stations, window)` | raw → storm_track, storm_catalog |
| 07_environment | Census geography and population blocks, rainfall rasters, flood zones, land cover | `hg_counties(year, states)`; `hg_blocks(vintage, state)`; `hg_prism(dates)`; `hg_nfhl(counties)`; `hg_cdl(year, region, margin_m)` | raw → spatial layers with provenance |
| 08_proximity | One generic buffer and proximity engine for all hazard and infrastructure sources | `hg_proximity(points, layer, buffers_m, crs, summarize = list())` | facility, hazard_feature_source → facility_buffer_features |
| 09_exposure | Facility-storm environmental reconstruction and integration | `hg_wind_field(track, points)`; `hg_rainfall(points, rasters)`; `hg_flood(points, zones)`; `hg_population(points, blocks, radius_m)`; `hg_environment(profile, ...)` | → facility_storm_environment |
| 10_matching | Incident-facility-storm matching, regulatory crosswalks, candidate recovery, uncertainty and evidence checks | `hg_match(incidents, facilities, methods, thresholds)`; `hg_attribute(incidents, catalog, rules)`; `hg_crosswalk(left, right, keys)`; `hg_benchmark_sample(x, allocation, seed)`; `hg_benchmark_metrics(matches, reviews)` | → incident_facility_option, incident_storm_attribution |
| 11_historical | Chronological evidence, exposure denominators, admissible assignments | `hg_history_evidence(evidence, b8, threshold, incidents, attribution)`; `hg_history_options(options, periods, targets, population)`; `hg_exposures(grid, tracks, storms, radius_km)`; `hg_denominators(exposure, targets, periods)`; `hg_contributions(options, exposure, denominators, weighting)` | → incident_facility_option (with D), exposure_denominator |
| 12_scoring | All score formulations, environmental indicators, historical weighting, baselines | `hg_environment_score(env, formulation)`; `hg_history_bounds(contributions, weighting)`; `hg_priority(scores, bounds, beta)`; `hg_baselines(priority, release)`; `hg_rank_exact(...)`; `hg_nc_screening(features, weights)` (later phase) | → priority |
| 13_certification | Assignment graphs, component decomposition, exact rank bounds, guaranteed classes | `hg_assignment_graph(options)`; `hg_component_states(component, scale)`; `hg_rank_bounds(priority, graph, targets)`; `hg_certify(bounds, k)` | → assignment_option, certification |
| 14_turnover | Exact top-k turnover, dynamic programming, cutoffs, witnesses | `hg_cutoffs(states, k)`; `hg_turnover_dp(states, k)`; `hg_turnover_witness(dp)`; `hg_turnover_probability(states, weights)` | → turnover_result, turnover_witness |
| 15_validation | External evidence, baselines, statistics and inspection policies | `hg_recall(ranks, positives, k)`; `hg_policy(cert, policy, budget)`; `hg_paired_tests(a, b)`; `hg_cluster_bootstrap(x, cluster, B, seed)`; `hg_leakage_audit(options, attribution, catalog)` | → validation_metric |
| 16_solver_verification | Independent verification: enumeration, exactness, witness replay, solver benchmark, lemma checks | `hg_bruteforce_bounds(component)`; `hg_replay(witness, options)`; `hg_lp_bounds(problem)`; `hg_exact_compare(a, b)`; `hg_lemma_audit(cert, policy)` | → qa_check tables |
| 17_sensitivity | Weighting, beta, ablation, missing candidates, budgets, leave-one-out, Monte Carlo | `hg_sensitivity(fun, grid)`; `hg_missing_candidates(graph, budgets)`; `hg_monte_carlo(options, n, seed)`; `hg_leave_one_out(results, unit)` | → validation_metric, certification variants |
| 18_reporting | All tables, figures and QA reports | `hg_table(name, x)`; `hg_figure(name, spec)`; `hg_qa_report(manifests)` | → reports/ files with manifest entries |

Contract rules that apply to every module:

- **Keys.** Primary keys are listed per table in `schemas.yml`. NC work keys facilities by `tri_facility_id`. Texas work keys them by FRS `REGISTRY_ID`. TRI records carry an FRS ID column, which provides the crosswalk between the two.
- **Spatial.** Buffers, areas and distances use EPSG:5070. Storm-facility distances are great-circle distances in km. Inputs are reprojected explicitly, never assumed.
- **Temporal.** Dates are UTC calendar dates. Storm windows run from the first to the last HURDAT2 fix. Historical admissibility follows `study.yml: universal.time`.
- **Missing data.** Follow `study.yml: universal.missing_data`. A failed acquisition stops the dependent target and is never converted to zero.
- **Exactness.** Certification and turnover use integer or rational arithmetic (`gmp`). Floating point is allowed only for reporting and must be checked against the exact values.
- **Randomness.** Every stochastic step takes `seed` and replicate counts from the profile.

## 6. Orchestration contracts

- `_targets.R` reads the profile and declares targets per artifact. Dependencies follow data flow (acquisition → inventories → exposure → matching → historical → scoring → certification → turnover → validation → reporting). Drive uploads are a final publication step, not intermediate targets. Per-storm work uses dynamic branching over `profile$storms`.
- `run.R` takes the arguments `profile`, `targets` (optional subset) and `publish` (logical). It verifies the runtime, authenticates Drive, runs `tar_make(callr_function = NULL)` and writes a run manifest.
- `tests/test_pipeline.R` holds unit tests (normalisation, ranking tie-break, exact comparison), small-graph brute-force tests for certification and turnover, and regression tests that compare outputs with `manifests/regression_references.csv` at the tolerances in `study.yml`.
- `HazardGraph_run.ipynb` is a Colab R notebook that restores the runtime, clones this repository and calls `run.R`.

## 7. Frozen regression references

There are 106 artifacts in 12 groups (`manifests/regression_references.csv`). 101 have sha256 checksums, row counts and headers recorded. Five files over 10 MB are still pending: `priority_priority.csv`, `environment_all_storms.csv`, `history_denominators.csv`, `environment_harvey_v2.csv` and `wind_harvey_qc.csv`. Their checksums must be computed in Colab, for example from the Drive `md5Checksum` field or by hashing a downloaded copy.

Headline values recorded in the references, to be reproduced exactly:

| Reference | Value |
| --- | --- |
| Statewide NC table | 776 facilities, 2,328 facility-buffer rows, 0 duplicates; 602 within the Ian 100-mile zone |
| NRC national batch | 22 workbooks (2004-2025), md5 per year; 597,546 reports; 3,075 national candidates; 144 candidate storms; 2,520 pilot incidents |
| Matching regression (v5) | B1 435, B2 587, B3 resolved 38, B4 458, B5 78, B6 328 |
| Texas scoring | 535,261 facility-storm rows over 12 storms |
| Certification, consequence | guaranteed top-50: 456 of 600 (76.0%); top-500: 5,800 of 6,000 (96.7%) |
| Certification, release | guaranteed top-50: 471 (78.5%); top-500: 5,844 (97.4%) |
| Harvey turnover | consequence exact maximum 17 = certified bound 17; release exact maximum 11 < bound 12 |
| External validation, 11 non-Harvey storms | release_hazardgraph recall@50 34.4% (33/96); hazardgraph 16.7%; environmental 9.4%; distance 0% |
| Weighting sensitivity | certified top-50 under original/inverse exposure/inverse sqrt/unweighted weighting: consequence 456/430/300/294, release 471/453/318/303 |

These values describe the saved artifacts. They become reproduction targets in later phases and are not claims that the pipeline reproduces them.

## 8. Reproducibility gaps (to resolve in later phases)

1. **Unpinned code sources.** The AMADEUS installer resolves `main` (observed commit 308b153); pin it and generate `renv.lock` from the verified runtime manifest (`hazardgraph_manifest.rds` inside the runtime archive). Phase 3 pinned stormwindmodel to 0.1.5.9 at commit `03e80bebdb96e9f24978e1174218c7b2688f8516` (the notebook's revision 03e80be, default-branch head) with weathermetrics 1.2.2; this commit reproduces the frozen wind tables, and the installer must install it.
2. **Runtime package gaps.** httr, readxl, stringdist, stringr, igraph, RANN, geosphere, gmp, prism and stormwindmodel are used by the research but absent from the installer package list. Modules 01-05 no longer need httr or stringr; readxl is required, and the others are checked as the `analysis_later` group. Their presence in the 178-package archive is still unconfirmed.
3. **Outcome data from an unofficial mirror.** The TCEQ air emission events come from `greg-randall/tceq-air-quality-events`. Phase 2 recovered the version: the Drive copies match the blobs at commit `73e4e534` byte for byte in size, and both files are now pinned with sha256. Reconciliation with official TCEQ records remains open.
4. **FRS national single file.** It was uploaded manually with no origin URL, release date or checksum. Phase 2 found no download code or URL anywhere in the original work; its origin stays undocumented. Registry year is parsed from a two-digit CREATE_DATE year with pivot 26 (research log) or R `%y` (script 48); 04_facilities exposes the pivot and records the rule per record.
5. **Snapshot sources.** ArcGIS and Socrata sources are named by access date (`Sys.Date()`). Later snapshots differ in content, for example Brownfields and NPDES. The statewide build uses `access_20260914`. Every raw ArcGIS snapshot on Drive now has a sha256 in `manifests/source_snapshots.csv`; refreshes register new candidate snapshots.
6. **Missing checksums.** MRDS, PRISM, NFHL, Census blocks, FRS state file, TCEQ Socrata extracts and ASOS responses still lack checksums; files over 10 MB need hashing in Colab. The historical TRI archive md5 values were recovered from `tri_history_audit.csv`. The county file registered as TIGER/Line has the cartographic-boundary schema (EV10); Phase 3 identified the required file as `tl_2022_us_county.zip` (TIGER/Line 2022, national county level, STATEFP 37), which is neither on Drive nor reachable from the build environment.
7. **Unsourced or manual data.** The Harvey StickNet values are typed into the notebook (EV03); Phase 3 located the published summary (Fernandez-Caban et al. 2019, BAMS, Tables 1-2) but not the raw data release, so both record sets stay provisional. There are also hand-picked IDs and keyword searches (EV04, EV05).
8. **Unconfirmed labels.** The 150-case benchmark labels are LLM-assisted preliminary reviews with human review pending (EV01), and the TCEQ review queue is entirely Pending (EV02). Matching metrics and the provisional B8 threshold (0.90) rest on EV01.
9. **Outcome-dependent storm selection.** The 12-storm cohort consists of storms with at least one TCEQ air positive, so outcome availability influenced selection (EV11). The cohort is kept for regression reproduction only.
10. **Lost intermediates.** Harvey DP stage files (`harvey_dp_*`) and the outputs of Drive scripts 43-47 were written only to the Colab session and are not on Drive.
11. **Hard-coded state.** Research log cells use Drive file IDs, objects left from earlier cells (`if (!exists(...))`) and hard-coded expected counts. The new modules take these values from configuration and regression references.
12. **Temporal mismatch.** FEMA NFHL zones are current effective maps rather than storm-year maps, and flood exposure is not part of the 12-storm score E.
13. **Unchecked format assumptions.** Census 2000 SF1 fixed-width field positions are hard-coded and must be checked against the SF1 technical documentation.
14. **Uncalibrated miss budgets.** The missing-candidate miss budgets are assumed values with no calibration audit.
15. **Missing seeds and timing.** Monte Carlo and turnover sampling used seed 2027, but sample sizes are spread across cells. Solver timing columns depend on the machine.
16. **Drive-only scripts.** Scripts 00_bootstrap and 43-48 exist only on Drive. Their sha256 values are recorded in `source_inventory.csv`.
17. **Unreviewed documents.** `Research Paper - Initial DRAFT` (2026-11-06), `HazardGraph Project Progress.pdf` and the slide deck have not been checked for claims that need regression or provenance support.

## 9. LLM-dependent and undocumented research activities

`manifests/evidence_register.csv` lists twenty items (EV01-EV20) with acceptance criteria and an `evidence_status`. EV09-EV13 record undocumented research decisions found in Phase 2 and EV14-EV20 those found in Phase 3, each with the original decision, its evidence status and the proposed correction. Migration rules:

- Evidence statuses are `source_record`, `programmatic_candidate`, `provisional_llm_review`, `pending_human_review` and `human_verified`. Every incident and review record carries `confirmed_release = NA` with `release_verification = not_independently_verified` until independent evidence is documented; NA never means confirmed absence, and `hg_release_confirmed()` counts a release only when it is independently verified (EV19). Matching keeps separate states: algorithmic_candidate, provisional_llm_review, human_reviewed, source_verified, ambiguous, rejected and unresolved.
- LLM-assisted labels and notes are never used as ground truth. They may be kept as historical context in private storage, but metrics are computed only from human-confirmed reviews that follow the `benchmark_review` schema.
- Evidence files that contain incident narratives, review notes or third-party pages stay in private Drive storage. `evidence/` in this public repository holds only checksums, decision records and acceptance criteria.
- Analyses requested by external reviews (EV07, EV08) are reproduced programmatically, and their hypotheses and metrics are fixed in `study.yml` before rerunning.

## 10. Software dependencies and runtime

- Colab R kernel `ir`, R 4.6.2, Ubuntu 24.04.5 (noble), GDAL 3.8.4. The runtime changed on 2026-12-18, and the earlier jammy-based archive stopped working.
- System libraries: libgdal, libgeos, libproj, libudunits2, libsqlite3, libarchive, libssl, libcurl, libxml2, gfortran, cmake.
- Packages and their status are listed in `manifests/dependencies.csv`. `renv.lock` is not committed in Phase 1. It is generated during environment verification from the restored runtime.
- Drive access uses `googledrive` with OAuth (`drive_auth(use_oob = TRUE)`). Mounting Drive from the R kernel failed in the original work. Tokens are never written inside the repository.

## 11. Decisions not to migrate

| Capability | Decision | Reason |
| --- | --- | --- |
| CAP002 old installer | not migrated | incompatible with the current Colab runtime |
| CAP041 predictive models (random forest, ROC/PR) | deferred: optional reproducible exploratory analysis in a later validation phase | excluded from the primary methodology (Phase 2 decision 1) |
| CAP080 archived setup/test scripts | not migrated | smoke tests only |
| Per-source Mecklenburg scripts (CAP016, CAP017) | folded into generic functions | region becomes a parameter |
| Superseded research-log methods | not run by default | kept reachable through configuration only where a regression comparison needs them |

## 12. Phase plan

- **Phase 2 (done):** 01_setup, 02_utils, 03_acquire, 04_facilities and 05_incidents; acquisition manifests for all sources. Open items: run the module tests in Colab, verify the runtime archive manifest, generate `renv.lock` from it, and hash the files over 10 MB.
- **Phase 3 (current):** 06-10 (storms, environment, proximity, exposure, matching), with regression against the NC, Harvey, Texas, NRC and TCEQ references. Open items: section 14.
- **Phase 4:** 11-12 (historical, scoring), regression against the historical scoring references, and human review procedures for EV01 and EV02.
- **Phase 5:** 13-17 (certification, turnover, validation, verification, sensitivity), with exact regression against the 2026-12-19 results.
- **Phase 6:** 18 reporting, `_targets.R`, `run.R`, the notebook, the full test suite and an end-to-end run report.

A phase is complete only when its tests run in the Colab runtime and the run log and manifests are committed.

## 13. Phase 2 implementation record

Decisions adopted for this phase:

1. Random-forest and preliminary predictive-model experiments (CAP041) become optional reproducible exploratory analyses for a later validation phase, outside the primary methodology.
2. The 150-case benchmark labels are provisional LLM-assisted reviews (EV01) and are carried as `provisional_llm_review`.
3. The TCEQ review queue and its 132 positive facility-storm pairs are programmatic candidates (EV02), not confirmed releases.
4. The 12-storm study is preserved for regression reproduction; outcome availability influenced its storm selection (EV11).
5. Reproducing a calculation and establishing its scientific validity are reported separately (section 2).
6. Undocumented research decisions are reproduced by default and recorded with a proposed correction (EV09-EV13); corrections are opt-in parameters.

Verification categories used in `manifests/coverage.csv`: `runtime_verified` (executed and compared with fixtures or frozen references), `statically_checked` (parsed and lint-checked only), `blocked_unavailable_inputs` and `pending_scientific_verification`. Tests ran in R 4.3.3 on Ubuntu 24.04 with GDAL 3.8.4, PROJ 9.4.0 and GEOS 3.12.1, not in the Colab runtime. The temporary test harness is not part of the repository; `manifests/phase2_verification.csv` lists each test and its result.

Regression results against frozen references (stable identifiers, all shared columns):

| Reference | Result |
| --- | --- |
| NC TRI 2022 facilities and chemicals | identical (776 facilities, 2,213 chemical records) |
| Superfund, hospitals, AFO | identical (42, 157, 2,479 records; AFO with original field rules) |
| Substations, Brownfields | identical except county membership of one boundary record each |
| Wastewater permits | 2,597 of 2,605 identical; 8 coastal permits fall outside the persisted county file |
| MRDS county assignment and classification | 5,177 of 5,179 county assignments and all classifications identical |
| NRC 2022 screening, links, incidents, materials | identical on the linked-report subset rebuilt from frozen outputs; all 9 screening metrics reproduced |
| TCEQ air scrape at commit 73e4e534 | 103,391 reports, 103,388 incidents, 574,250 contaminant rows, no orphan contaminants |

The 12 county-boundary differences are consistent with the original outputs having used full TIGER/Line counties while Drive holds a cartographic-boundary file (EV10). They are reported, not corrected.

Blocked by unavailable inputs (files over the 10 MB transfer limit or not persisted): NRC annual workbooks, MRDS archive, FRS national file, historical TRI archives, full TCEQ spills extract, TIGER/Line county snapshot and the Colab runtime archive. The corresponding frozen references are registered for later comparison.

## 14. Phase 3 implementation record

New modules: `06_storms.R` (10 functions), `07_environment.R` (11), `08_proximity.R` (7), `09_exposure.R` (13) and `10_matching.R` (31). They reuse 14 functions from 01-05, including the normalisers, similarity, point, transform, QA, county join, archive, registry-year and review-record functions.

Changes to modules 01-05 (each documented in `manifests/evidence_register.csv` or here):

1. `01_setup.R`, shared interface extension: `hg_proj_network()` switches PROJ network grid downloads for sf and terra, and `hg_init()` applies `universal.runtime.proj_network` (default false). With the PROJ CDN unreachable, terra returned NaN coordinates.
2. `02_utils.R`, verified defect: `hg_qa_stop()` built its failure subset with `==`, which produced NA rows when a status was NA; it now treats NA status as a failure.
3. `05_incidents.R`, interface change (EV19): `confirmed_release` is NA with `release_verification`, and `hg_release_confirmed()` is the only test for a confirmed release. The Phase 2 test logic was updated, and the acquisition test now expects the registered ASOS snapshot (SRC22).

Executable test logic for all ten modules is kept in `tests/logic/` as testthat `.txt` files (no standalone R scripts); `manifests/phase3_verification.csv` records each test with its inputs, method, expected and observed values, outcome and category. Run in R 4.3.3 on Ubuntu 24.04 (GDAL 3.8.4, PROJ 9.4.0, GEOS 3.12.1): 101 tests, 772 expectations, 0 failures, 15 skipped as blocked. Modules 06-10 account for 50 tests: 33 known-answer fixtures, 10 regressions against original data and 7 blocked.

Regression results (stable identifiers, all shared columns):

| Reference | Result |
| --- | --- |
| HURDAT2 Ian track, catalogue, state exposure | 40 fixes identical; catalogue metrics identical; distances within 0.0014 km; 1,822 state-exposure rows |
| Ian corridor and wind-radius exposure | 602 facilities within 100 miles; 776 summaries and 31,040 observations identical with the original date-truncated timing (EV16) |
| Mecklenburg CDL, hazard levels, release features, eight proximity sources | identical (192 facility-buffer rows; pair counts identical) with the county variant (EV15) |
| Statewide features (2,328 rows) | identical except wastewater at 1 count row and 3 nearest distances (EV10) and trauma counts at 2 rows (EV14) |
| Harvey station, StickNet and land-water wind tables | within 1e-9 at the pinned commit with all validation points as land (EV18) |
| Texas wind, integration and final QC | 5 of 12 storms identical (95,711 rows, 95,691 score-ready); the 535,323 / 535,261 totals are not fully reproduced |
| B1-B6, summary, B8 sweep, final statuses | identical for FL, LA, NC, NJ, TX; NY evidence blocked |
| Benchmark sample and reference | identical 150-case sample (seed 2027); 32 reference cases; HG138 kept and flagged (EV05) |
| Pilot association, national attribution | 378 pilot pairs identical; ExplicitName identical (1,920); distance-based methods differ only for incidents that need blocked coordinates |
| Pilot candidates, registry reconciliation | 6 candidates and 96 ranked rows identical |
| TCEQ air candidates, exposure, positive pairs | 991, 203 and 132 identical; still programmatic candidates (EV02) |

Blocked: Colab runtime; TIGER/Line 2022 county file; FRS national and state snapshots (Harvey and remaining Texas grids, B7/B8 similarity recomputation, TCEQ program links); NY candidate evidence; PRISM, Census, FEMA and CropScape downloads; component files of seven Texas storms; the StickNet raw data release.

## 15. Phase 3A implementation record

Scope: source provenance, the NRC and TCEQ review packages, the outcome-independent Texas cohort and the previously blocked regressions. No new module; modules 11-18 are still to come. Details are in `PHASE3A_REPORT.md`, `manifests/phase3a_verification.csv` and `manifests/scientific_blocker_status.csv`.

New functions in existing modules:

| Module | Functions | Purpose |
| --- | --- | --- |
| 03_acquire | `hg_snapshot_reconcile`, `hg_source_lineage`, `hg_bibliography`, `hg_bibtex` | snapshot checksums against package records; research copy versus provider snapshot; one bibliography |
| 06_storms | `hg_independent_cohort`, `hg_cohort_inputs`, `hg_cohort_dates` | 32-storm outcome-independent cohort and the inputs each storm may use before its start |
| 07_environment | `hg_prism_snapshot` | PRISM grids read in place from the archived daily files |
| 01_setup | `hg_proj_grids`, `hg_proj_state` | pinned PROJ transformation grids checked by sha256 and applied once per session; PROJ library, database and grid state for the run record |
| 10_matching | `hg_rater_agreement`, `hg_wilson`, `hg_review_audit`, `hg_benchmark_metrics`, `hg_benchmark_predictions`, `hg_match_candidates`, `hg_tceq_outcomes`, `hg_temporal_audit`, `hg_id_cases`, `hg_id_resolution`, `hg_threshold_select`, `hg_validation_feasibility`, `hg_verification_queue`, `hg_verification_form` | review statistics and support, held-out metrics with Wilson intervals and label and metric states, TCEQ outcome sets, leakage audit, development-split threshold selection, validation feasibility, human verification queue and blind form |

`hg_source_status` (03) now counts provider snapshots apart from research copies. Configuration: `study.yml` gains the profile `tx_independent_2004_2024` (cohort rule, historical cutoffs, census positions and totals, TCEQ review rules) and, in `nrc_national_2004_2025`, `review_benchmark_2026_12` (held out) and `development_benchmark` (Texas, selection on validation, one test evaluation). `sources.csv` gains SRC33 (NRC review package), SRC34 (TCEQ review package) and SRC35 (blocker-resolution and lineage packages); SRC06, SRC07 and SRC16 record their Phase 3A findings.

Rules carried into later phases:

1. The 150-case NRC sample is held out: no threshold or rule is tuned on it, and its labels are `algorithmic_candidate` until two independent human reviews with archived evidence exist (EV21).
2. Thresholds are selected on the Texas development benchmark validation split and reported once on its test split; the benchmark contains positives only.
3. TCEQ outcomes are reported spills. Facility links count only when the county and 2 km rule holds; storm text is a reference by the reporter, not causal attribution; all NRC overlap rejections are quarantined (EV22, EV23).
4. Confirmatory work uses the 32-storm cohort and the historical cutoffs in `tx_independent_2004_2024.historical`; the 12-storm cohort is a regression set only. Results built from current provider revisions are retrospective reconstructions.
5. Research copies and provider snapshots are kept apart: `manifests/source_lineage.csv` says which inputs are exact reproductions and which are replacements.
6. One PROJ state per session: the grid service is off and the grids in `manifests/proj_grids.csv` are applied by `hg_init` (or the test helper) before any coordinate transformation. GDAL keeps the first transformation it builds, so a different state needs a new R process.
7. Labels from the review packages and the development benchmark are `algorithmic_candidate`; every statistic computed against them is quarantined until the human verification in EV28 is complete. B8 = 0.92 is provisional and the configured matching threshold stays 0.90.
8. Only claims marked supportable in `manifests/supportable_claims.csv` may be stated as results.

Snapshot and large-file regressions run in Colab through `HazardGraph_Phase3A_Colab_verification.ipynb`, which reads `tests/logic/fixtures_phase3a.csv`, reassembles split archives, extracts package members and writes comparison tables. Locally (R 4.3.3): 126 tests, 895 expectations, 0 failures, 29 skipped (6 blocked, 3 needing the local mock service, 20 needing snapshots or large research files).

First Colab run of the Phase 3A test logic (R 4.6.2, 2026-12-21): 126 tests, 115 pass, 4 fail, 7 skipped. TIGER, MRDS, all NRC workbooks, the official HURDAT2 release, the FRS comparison, the seven remaining Texas storms, NY, B8, the TCEQ program links and the development benchmark pass. TRI from current EPA archives, PRISM rainfall, census population and the Harris NFHL do not reproduce the research values; the TRI test now also restores the EDGI Zenodo copies the research used, and the environment tests record diagnostics for the rerun.

Rerun `phase3a_20261221T130801Z` (commit 2fabe1b): 94 tests, 84 pass, 3 fail, 7 skipped. The EDGI Zenodo TRI copies reproduce the research tables exactly; the EPA archives are a recorded replacement. The development benchmark selected B8 threshold 0.92 (`development_benchmark.provisional_threshold`, provisional); the legacy 0.90 stays configured. PRISM rainfall (99.87-99.94% exact), census population (97-100% exact) and Harris flood zones (13 of 25,735 differ) still fail; the residuals fit a datum shift between facility points labelled WGS 84 and NAD83 layers (EV27), tested by the datum check notebook with the PROJ grid service on (`HG_PROJ_NETWORK=1`).

Datum check `phase3a_datum_20261221T142203Z` (commit b633e21, PROJ grid service on, 0.71 m shift for WGS 84 labels): PRISM rainfall, 2010 and 2020 population and the Harris NFHL reproduce exactly, and 2000 population reproduces with the research WGS 84 label on the SF1 points; the NC land-cover regression needs the service off. The research session state is recorded in `study.yml` (`tx_12_storms.research_session`). Confirmatory work labels FRS and SF1 points NAD83 (`tx_independent_2004_2024.datum`).

Follow-up (`PHASE3A_REPORT.md` section 8): the live grid service is replaced by the seven HPGN grids of PROJ-data 1.17.0, pinned by sha256 and applied once per session; in the build environment they reproduce the research shift exactly. Review statistics are quarantined, B8 = 0.92 is provisional, validation feasibility is recalculated without unresolved NRC overlaps (`manifests/validation_feasibility.csv`), supportable claims are listed in `manifests/supportable_claims.csv`, and the 1,820 decisions that need independent human verification are listed privately (EV28) and summarised in `manifests/human_verification_summary.csv`. The pinned-grid Colab run uses `HazardGraph_Phase3A_Colab_verification_v4_pinned_grids.ipynb`. Phase 4 has not started.

## 16. Phase 4 implementation record

Scope: historical incident evidence and scoring. New modules `R/11_historical.R` and `R/12_scoring.R`; `04_facilities` gains `hg_frs_date`, `09_exposure` gains the date rule in `hg_storm_grid` and `hg_storm_environment`. Records: `manifests/phase4_verification.csv`, SB38-SB40, SC29-SC32.

| Module | Functions | Purpose |
| --- | --- | --- |
| 11_historical | `hg_storm_periods`, `hg_history_evidence`, `hg_history_candidates`, `hg_history_options`, `hg_exposures`, `hg_denominators`, `hg_weight`, `hg_contributions`, `hg_history_audit`, `hg_history` | candidate links and attributions (rebuilt from provider records for the cohort), rolling chronological eligibility, exposures within the radius, fixed target denominators D, contributions under four weightings |
| 12_scoring | `hg_frac`, `hg_rank_num`, `hg_environment_score`, `hg_history_bounds`, `hg_priority`, `hg_exact_cmp`, `hg_rank_exact`, `hg_baselines`, `hg_rank_overlap`, `hg_priority_audit`, `hg_score_cohort`, `hg_rank_agreement`, `hg_score_tables` | exact E = E_num/E_den, L = w(D) * q with q exact, S = E + beta * L, exact ranking with radix tie-breaks, the ten comparators, paper tables |

Rules carried into later phases:

1. An incident enters a target only when its date and the end of every storm it may be attributed to precede the target's first fix; the target storm never contributes.
2. D is fixed per facility and target: exposures within 200 km to storms that ended before the target start. Contributions keep every option, contributing or not.
3. With D fixed, L_min, L_nom and L_max are w(D) times exact counts or shares; rational weightings are ranked exactly, 1/sqrt(D) in double precision and flagged (SB39).
4. The corrected cohort uses provider snapshots in NAD83, registry CREATE_DATE on or before the storm start, QC score-ready rows, B8 = 0.92 (provisional) and cohort storms for D. Every link is an algorithmic candidate (SB40); results are retrospective reconstructions.

Colab: `HazardGraph_Phase4_historical_scoring.ipynb` runs the test logic for 01, 04, 09, 11 and 12 and builds the cohort, caching each storm environment in `HazardGraph_rebuild_runs/phase4_cache`. Locally (R 4.3.3): 150 tests, 1,009 expectations, 0 failures, 32 skipped.

## 17. Phase 5 implementation record

Scope: certification, optimization and validation. New modules `R/13_certification.R` to `R/17_sensitivity.R`; settings in `config/study.yml` (`profiles.tx_independent_2004_2024.scoring.certification`).

| Module | Functions | Purpose |
| --- | --- | --- |
| 13_certification | `hg_assignment_graph`, `hg_component_states`, `hg_limbs`, `hg_limb_norm`, `hg_limb_mul`, `hg_big_cmp`, `hg_sign2`, `hg_sign3`, `hg_cert_keys`, `hg_ahead`, `hg_exact_bounds`, `hg_certify_storm`, `hg_certify`, `hg_storm_states` | assignment graph and components, integer keys (algebraic comparison under 1/sqrt(D)), exact rank bounds, guaranteed top-k classes |
| 14_turnover | `hg_turnover_problem`, `hg_wins`, `hg_feasible_thresholds`, `hg_turnover_dp`, `hg_turnover`, `hg_assignment` | exact maximum top-k turnover by dynamic programming over components, witness reconstruction |
| 15_validation | `hg_leakage_audit`, `hg_policy`, `hg_policy_summary`, `hg_recall`, `hg_paired_tests`, `hg_cluster_bootstrap` | leakage audit, inspection policies, descriptive outcome statistics (quarantined) |
| 16_solver_verification | `hg_bruteforce_states`, `hg_states_agree`, `hg_replay_ranks`, `hg_replay_bounds`, `hg_replay_turnover`, `hg_ilp_bounds`, `hg_lemma_audit` | independent enumeration, integer program, witness replay, guarantee checks |
| 17_sensitivity | `hg_monte_carlo`, `hg_cert_counts`, `hg_ablation`, `hg_missing_candidates`, `hg_leave_one_out`, `hg_certification_study` | Monte Carlo against exact turnover, weighting, beta, missing-candidate, ablation and leave-one-out analyses; cohort study driver |

Rules carried into later phases:

1. Certification is exact: integer keys on the common scale lcm(E denominator, 1 + D) times the beta denominator, guarded below 2^53; ties break by radix REGISTRY_ID. Under 1/sqrt(D) every adjacent pair within 1e-9 is compared algebraically (SB39 resolved).
2. A component's states are its distinct facility count vectors; bounds use exact own-score conditioning for facilities straddling k. A nominal rank is a point summary and may fall outside the bounds (SB42).
3. Turnover thresholds are values an assignment attains as its Kp-th place; the DP minimises overlap over threshold pairs and the witness is replayed by direct ranking.
4. Guarantees are conditional on the scoring model, the B8 = 0.92 links and the candidate sets (SB11, SB40). Outcome statistics use the TCEQ facility-linked set and are labelled quarantined (SB20, SB36); the 12-storm cohort is a regression set.
5. Facility-level certification is written only to the private run folder; `tables/phase5/` holds aggregates.

Colab: `HazardGraph_Phase5_certification_v2.ipynb` (run `phase5_20261222T014815Z`, commit `42649d2`) runs the test logic for 13-17 and `hg_certification_study` on both cohorts (9.8 and 14.9 minutes on two cores), reading the Phase 4 cache. Test logic: 14 pass, 0 fail. Results: `PHASE5_REPORT.md`, `manifests/phase5_verification.csv`.

Supplement (commit `43de404`, run `phase5b_20261222T025216Z`, notebook `HazardGraph_Phase5_supplement.ipynb`): functions added to existing modules, no new module. `12_scoring` gains `hg_rank_discrepancy` (exact ranks against reference doubles); `13_certification` gains `hg_nominal_attainability`; `15_validation` gains `hg_leave_one_storm_out`, `hg_recurrence` and `hg_outcome_evidence`; `16_solver_verification` gains `decompose = FALSE` in `hg_ilp_bounds` and `hg_exhaustive_ranks`; `17_sensitivity` gains `hg_miss_budget`, `hg_certification_supplement` and `hg_study_headlines`. Settings `miss_budgets` and `exhaustive_joint_states` join the certification block.

6. A nominal rank is a point summary of a fractional average of assignments; it carries no guarantee and may lie outside the certified bounds unless the nominal shares are attainable (SB42).
7. Miss-budget bounds follow the research in double precision and report near ties (SB44); every other certification statement is exact.
8. Paper headlines come from `tables/phase5/headline_findings.csv`, which records numerator, denominator, unit and aggregation; sums across storms of per-storm maxima are not reported.

## 18. Phase 6 implementation record

Scope: final assembly. New files: `R/18_reporting.R` (`hg_table`, `hg_figure`, `hg_report_manifest`, `hg_tab_cohort`, `hg_tab_sources`, `hg_tab_methods`, `hg_tab_solver`, `hg_fig_certification`, `hg_fig_turnover`, `hg_fig_sensitivity`, `hg_claims_register`, `hg_bibliography_report`, `hg_limitations_report`, `hg_qa_report`), `_targets.R` (56 targets, 6 dynamic), `run.R` (`hg_run`, input fetchers, resumable store, `renv.lock`, run manifest, publication), `tests/test_pipeline.R` (`hg_test_pipeline`), `HazardGraph_run.ipynb` and `PIPELINE.md`. Module changes: `17_sensitivity` exposes `hg_combine`, `hg_study_outcomes` and `hg_supplement_outcomes` so storm branches and cohort-level outcomes can be built separately; `13_certification` accepts an empty assignment graph. Test logic: `test-18-reporting.txt`; `test-01` and `test-02` updated for the Phase 5 verification manifest and the Phase 4 denominator key.

Rules:

1. The pipeline runs from provider snapshots and review packages listed in `tests/logic/fixtures*.csv`; previously computed research results enter only the 12-storm regression branch, as references.
2. Storm-level work branches dynamically over the cohort (environment, certification, supplement), the 12 regression storms and the NRC years; cohort-level outcomes are computed once from the combined branches.
3. `tar_make(callr_function = NULL, envir = globalenv())` so that module functions are tracked as dependencies; a changed function or input rebuilds only what depends on it.
4. The store is saved to `HazardGraph_rebuild_runs/pipeline_store/` after each stage; a restarted session restores it and skips finished targets.
5. Report tables refuse facility- or incident-level columns; outcome tables carry `metric_state = quarantined`; the methodology table marks guarantees as conditional and miss budgets as provisional (SB44).
6. Two modes from one pipeline: full mode rebuilds a profile and writes a versioned history release (`hg_tg_release`, private); delta mode (`HG_MODE=delta`) loads a release, recomputes new or revised storms and every storm whose historical evidence fingerprint changes (`hg_tg_affected`), and writes a new release. Delta equals full is checked in every run (`delta_check`) and end to end (`hg_test_pipeline(delta_store = )`).
7. State profiles extend the Texas profile (`extends:` in `config/study.yml`); Louisiana and North Carolina change only the state, its FIPS code, the census files and the expected cohort counts, fixed before any result was examined.
8. Computational limits are recorded, not hidden: a component above the enumeration cap or the turnover state-pair limit becomes a limitation row with its size (headline H25 counts storms over the enumeration cap). State deduplication uses exact integer keys.
9. Inputs come from frozen Drive copies (`manifests/frozen_inputs.csv`) with provider URLs as fallback; every file is checked against its recorded checksum.
10. Cross-state assembly (`hg_assemble`) reads published runs only and publishes aggregates; regression outputs that hold facility- or incident-level rows stay private.


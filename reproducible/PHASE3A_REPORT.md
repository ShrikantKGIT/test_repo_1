# Phase 3A report: scientific verification and remaining blockers

Date: 2026-12-20, updated 2026-12-21 with three Colab runs. Scope: source provenance, the NRC and TCEQ review packages, the outcome-independent Texas cohort, historical validity and the regressions that were blocked in Phases 2 and 3. Every number below was produced by the functions named next to it, from the inputs listed in `config/sources.csv` and `manifests/source_snapshots.csv`. Check-level records are in `manifests/phase3a_verification.csv`; blocker states are in `manifests/scientific_blocker_status.csv`.

## Status in one table

| State | Blockers | Meaning |
| --- | --- | --- |
| PASS | 23 | verified with evidence in this phase |
| FAIL | 2 | a reported result is contradicted (TCEQ-NRC overlap rejections) or a requirement cannot be met with the data (confirmatory validation power) |
| QUARANTINED | 8 | data or labels kept, marked, and excluded from any claim that needs them verified |
| BLOCKED | 1 | operational availability of historical inputs (no information exists) |

## 1. Source provenance

`hg_snapshot_reconcile` compared the 77 files of the authoritative snapshot folder (checksums from Colab run `phase3_20261221T020631Z`) with the package storage and download records. Result: 53 exact sha256 and byte matches, 23 split parts of verified archives, 1 archive assembled from verified parts, no differences. The 146 package members listed in Colab match their download records in bytes; their sha256 values are recomputed in the Phase 3A Colab run (`manifests/snapshot_members.csv`).

`hg_source_lineage` sorted the research copies against the provider snapshots (`manifests/source_lineage.csv`):

| Relation | Files | Examples |
| --- | --- | --- |
| exact reproduction | 23 | Texas state boundary (SRC05); all 22 NRC workbooks CY04-CY25 (SRC15) |
| replacement | 29 | EDGI Zenodo TRI copies replaced by current EPA files (SRC02); official HURDAT2 2025 release (SRC07) |
| replacement, research hash never recorded | 17 | NC layer downloads (SRC08-SRC14), research FRS national copy (SRC16), TCEQ export (SRC18), wind-model source (SRC29) |
| same size, different bytes | 1 | Mecklenburg CDL raster (SRC03) |
| same size, research hash pending | 1 | MRDS archive (SRC06); the Colab run found it identical |
| no provider snapshot | 6 | project records (StickNet transcription, review files) |
| new provider snapshot | 31 | PRISM dates, Census 2000-2020 products, FRS Texas file, NFHL Harris County |

Findings:

- **MRDS.** The manually downloaded `mrds-csv.zip` (25,791,223 bytes, sha256 `31be4baa…`), the research copy and the Penn State institutional mirror (Last-Modified 2022-08-23) are byte-identical, and the MRDS intake reproduces every research record under TIGER/Line counties (Colab). The URL and access time of the manual download are not recorded.
- **TRI.** The research TRI files are the EDGI archive of EPA TRI Basic Plus data (Zenodo record 14649149, published 2025-01-15, CC0); their md5 values match the record. Restored from Zenodo they reproduce the research Texas tables exactly. The snapshot folder holds current EPA files instead, which fill every FRS identifier and re-key some facilities (section 5).
- **HURDAT2.** The research copy differs from the official 2025 release at file level (7,082,381 against 7,071,568 bytes). The 993 fixes of the 32 cohort storms are identical in both. The Colab run lists the storms whose tracks differ.
- **FRS.** The research national copy has no recorded origin or checksum. The EPA national snapshot replaces it, so research outputs built on the old copy are regression references only.
- **Bibliography.** `hg_bibliography` merged the provider records and method references into 60 entries with unique keys and roles (`manifests/bibliography.csv`, `.bib`).

## 2. NRC facility-identity benchmark (150 cases, held out)

The reported results reproduce exactly (`hg_rater_agreement`): 27 verified matches, 117 verified nonmatches, 6 unresolved; reviewer agreement 144 of 150 (0.96); Cohen's kappa 0.8801. The consensus equals reviewer B in all 150 cases.

The audit of each label (`hg_review_audit`) shows the labels cannot serve as reference truth:

| Support behind the decision | Cases |
| --- | --- |
| nonmatch because the registry search returned no hits | 60 |
| nonmatch tagged "[Manual review] Confirmed nonmatch", with no decision in `ambiguous_manual_review.csv` | 48 |
| nonmatch with candidates below the search threshold | 9 |
| match from a scripted search score (87-100) | 21 |
| match where the disagreement was settled by adopting reviewer B | 6 |
| unresolved, insufficient identifying details | 6 |

Both reviewer files are output of the same scripted EPA FRS search: 92 of 150 notes are identical, and the reviewed-to-final step changed 39 (A) and 48 (B) decisions without new evidence. Two nonmatches have neither company nor address. Evidence URLs exist for every case, but 23 rows have no hash, 127 rows share 42 hashes, and no page bytes were archived, so no hash can be recomputed. All 27 match identifiers have the valid `110` + 9 digit form. The labels are carried as `algorithmic_candidate` (EV21).

Existing rules (B1-B6 with B8 at 0.90) against these labels, Wilson 95% intervals, unresolved cases excluded:

| Rule | TP | FP | TN | FN | Precision | Recall | Specificity | F1 |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| strict (unique candidate) | 8 | 16 | 101 | 19 | 0.33 (0.18-0.53) | 0.30 (0.16-0.48) | 0.86 (0.79-0.91) | 0.31 |
| lenient (any candidate) | 25 | 34 | 83 | 2 | 0.42 (0.31-0.55) | 0.93 (0.77-0.98) | 0.71 (0.62-0.78) | 0.58 |
| strict, quarantined nonmatches removed | 8 | 1 | 8 | 19 | 0.89 (0.57-0.98) | 0.30 | 0.89 | 0.44 |
| lenient, quarantined nonmatches removed | 25 | 1 | 8 | 2 | 0.96 (0.81-0.99) | 0.93 | 0.89 | 0.94 |

The strict rule recovered the consensus registry identifier in 7 of 8 true positives. These are agreement rates with algorithmic labels. Most disagreement sits in the 108 quarantined nonmatches, and the unique links include both plausible links (a utility at its own plant address) and wrong ones (a utility linked to a chiropractic office at the same street address), so neither side can be scored as correct without human review. No threshold was tuned on this sample.

Threshold work moved to the Texas development benchmark (5,204 cases, 1,102 facilities, facility-grouped splits), run against the EPA national FRS snapshot in Colab. `hg_id_resolution` scored B8 thresholds from 0.85 to 0.99 on the validation split (697 cases): F1 is flat at 0.142-0.147, and `hg_threshold_select` picked 0.92 (ties go to the stricter value). On the test split (737 cases), evaluated once, 0.92 gives precision 0.83 (201 of 243 unique links; 0.78-0.87) and recall 0.27 (201 of 737; 0.24-0.31); the legacy 0.90 gives 202 of 250 links (precision 0.81). The threshold choice therefore changes almost nothing. Two limits stay: the benchmark holds positives only, selected through program links, so specificity cannot be estimated; and validation precision is 0.32 against 0.83 on test, so performance differs strongly between facility groups and case-level intervals understate the uncertainty.

## 3. TCEQ outcomes (127 incidents)

The reported counts reproduce: 127 verified incident records, 93 verified facility links (34 unresolved), 12 verified hurricane attributions, 127 rejected NRC overlaps. Facility agreement 117 of 127 (kappa 0.8163); attribution kappa 1; incident and overlap decisions never vary, so kappa is undefined.

What the decisions rest on (EV22, EV23):

- Reviewer notes are identical for all 127 incidents.
- `facility_verified` equals a rule: same county and reported coordinates within 2 km (83 cases), plus 10 cases beyond 2 km adjudicated verified by adopting reviewer A. The 10 are quarantined.
- `hurricane_attribution_verified` equals the narrative keyword flag exactly (12 cases, generic words such as "Hurricane"). This is the reporter's text, not causal verification.
- **Overlap rejections fail.** 119 incidents carried 1,408 candidate NRC links, all still `pending_independent_review`. `hg_tceq_outcomes` found 48 of the 119 with an NRC report at the same street address within one day (53 links, 16 from Harvey). All 119 rejections are quarantined. The other 8 incidents had no candidate in the broad screen, which does not prove there was no overlap.

Outcome sets, built from supported decisions only. All are reported spills; none is a confirmed hurricane-caused release.

| Set | Incidents | Facilities | Storm-facility pairs | Storms | Harvey incidents |
| --- | --- | --- | --- | --- | --- |
| facility-linked (county and 2 km rule) | 83 | 58 | 74 | 16 | 35 |
| storm text in the report | 12 | 11 | 12 | 7 | 4 |
| outside Harvey, no NRC candidate in the screen | 7 | 7 | 7 | 5 | 0 |

Intersections over the 127 incidents: facility-linked only 68; facility-linked and no NRC candidate 8; facility-linked and storm text 7; storm text only 5; none of the three 39. The non-Harvey set covers AL022015 (2), AL022024 (2), AL092023, AL102010 and AL182005.

## 4. Cohort and historical validity

`hg_independent_cohort` applies the configured rule (every HURDAT2 system, any status, with a fix within 200 km of Texas, 2004-2024; profile `tx_independent_2004_2024`). It selects the same 32 storms as the blocker-resolution package, with identical start and end dates and 258 storm-days. Its s2 distances agree with the package's spherical check to within 0.001 km and with the package's azimuthal-equidistant distances to within 0.65 km. The nearest storms to the cutoff are at 198.64 and 198.94 km (inside) and 210.58 km (outside), so membership does not depend on the distance method. All 12 legacy storms lie inside the cohort; the 12-storm list stays a regression set only (EV11, EV24).

`hg_cohort_inputs` fixes, per storm, the TRI reporting year (storm year minus 1 from 1 July, otherwise minus 2), the latest census before the storm year, the FRS creation-date rule and the rainfall dates of the storm window. It reproduces the package's 16 TRI years, census vintages and 247 PRISM dates. `hg_temporal_audit` places all 127 TCEQ incidents inside their storm windows (one-day lag), with every linked registry created before the storm start.

Every input is a current provider revision, so results are retrospective reconstructions; availability at storm time cannot be shown (SB19).

Statistical adequacy (SB20, FAIL): the facility-linked set has 83 incidents, but 35 come from Harvey and 16 of the 32 storms have none. The set least exposed to overlap has 7 incidents over 5 storms, where a 95% interval for a proportion near one half spans about 0.20-0.80. A confirmatory recall or paired-comparison claim is not defensible with these outcomes. Descriptive results, storm-clustered intervals and this limitation can be reported; no storm is excluded to improve the numbers.

## 5. Runtime verification

Three Colab runs (R 4.6.2, restored research archive):

1. Commit `4e0f43e`, 2026-12-21 04:12 UTC: 126 tests, 115 pass, 4 fail, 7 skipped. The session disconnected before upload; outcomes come from the console record.
2. Commit `2fabe1b`, run `phase3a_20261221T130801Z`: the files whose results were lost (test-00, 01, 03, 04, 06, 07, 10), with uploads after each file. 94 tests, 84 pass, 3 fail, 7 skipped (the 6 blocked items and StickNet). All 91 Phase 3A inputs were present and checked.
3. Commit `b633e21`, run `phase3a_datum_20261221T142203Z`: test-07 with the PROJ grid service on. The service moves points labelled WGS 84 by 0.71 m (median; maximum 0.84 m) against NAD83; without it the shift is 0 m.

Passed in runs 1 and 2:

- every downloaded snapshot and package member matched the reconciled checksums;
- TIGER/Line counties remove the twelve documented boundary differences (EV10);
- MRDS identity and intake;
- all 22 NRC workbooks and the 3,075-incident national table;
- the official HURDAT2 release selects the same cohort with identical fixes; the releases differ only for 106 storms of 1971-1975;
- the EPA national FRS snapshot keeps at least 99.98% of the research identifiers in every state (8-50 research-only, 129-1,013 new per state);
- wind, integration and QC for the seven Texas storms Phase 3 could not check, so all 12 legacy storms reproduce from their research components;
- NY B1-B6 evidence, B8 regeneration, TX-TCEQ ACR program links and the Texas development benchmark (section 2);
- TRI: the EDGI Zenodo copies (md5 verified) reproduce the research tables and recovery audit exactly in all nine years. The current EPA archives are recorded as a replacement: they carry an FRS identifier on every Texas record (the EDGI copies lack 4-1,298 per year) and re-key some facilities, giving 53-80 research-only and 50-385 EPA-only facilities per year; none of the 592 research-only identifiers occurs in the EPA text. The first run's printed values (105-457) were the sums of both directions.


Environment regressions:

| Regression | Grid service off (run 2) | Grid service on (run 3) |
| --- | --- | --- |
| PRISM rainfall, 12 storms | 99.87-99.94% of facilities exact | 100% exact, Harvey included |
| Population within 1 km, 2010 and 2020 | 2.0-3.3% of facilities differ | exact |
| Population within 1 km, 2000 | exact except one facility | exact with the research WGS 84 label on the SF1 points; the provider NAD83 label differs for 1.7-2.6% |
| Harris County flood zones | 13 of 25,735 facilities differ | all 25,734 identified facilities exact; one research row has no identifier |
| Mecklenburg land cover (NC) | exact | 5 expectations fail |

So the TX research session ran with the PROJ grid service on and the NC session with it off. The TX research also labelled the FRS coordinates and the 2000 SF1 points WGS 84, although both are NAD83 (`LATITUDE83`, `LONGITUDE83`). Together that moved facilities 0.7 m against the NAD83 rainfall grids, block files and flood maps (EV27). Wind fields use latitude and longitude without a transformation and are unaffected.

`study.yml` records the session state per profile (`tx_12_storms.research_session`), and each regression sets it for itself, so the legacy results reproduce exactly. Confirmatory work uses the provider datums instead (`tx_independent_2004_2024.datum`). With every point and layer in NAD83 the grid service has no effect, and the change is deliberate and documented.

The last run also exposed two defects in the test logic, both fixed: the NC land-cover test now sets its own session state, and the NFHL test no longer stops on an empty difference table and counts the research row without an identifier. The fixed test-07 runs as part of the next Colab run.

## 6. Remaining blockers

| Blocker | State | Gate |
| --- | --- | --- |
| TCEQ-NRC overlap rejections (SB15) | FAIL | human review of the 1,408 candidate links, starting with the 53 address-matched ones |
| Confirmatory validation power (SB20) | FAIL | a larger, independently verified outcome set |
| NRC labels, matching metrics, review evidence hashes (SB09, SB10, SB25) | QUARANTINED | two independent human reviews with archived evidence |
| TCEQ facility links and storm attribution (SB13, SB14) | QUARANTINED | review against TCEQ investigation records |
| Research FRS copy (SB07) | QUARANTINED | rebuild grids and registries from the EPA snapshots |
| StickNet, trauma rule (SB26, SB27) | QUARANTINED | unchanged |
| Operational availability (SB19) | BLOCKED | none possible; label results retrospective |

## 7. Phase 4 readiness

Phase 4 is ready to start, within these limits:

- Inputs: every previously blocked regression has run in Colab and either reproduces the research values (NRC, MRDS, counties, TRI from the EDGI copies, PRISM, census, NFHL, wind and integration for all 12 legacy storms) or is a recorded replacement with measured differences (current EPA TRI and FRS files, the official HURDAT2 release).
- Design: Phase 4 builds on the 32-storm cohort under the historical cutoffs and uses provider datums. Results are retrospective reconstructions.
- Thresholds: B8 uses the development-selected 0.92. No rule or threshold is tuned on the held-out 150-case sample.
- Claims: validation stays descriptive. The TCEQ-NRC overlap rejections are contradicted (SB15), the outcome sets are too small for confirmatory claims (SB20), and the NRC and TCEQ labels are algorithmic until independent human review exists (SB09, SB13, SB14).

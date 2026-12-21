# Phase 4 report: historical evidence and scoring

Date: 2026-12-21. Code: commit 9c28aeb (modules 11 and 12) and the follow-up commits with this report. Colab runs: `phase4_20261221T192018Z` (cohort and tests) and `phase4_20261221T225434Z` (corrected Harvey test), R 4.6.2, PROJ grid service off, pinned grids. Paper tables: `tables/phase4/`. Records: `manifests/phase4_verification.csv`, SB38-SB40, SC29-SC32.

All results are retrospective reconstructions from current provider archives. Every registry link and storm attribution behind the historical score L is an algorithmic candidate, and B8 = 0.92 is provisional. Nothing here is a prospective prediction or an empirical validation.

## 1. Modules

| Script | Lines | Capabilities |
| --- | --- | --- |
| `R/11_historical.R` | 124 | candidate evidence (registry rules B1-B6, B8 at a given threshold, storm attribution) rebuilt from NRC and FRS records; rolling chronological eligibility; exposures within the radius; fixed target denominators D; contributions under four weightings; audits |
| `R/12_scoring.R` | 147 | exact environmental scores E = E_num / E_den (consequence and release formulations); historical bounds L = w(D) * q with exact q; priority S = E + beta * L; exact ranking with radix tie-breaks; the ten comparators; cohort scoring and paper tables |

Additions to earlier modules: `hg_frs_date` (04) parses registry creation dates with the two-digit-year pivot; `hg_storm_grid` (09) gains the date rule and `hg_storm_environment` (09) builds one storm's environment from provider inputs.

## 2. Corrected 32-storm cohort

| Quantity | Value |
| --- | --- |
| Storms | 32 (2004-2024, any HURDAT2 system with a fix within 200 km of Texas) |
| Facility-storm rows | 1,008,278, of which 1,008,197 score-ready (81 with incomplete rainfall) |
| Largest storm populations | Beryl 2024: 122,363; Bill 2015: 107,474; Beta 2020: 87,925; Edouard 2008: 81,471 |
| Texas NRC incidents (2004-2025 workbooks) | 613; 428 with a candidate facility (99 unique, 329 ambiguous) |
| Storm attributions | 569 incidents; 526 to one candidate storm, 43 ambiguous |
| Links at B8 0.92 (provisional) | 1,664 over 428 incidents, 1,613 assignment options (0.90: 1,669 over 430, 1,618 options) |
| Storms with historical signal | 24 of 32; 1,445 facility-storm rows with L > 0 |
| Maximum L (original weighting) | 5.5 (Bill 2015); Lee 2011 and Humberto 2007: 5.0 |

`table_cohort_storms.csv` gives each storm's facilities, TRI reporters, vintages, prior exposures, options, contributions and signal. Eight storms have no historical signal: the first storms of the cohort (Ivan, Matthew, Emily, Rita), Dolly 2008, Alex 2010, Cristobal 2020 and Francine 2024 (10 score-ready facilities).

Ranking comparison with the environmental baseline (top 50 and top 500, storms with at least that many facilities; `table_comparator_overlap.csv`):

| Method | Median top-50 overlap | Median top-500 overlap |
| --- | --- | --- |
| HazardGraph (E + L_nom) | 46.5 | 494 |
| Conservative (E + L_min) | 49 | 499 |
| Release formulation | 20.5 | 248 |
| Industrial (TRI, distance) | 16.5 | 171 |
| Wind, rainfall, physical, distance | 0-0.5 | 5-126 |

Weighting sensitivity of the HazardGraph ranking against the original weighting 1/(1+D) (`table_weighting_sensitivity.csv`): median top-50 overlap 50 for 1/D, 46.5 for 1/sqrt(D) and 40.5 for the unweighted count (minimum 3, where L up to 35 outweighs E, which lies between 0 and 1). The 1/sqrt(D) rankings are computed in double precision and marked inexact (SB39).

## 3. 12-storm regression

The original analysis reproduces from the research inputs:

- Rolling historical options: 11,761 options from 1,649 links over 430 incidents, identical to `nrc_rolling_options`; B8 at 0.90 from `b8_all` equals `b8_selected`.
- Exposure denominators for all 535,261 facility-target rows, every contribution flag and value, and every column of `history_audit` for all 12 storms.
- Scores and priorities: W, R, C, P, L_min and L_max identical; E within 1.1e-16 and L_nom within 2.2e-16 of `priority_priority`.
- Historical signal and uncertain facilities equal the research `priority_audit`.

Harvey ranks: of the 88 listed facilities, exact ranks differ from the research ranks for 1 facility (combined), 1 (environmental), 2 (release) and 1 (release with history); industrial ranks are identical. The research ranked floating-point sums, so two facilities with mathematically equal scores could be ordered by rounding noise; module 12 compares exact fractions and breaks true ties by registry identifier. The first test required identical ranks and failed; the corrected test checks that the research ranks follow from the research doubles and that every rank change is a floating-point tie. Run `phase4_20261221T225434Z` confirms both (P4-07, P4-11): the research doubles reproduce all four listed rankings exactly, and across all 74,129 Harvey facilities the exact ranks move 5,128-5,845 facilities, every one inside a tie whose rounded scores differ by at most 1.1e-16 (`harvey_rank_12storm_regression.csv`). About 7-8% of Harvey's research ranks were therefore set by rounding noise rather than the registry-identifier rule.

## 4. Original against corrected results (12 legacy storms)

| Difference | Original analysis | Corrected cohort | Effect |
| --- | --- | --- | --- |
| Facility universe | research FRS copy (quarantined, SB07), registry year on or before the storm year | EPA FRS national file, CREATE_DATE on or before the storm start, NAD83 | 0.4-3.8% fewer scored facilities per storm (e.g. Beryl 124,764 to 122,363) |
| Scored rows | rain_complete | QC score_ready | 81 rows excluded across 32 storms |
| Rainfall window | legacy window (one extra day) | first to last best-track fix | rainfall changes for every facility |
| Historical links | research matching, B8 0.90 | rebuilt from NRC and FRS, B8 0.92 provisional | signal facilities within 2 of the original per storm; maximum L identical |
| Denominators | state-exposure storms since 2004, year rule | cohort storms, date rule | same construction |

Top-50 overlap of the HazardGraph ranking between original and corrected results (`legacy_rank_agreement.csv`): 48-50 for 9 storms, 46 for Harold 2023, 37 for Ivan 2004 and 36 for Imelda 2019. The environmental ranking shows the same pattern, so the differences come from the environment inputs (facility universe, rainfall window and QC), not from the historical score; this run does not separate which input drives each storm.

## 5. Tests

- Build environment: 150 tests, 1,009 expectations, 0 failures, 32 skipped.
- Colab (commit 9c28aeb): 57 tests, 692 expectations, 56 pass, 1 fail (the Harvey rank expectation).
- Colab (commit 05d5994, notebook v3, test-12): 7 tests, 70 expectations, 0 failures with the corrected expectation.
- Inputs: 236 fixtures (md5), 7 PROJ grids (sha256), 16 EDGI TRI archives (md5 equal to Zenodo record 14649149) and all 247 cohort PRISM days. Two inputs were left out by the notebook's input filter and were extracted in the session: three PRISM packages and the Harvey days in `HG_sources_15.zip`. Notebook v3 includes both.

## 6. Remaining blockers

| Blocker | State | Gate |
| --- | --- | --- |
| Historical contributions as verified evidence (SB40) | QUARANTINED | human verification of the links (SB36) |
| Exact ranking under 1/sqrt(D) (SB39) | PENDING | algebraic comparison in 13_certification |
| B8 threshold 0.92 (SB11) | PROVISIONAL | validation against human-verified matches |
| TCEQ-NRC overlap (SB15), validation power (SB20) | FAIL | unchanged |
| Human verification (SB36), operational availability (SB19) | BLOCKED | unchanged |

## 7. Readiness for Phase 5

Phase 5 has not started. Every Phase 4 check passes, so it can start. It inherits candidate-based L (SB40), the provisional B8 threshold and inexact 1/sqrt(D) rankings, which the certification module must compare algebraically.

# Phase 5 report: certification, optimization and validation

Run `phase5_20261222T014815Z` (Colab R 4.6.2, AMADEUS runtime `308b153`), commit `42649d2`, notebook `HazardGraph_Phase5_certification_v2.ipynb`. Aggregate tables are in `tables/phase5/`; facility-level certification stays in the private run folder (`phase5_private/`). Checks are in `manifests/phase5_verification.csv`.

**How to read these results.** Every guarantee below is a mathematical statement about the scoring model: given the environmental scores, the weighting, beta, the B8 = 0.92 registry links and the candidate incident sets, it states the best and worst rank a facility can take over every admissible assignment of incidents to candidate facilities. A guarantee is not evidence that a facility is at environmental risk, that a hurricane caused a release, or that the ranking predicts outcomes. The only outcome evidence available (TCEQ facility links) is an algorithmic candidate set and is reported descriptively, labelled quarantined.

## 1. Modules

| Module | Role |
| --- | --- |
| `13_certification.R` | assignment graph (one row per distinct choice), union-find components, distinct count-vector states, integer keys on a common scale (algebraic comparison under 1/sqrt(D)), conservative and exact rank bounds, guaranteed top-k classes |
| `14_turnover.R` | exact maximum top-k turnover: thresholds an assignment attains as its Kp-th place, DP over components for the minimum overlap of two top sets, witness reconstruction |
| `15_validation.R` | temporal leakage audit, inspection policies (nominal, environmental, certified-first), Wilson recall, exact McNemar, storm-cluster bootstrap |
| `16_solver_verification.R` | independent enumeration of component states, per-component integer program (lpSolve), witness replay by direct ranking, guarantee lemmas |
| `17_sensitivity.R` | Monte Carlo against exact turnover, beta and weighting, null-option missing candidates, ablation, leave-one-incident-out, cohort study driver |

## 2. 12-storm regression (regression set, not confirmatory validation)

| Item | Research | Rebuilt | Outcome |
| --- | --- | --- | --- |
| Assignment graph | 3,587 option rows | identical | pass |
| Components, states, enumeration checks (12 storms) | integer_audit | identical; 535 of 556 components enumerated, 0 disagreements | pass |
| Guaranteed and dependent counts at 50 and 500, integer scale (24 storm-formulations) | integer_audit | identical | pass |
| Rank bounds | integer_cert, 12,532 rows | identical | pass |
| Rank bounds | exact_rank_r, 829 rows | 12 differ, all where exact_rank_r and integer_cert disagree (SB41) | explained |
| Nominal ranks | integer_cert | 76 differ (exact radix tie-breaks against research doubles; P4-11 found such moves only at floating-point ties; not re-examined facility by facility here) | recorded |
| Harvey top-50 turnover, consequence | 17 (bound 17, 33 guaranteed, 22 cutoffs) | 17 (bound 17, 33 guaranteed, 22 cutoffs, 39 pairs); witness replays | pass |
| Harvey top-50 turnover, release | 11 (bound 12, 38 guaranteed, 21 cutoffs) | 11 (bound 12, 38 guaranteed, 21 cutoffs, 231 pairs); witness replays | pass |
| Harvey Monte Carlo maximum | 7 (consequence) | 9 consequence, 7 release (5,000 scenarios; different sampler) | below exact |

## 3. Corrected 32-storm cohort (primary weighting 1/(1+D), beta = 1)

1,008,197 score-ready facility-storm rows, 3,565 contributing options, 850 components and 5,946 states.

| | Consequence | Release |
| --- | --- | --- |
| Top-50 places (sum over storms) | 1,525 | 1,525 |
| Guaranteed in top 50 | 1,259 | 1,306 |
| Assignment-dependent for top 50 | 619 (23 storms) | 465 (22 storms) |
| Top-500 places | 14,722 | 14,722 |
| Guaranteed in top 500 | 14,412 | 14,469 |
| Assignment-dependent for top 500 | 797 | 655 |
| Nominal top-50 facilities with a rank interval | 1,137 | 1,110 |
| Worst rank of a nominal top-50 facility | 35,155 | 4,383 |

**Exact maximum turnover against Monte Carlo (k = 50).** 45 of 64 storm-formulations can change their top 50. Exact maxima sum to 470; the maxima over 2,500 sampled pairs sum to 264 and the sampled medians to 101. Sampling never exceeded the exact value and reached half of it or less in 11 cases; 225 of 1,084 assignment-dependent facilities looked stable in every sample. Largest cases: AL112019 consequence 31 (bound 31, sampled 15), AL032017 consequence 22 (bound 23, sampled 10), AL142021 and AL222020 consequence 19 (sampled 9). Harvey (corrected history): 18 of 50 consequence (bound 18, sampled 8) and 11 release (bound 12, sampled 6). The certified bound min(Kp, |U| − Kp) is attained in 56 of 64 cases.

**Environmental-only against history-adjusted rankings (consequence).** Top-50 overlap 1,398 of 1,525; 127 facilities enter the top 50 through history (157 at top 500). Of the 1,259 guaranteed top-50 facilities, 1,219 are also in the environmental top 50.

**Sensitivity (consequence, guaranteed / dependent at top 50).**

| Variant | Guaranteed | Dependent |
| --- | --- | --- |
| 1/(1+D), beta 1 (primary) | 1,259 | 619 |
| 1/D | 1,228 | 725 |
| 1/sqrt(D) (exact) | 1,041 | 1,379 |
| unweighted | 1,025 | 1,626 |
| beta 1/2 | 1,375 | 316 |
| beta 2 | 1,111 | 1,101 |
| null option for every incident (24 storms with history; 8 have none) | 1,208 | 719 |

Leave-one-incident-out: 114 of 2,679 removals change the nominal top 50, by at most 2 places. Ablation (mean top-50 overlap with the full score when one component is removed): wind 31.1, rainfall 27.0, population 22.6, TRI 15.9. Inspection budgets 10 to 500: the certified-first list equals the nominal list in 179 of 180 storm-budget cells; the exception (AL022010, budget 500) has a guaranteed top-500 facility outside the nominal top 500 (SB42).

The 12-storm cohort gives the same picture (tables `storms12_*`): guaranteed top-50 456 consequence and 471 release of 600 places, exact turnover maxima summing to 264 against sampled maxima of 144.

## 4. Solver correctness and performance

| Check | 12 storms | 32 storms |
| --- | --- | --- |
| Guarantee lemmas (guaranteed within k, places covered, turnover within bound) | 24/24 | 64/64 |
| Integer program against certified bounds | 30/30 | 69/69 |
| Bound witnesses replayed by direct ranking | 200/200 | 405/405 |
| Component states against exhaustive enumeration | 535 of 556 components, 0 disagreements | 818 of 850, 0 disagreements |
| Turnover witnesses replayed | 24/24 | 64/64 |
| 1/sqrt(D) near-tied pairs compared exactly (SB39) | 351,008, none misordered | 641,370, none misordered |
| Largest integer scale | 8.99e10 | 7.50e11 (guard 2^53) |
| Certification time, all variants | 565 s | 826 s |
| Turnover DP, all storms | 77 s, 2,505 threshold pairs | 88 s, 3,424 pairs |
| Study wall time (two cores) | 9.8 min | 14.9 min |

Random instances (local and Colab): exact bounds equal the brute-force extremes for 32 instances under four weightings; DP turnover equals brute force in 20 of 20 cases; integer program and replay agree for every facility of 6 instances.

## 5. Empirical evidence and its limitations

- Leakage: no contributing option is dated on or after its target's start, no option storm ends on or after it, no target-storm option is used, and no corrected-cohort facility is registered after the storm start (2,320 options in 10 storms; 3,565 in 24 storms).
- Descriptive recall against the TCEQ facility-linked set (74 facility-storm positives in the 32-storm cohort, quarantined): top-500 recall 20/74 = 27.0% (Wilson 18.2-38.1%) history-adjusted, 19/74 = 25.7% environmental-only; one discordant facility (exact McNemar p = 1); storm-cluster bootstrap 15.6-45.3%. Top 50: 2 against 0 hits. The 12-storm cohort: 15/62 against 13/62 at top 500.
- These figures do not support a claim that historical adjustment improves detection, that rankings predict releases, or that hurricanes caused them (SC37, SC38): the labels are algorithmic candidates (SB36, SB40), the overlap rejections failed review (SB15) and confirmatory validation is statistically inadequate (SB20).

## 6. Tests

Colab: 14 test blocks in test-13 to test-17, 0 failures (`test_results.csv` in the run folder). Local (R 4.3.3): the same files pass with the five reference-data regressions skipped. The first Colab run (`phase5_20261222T002324Z`) failed two expectations that were mis-specified: exact equality with the superseded exact_rank_r (SB41) and a cutoff count that included thresholds no assignment attains; the exact maxima did not change.

## 7. Remaining blockers

- SB11 PROVISIONAL, SB40 QUARANTINED, SB36 BLOCKED: every guarantee is conditional on these candidate links.
- SB15 and SB20 FAIL: outcome statistics remain descriptive.
- SB39 resolved (PASS). SB41 and SB42 documented (PASS).
- SB43 PENDING: research analyses not rebuilt (decomposed solver benchmark, miss budgets, leave-one-storm-out, facility recurrence, nominal attainability test, TCEQ evidence tables).

## 8. Table index (`tables/phase5/`)

| Topic | Files |
| --- | --- |
| Guaranteed top-50 and top-500, all weightings and beta | `*_certification.csv` |
| Rank uncertainty intervals | `*_rank_intervals.csv` |
| Exact maximum turnover against Monte Carlo | `*_turnover.csv`, `turnover_harvey_regression.csv`, `turnover_bruteforce.csv` |
| Environmental-only against history-adjusted | `*_environment_vs_history.csv` |
| Missing assignments, ablation, leave-one-out | `*_missing_candidates.csv`, `*_ablation.csv`, `*_leave_one_out.csv` |
| Inspection budgets | `*_policies.csv` |
| Solver correctness | `*_lemmas.csv`, `*_solver_ilp.csv`, `*_solver_replay.csv`, `*_solver_states.csv`, `solver_agreement_random.csv`, `component_states_regression.csv`, `certification_12storm_regression.csv` |
| Empirical evidence (quarantined) | `*_recall.csv`, `*_paired.csv`, `*_bootstrap.csv`, `*_leakage.csv`, `study_inputs.csv` |

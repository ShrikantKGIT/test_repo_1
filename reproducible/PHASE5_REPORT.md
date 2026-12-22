# Phase 5 report: certification, optimization and validation

Runs `phase5_20261222T014815Z` (commit `42649d2`, notebook `HazardGraph_Phase5_certification_v2.ipynb`) and, for sections 6 to 9, `phase5b_20261222T025216Z` (commit `43de404`, notebook `HazardGraph_Phase5_supplement.ipynb`), both Colab R 4.6.2 with the AMADEUS runtime `308b153`. Aggregate tables are in `tables/phase5/`; facility-level certification stays in the private run folder (`phase5_private/`). Checks are in `manifests/phase5_verification.csv`.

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
| Nominal ranks | integer_cert | 76 differ, all from exactly equal scores that the research doubles ordered by rounding (section 7) | explained |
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

**Exact maximum turnover against Monte Carlo (k = 50).** The top 50 can change in 23 of 32 storms (consequence) and 22 of 32 (release). Where it can, the median exact maximum is 11 of 50 places (consequence) and 9.5 (release); the largest is 31 (AL112019 consequence, bound 31, sampled 15). Sampling 5,000 scenarios (2,500 pairs) never exceeded the exact value, found less than it in 34 of these 45 storm-formulations and at most half of it in 11; the median ratio of sampled to exact maximum is 0.60 (consequence) and 0.63 (release). 225 of 1,084 assignment-dependent facility-storm pairs looked stable in every sample. Harvey (corrected history): 18 of 50 consequence (bound 18, sampled 8) and 11 release (bound 12, sampled 6). The certified bound min(Kp, |U| - Kp) is attained in 56 of 64 storm-formulations. Per-storm values are in `cohort32_turnover.csv`; sums across storms are not reported because each maximum belongs to a different ranking.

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

The 12-storm cohort gives the same picture (tables `storms12_*`): guaranteed top-50 456 consequence and 471 release of 600 places; sampling found less than the exact turnover maximum in 18 of 20 storm-formulations, with median ratios 0.53 and 0.60.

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

## 6. Tests (main run)

Colab: 14 test blocks in test-13 to test-17, 0 failures (`test_results.csv` in the run folder). Local (R 4.3.3): the same files pass with the five reference-data regressions skipped. The first Colab run (`phase5_20261222T002324Z`) failed two expectations that were mis-specified: exact equality with the superseded exact_rank_r (SB41) and a cutoff count that included thresholds no assignment attains; the exact maxima did not change.

## 7. Supplement: nominal ranks, rank discrepancies and outstanding analyses

**SB42 (nominal rank outside its bounds) is a property of the nominal score, not a computational error.** The nominal score gives each candidate option 1/k of its incident. That is an average over assignments; it is an admissible assignment only when every facility's expected count is an integer and each component's count vector is one of its states (exact test `hg_nominal_attainability`). Rank is not preserved under averaging: two competitors sharing one incident can each pass a facility with half credit, while any real assignment gives the credit to only one. Results: nominal shares are attainable only in storms without historical incidents (2 of 12; 8 of 32). Nominal ranks fall outside the certified bounds for 10 facilities in the 12-storm cohort (AL092007 release, 5 places below the worst rank) and 24 facilities in 4 storms of the 32-storm cohort (15 below the worst rank in AL022010, AL042011 and AL092007; 9 above the best rank in AL092023). Every one of these bounds was recomputed exactly and confirmed by the integer program (34/34) and witness replay (34/34), and for the 6 facilities in storms with at most 10,000 joint states by ranking every joint state. On 40 random instances the exhaustive ranks equal the certified bounds in all 40 and no nominal rank is outside in the 10 instances whose nominal shares are attainable. Consequence: nominal ranks are point summaries; guarantees come only from the bounds (SC40).

**The 76 nominal rank differences from the research (SB45).** The research ranked E + L_nom in double precision with REGISTRY_ID ties; recomputing that from its own priority table reproduces all 12,532 research ranks. Each of the 76 differing facilities is explained by 87 pairs whose scores are exactly equal rationals but whose doubles differ by one unit in the last place (1.1e-16); the research order follows the rounding, the rebuild breaks the tie by REGISTRY_ID. No pair has distinct values that the doubles tie or misorder. The largest shift is 2 ranks.

**Outstanding research analyses (SB43, now rebuilt).**

| Analysis | Result |
| --- | --- |
| Decomposed against monolithic integer programs | equal to each other and to the certified bound in 388 of 388 computations; here the single program took a median 0.20 (12 storms) and 0.24 (32 storms) of the decomposed time because of per-component overhead in R |
| Missing-candidate budgets (0, 1, 2, 5 missing incidents per storm; research conservative bounds, double precision) | 32 storms, consequence: guaranteed top 50 = 1,212, 1,171, 1,141 and 1,085 of 1,525; top 500 = 14,237 to 14,084 of 14,722; the budget is capped at each storm's incident count (14 storms have fewer than 5); comparisons within 1e-9 are counted (SB44) |
| Leave-one-storm-out (quarantined) | 32 storms: top-50 net gain of the history-adjusted ranking over the environmental ranking is 1-2 positives (consequence) and 2-5 (release) in all 16 exclusions; at top 500, 0-1 and 0-2 |
| Facility recurrence | 1,008,197 screened facility-storm rows come from 193,690 facilities, 79.9% screened in more than one storm; the 74 TCEQ facility-linked positives come from 58 facilities, 12 in more than one storm (at most 3) |
| Facility-cluster bootstrap (quarantined) | top-500 recall 27.0% (17.1-36.4%) history-adjusted, 25.7% (15.7-35.0%) environmental-only |
| TCEQ evidence by certification class (quarantined) | of 74 positives (consequence, top 500): 19 guaranteed inside, 6 assignment-dependent, 49 guaranteed outside; Harvey: 3, 4 and 19 of 26; 1 positive enters the top 500 through history and none leaves |
| Nominal attainability | see SB42 above |

**Headline verification.** `headline_findings.csv` recomputes every headline of sections 3 and 5 from the committed tables with its numerator, denominator, unit and aggregation. Two statements of the first version of this report were corrected: turnover sums across storms were replaced by per-storm medians, and sampling is now reported as finding the exact maximum in 11 of 45 storm-formulations instead of always understating it.

## 8. Tests

Supplement run: test-12 to test-17, 27 test blocks, 0 failures, including the 12-storm certification and Harvey turnover regressions and new checks for attainability against exhaustive ranks, monolithic integer programs, miss budgets, leave-one-storm-out, recurrence, outcome evidence, rank discrepancies and the supplement driver.

## 9. Remaining blockers and Phase 6 readiness

- SB11 PROVISIONAL, SB40 QUARANTINED, SB36 BLOCKED: every guarantee is conditional on these candidate links.
- SB15 and SB20 FAIL: outcome statistics remain descriptive.
- SB44 PROVISIONAL: miss-budget bounds are in double precision, as in the research.
- Resolved: SB39, SB41, SB42, SB43, SB45.
- Phase 6 can build the reporting module and the orchestration from `tables/phase5/` and `headline_findings.csv`. It must keep certification statements conditional on the model and present outcome tables as quarantined.

## 10. Table index (`tables/phase5/`)

| Topic | Files |
| --- | --- |
| Guaranteed top-50 and top-500, all weightings and beta | `*_certification.csv` |
| Rank uncertainty intervals | `*_rank_intervals.csv` |
| Exact maximum turnover against Monte Carlo | `*_turnover.csv`, `turnover_harvey_regression.csv`, `turnover_bruteforce.csv` |
| Environmental-only against history-adjusted | `*_environment_vs_history.csv` |
| Missing assignments, ablation, leave-one-out | `*_missing_candidates.csv`, `*_ablation.csv`, `*_leave_one_out.csv` |
| Inspection budgets | `*_policies.csv` |
| Nominal attainability and SB42 | `*_nominal_attainability.csv`, `*_nominal_outside.csv`, `nominal_attainability_random.csv` |
| Rank discrepancies (12 storms) | `storms12_rank_discrepancy.csv`, `storms12_rank_discrepancy_classes.csv` |
| Missing-candidate budgets | `*_miss_budgets.csv` |
| Leave-one-storm-out, recurrence, facility bootstrap, TCEQ evidence | `*_leave_one_storm_out.csv`, `*_recurrence.csv`, `*_recurrence_frequency.csv`, `*_bootstrap_facility.csv`, `*_outcome_evidence.csv` |
| Headline findings | `headline_findings.csv` |
| Solver correctness | `*_solver_benchmark.csv`, `*_lemmas.csv`, `*_solver_ilp.csv`, `*_solver_replay.csv`, `*_solver_states.csv`, `solver_agreement_random.csv`, `component_states_regression.csv`, `certification_12storm_regression.csv` |
| Empirical evidence (quarantined) | `*_recall.csv`, `*_paired.csv`, `*_bootstrap.csv`, `*_leakage.csv`, `study_inputs.csv` |

# HazardGraph research pipeline (targets). Data flow: inputs -> cohort and inventories -> storm environments (one branch per storm) -> NRC history
# -> scoring -> certification, turnover, validation and sensitivity (one branch per storm) -> reporting. Paths come from run.R through environment
# variables; every provider file is a file target, so a changed input rebuilds only what depends on it. The 12 original storms run from the
# research inputs as a regression set; the corrected 32-storm cohort is the primary analysis.
library(targets)
root <- normalizePath(Sys.getenv("HG_ROOT", "."))
for (f in sort(list.files(file.path(root, "R"), "\\.R$", full.names = TRUE))) source(f)
snap <- Sys.getenv("HG_SNAPSHOTS"); fix <- Sys.getenv("HG_FIXTURES"); profile <- Sys.getenv("HG_PROFILE", "tx_independent_2004_2024")
tar_option_set(packages = c("sf", "terra", "readr", "lpSolve", "yaml", "digest"), format = "rds", memory = "transient", garbage_collection = TRUE, error = "stop")
census_map <- c("2000" = "txgeo_uf1.zip", "2010" = "SRC27_tabblock2010_48_pophu.zip", "2020" = "SRC28_tl_2020_48_tabblock20.zip")
rd <- function(p) as.data.frame(readr::read_csv(p, col_types = readr::cols(.default = "c"), progress = FALSE))

# Census blocks of one vintage, kept in memory while consecutive storm branches share it (storms are ordered by vintage)
.hg_blocks <- new.env()
hg_tg_blocks <- function(v, P) {
  if (!identical(.hg_blocks$v, v)) { .hg_blocks$x <- NULL; gc(); cs <- P$profile$census
    .hg_blocks$x <- suppressMessages(hg_census_blocks(file.path(snap, census_map[[as.character(v)]]), as.integer(v), cs$state_totals[[as.character(v)]], cs$sf1_positions, point_crs = P$profile$datum$census_2000_point_epsg))
    .hg_blocks$v <- v }
  .hg_blocks$x
}
hg_tg_environment <- function(sid, cohort, inputs, hurdat, frs, tri, P) {
  s <- cohort[cohort$storm_id == sid, ]; i <- inputs[inputs$storm_id == sid, ]; sc <- P$profile$scoring
  rf <- hg_prism_snapshot(seq(as.Date(s$start_date), as.Date(s$end_date), by = "day"), file.path(snap, "prism"))
  hg_storm_environment(s, hg_storm_track(hurdat, sid), frs, rf, hg_tg_blocks(i$population_vintage, P), tri$REGISTRY_ID[tri$tri_year == i$tri_reporting_year], i$tri_reporting_year,
                       i$population_vintage, P$universal$runtime$wind_model$settings, sc$max_track_distance_km, point_crs = P$profile$datum$facility_point_epsg)
}
hg_tg_cfg <- function(P, ready = P$profile$scoring$ready) c(P$profile$scoring$certification, ready = ready, cores = 1L)
hg_tg_outcomes <- function(oc) lapply(oc$datasets, function(x) data.frame(target_storm = x$storm_id, REGISTRY_ID = x$registry_id, overlap_state = x$overlap_state))
hg_tg_legacy_options <- function(so) { so$contributes <- hg_lgl(so$contributes); so$D <- as.integer(ifelse(so$D %in% c("", "NA"), NA, so$D))
  so$options_k <- as.integer(stats::ave(seq_len(nrow(so)), so$target_storm, so$incident_id, FUN = length)); for (v in c("incident_date", "storm_start", "storm_end")) so[[v]] <- as.Date(so[[v]]); so }
hg_tg_reference <- function(pp, ic) do.call(rbind, lapply(c("consequence", "release"), function(f) { s <- if (f == "consequence") pp$E + pp$L_nom else (pp$W + pp$R + pp$C) / 3 + pp$L_nom
  x <- ic[ic$formulation == f, ]; data.frame(target_storm = pp$target_storm, formulation = f, REGISTRY_ID = pp$REGISTRY_ID, score = s,
    rank_ref = as.integer(x$nominal_rank[match(paste(pp$target_storm, pp$REGISTRY_ID), paste(x$target_storm, x$REGISTRY_ID))])) }))
hg_tg_regression <- function(cert, ia, tp) {   # rebuilt 12-storm certification and Harvey turnover against the research tables
  a <- cert$certification[cert$certification$weighting == "original" & cert$certification$beta == 1, ]; m <- match(paste(ia$target_storm, ia$formulation), paste(a$target_storm, a$formulation))
  r <- data.frame(check = paste("certification counts", ia$target_storm, ia$formulation), observed = paste(a$guaranteed50[m], a$dependent50[m], a$guaranteed500[m], a$dependent500[m]),
                  expected = paste(ia$guaranteed50, ia$dependent50, ia$guaranteed500, ia$dependent500))
  t <- cert$turnover[cert$turnover$target_storm == "AL092017", ]; k <- match(t$formulation, tp$formulation)
  r <- rbind(r, data.frame(check = paste("Harvey exact maximum top-50 turnover", t$formulation), observed = paste(t$exact_maximum, t$certified_upper_bound), expected = paste(tp$exact_maximum_turnover[k], tp$certified_upper_bound[k])))
  r$result <- ifelse(r$observed == r$expected, "pass", "differs"); r
}
hg_tg_inputs <- function(files) data.frame(path = files, bytes = file.size(files), sha256 = hg_sha256(files), stringsAsFactors = FALSE)

list(
  # Configuration and provider inputs (file targets: content hashes decide what reruns)
  tar_target(config_file, file.path(root, "config", "study.yml"), format = "file"),
  tar_target(P, { config_file; hg_config(profile) }),
  tar_target(NR, { config_file; hg_config("nrc_national_2004_2025")$profile }),
  tar_target(hurdat_file, file.path(snap, "hurdat2-1851-2025-092326.txt"), format = "file"),
  tar_target(states_file, file.path(fix, "drive", "cb_2022_us_state_500k.zip"), format = "file"),
  tar_target(frs_file, file.path(snap, "SRC16_national_single.zip"), format = "file"),
  tar_target(census_files, file.path(snap, census_map), format = "file"),
  tar_target(prism_dir, file.path(snap, "prism"), format = "file"),
  tar_target(nrc_files, file.path(snap, "nrc", sprintf("CY%02d.xlsx", seq(NR$years[1], NR$years[2]) %% 100)), format = "file"),
  tar_target(tceq_files, file.path(fix, "p3a", unlist(P$profile$tceq_review_2026_12$files[c("consensus", "overlap")])), format = "file"),
  # Storms, cohort and inventories
  tar_target(hurdat, suppressMessages(hg_hurdat2(hurdat_file))),
  tar_target(states, sf::st_read(paste0("/vsizip/", states_file), quiet = TRUE)),
  tar_target(cohort, { x <- hg_independent_cohort(hurdat, states, P$profile$cohort, P$profile$cohort$borderline_km); stopifnot(nrow(x) == P$profile$cohort$expected$storms); x }),
  tar_target(cohort_inputs, hg_cohort_inputs(cohort, unlist(P$profile$historical$census_vintages), P$profile$historical$tri_cutover)),
  tar_target(catalog, hg_storm_catalog(hurdat, states, unlist(P$profile$scoring$catalog_years))),
  tar_target(periods, hg_storm_periods(catalog$recent)),
  tar_target(frs, hg_frs_inventory(frs_file, "TX")$data),
  tar_target(tri_files, file.path(snap, "zenodo", sprintf("US_%d.zip", sort(unique(cohort_inputs$tri_reporting_year)))), format = "file"),
  tar_target(tri, { ty <- sort(unique(cohort_inputs$tri_reporting_year))
    hg_tri_history(do.call(rbind, lapply(seq_along(ty), function(i) suppressMessages(hg_tri_history_records(tri_files[i], ty[i], "TX")))), ty)$data }),
  tar_target(input_checks, hg_tg_inputs(c(hurdat_file, states_file, frs_file, census_files, tri_files, nrc_files, tceq_files))),
  # Storm environments: one branch per cohort storm, ordered by census vintage
  tar_target(storm_ids, cohort_inputs$storm_id[order(cohort_inputs$population_vintage, cohort_inputs$storm_id)]),
  tar_target(environment, { census_files; prism_dir; hg_tg_environment(storm_ids, cohort, cohort_inputs, hurdat, frs, tri, P) }, pattern = map(storm_ids), iteration = "list"),
  tar_target(env, { x <- do.call(rbind, lapply(environment, `[[`, "data")); rownames(x) <- NULL; x }),
  tar_target(env_qc, do.call(rbind, Map(function(e, s) cbind(target_storm = s, e$summary), environment, storm_ids))),
  # NRC incidents (one branch per year), registry links, storm attribution and historical evidence
  tar_target(nrc_year_values, seq(NR$years[1], NR$years[2])),
  tar_target(nrc_years, suppressMessages(hg_nrc_year(nrc_files, nrc_year_values, NR$nrc)), pattern = map(nrc_files, nrc_year_values), iteration = "list"),
  tar_target(nrc_tx, { nat <- hg_nrc_national(nrc_years, NR$nrc$update_pattern)$incidents; nat[nat$LOCATION_STATE %in% "TX" & !nat$national_duplicate, ] }),
  tar_target(state_exposure, hg_state_exposure(catalog$recent[catalog$recent$storm_id %in% catalog$study$storm_id, ], states, NR$attribution$state_proximity_km)),
  tar_target(history_candidates, { sc <- P$profile$scoring; hg_history_candidates(nrc_tx, frs, NR$matching, sc$b8_threshold, catalog$study, catalog$recent, state_exposure, NR$attribution, unlist(sc$attribution_period), sc$b8_floor) }),
  tar_target(history, { sc <- P$profile$scoring; ready <- env[env$score_ready, ]
    grid <- unique(data.frame(REGISTRY_ID = env$REGISTRY_ID, lat = as.numeric(env$glat), lon = as.numeric(env$glon), registry_date = env$registry_date)); grid$registry_year <- as.integer(format(grid$registry_date, "%Y"))
    hg_history(history_candidates$options, periods, cohort$storm_id, data.frame(REGISTRY_ID = ready$REGISTRY_ID, target_storm = ready$storm_id), grid, catalog$recent, cohort$storm_id,
               sc$exposure_radius_km, sc$primary_weighting, sc$exposure_rule) }),
  # Scores and Phase 4 tables
  tar_target(scored, { sc <- P$profile$scoring; hg_score_cohort(env, history, unlist(sc$weightings), sc$beta, sc$ready) }),
  tar_target(score_tables, { sc <- P$profile$scoring; es <- data.frame(target_storm = env_qc$target_storm, name = cohort$name[match(env_qc$target_storm, cohort$storm_id)], start_date = cohort$start_date[match(env_qc$target_storm, cohort$storm_id)],
      env_facilities = env_qc$facilities, score_ready = env_qc$score_ready, tri_matched = env_qc$tri_matched, tri_year = cohort_inputs$tri_reporting_year[match(env_qc$target_storm, cohort_inputs$storm_id)],
      census_year = cohort_inputs$population_vintage[match(env_qc$target_storm, cohort_inputs$storm_id)])
    hg_score_tables(scored, es, history$audit, sc$primary_weighting, unlist(sc$budgets)) }),
  # Certification, turnover, validation and sensitivity: one branch per storm, then cohort-level outcomes
  tar_target(outcomes, hg_tg_outcomes(suppressMessages({ tr <- P$profile$tceq_review_2026_12; hg_tceq_outcomes(rd(tceq_files[1]), rd(tceq_files[2]), tr$outcome_rules$harvey, tr$outcome_rules$max_site_km, tr$outcome_rules$address_similarity, tr$outcome_rules$max_days_apart) }))),
  tar_target(cert_storm, hg_certification_study(environment$data, history$contributions[history$contributions$target_storm == storm_ids, ], hg_tg_cfg(P)), pattern = map(storm_ids, environment), iteration = "list"),
  tar_target(cert, hg_study_outcomes(hg_combine(cert_storm), hg_tg_cfg(P), history$contributions, env, periods, unique(outcomes$facility_linked[c("target_storm", "REGISTRY_ID")]))),
  tar_target(supp_storm, hg_certification_supplement(environment$data, history$contributions[history$contributions$target_storm == storm_ids, ], hg_tg_cfg(P), history$denominators), pattern = map(storm_ids, environment), iteration = "list"),
  tar_target(supp, { x <- hg_combine(supp_storm); x$facility <- cert$facility; hg_supplement_outcomes(x, hg_tg_cfg(P), outcomes) }),
  tar_target(headlines, hg_study_headlines(cert, "cohort32")),
  # Regression set: the 12 original storms from the research inputs, compared with the research certification and turnover
  tar_target(legacy_files, file.path(fix, "refs", paste0(c("processed__environment__environment_all_storms", "processed__historical_evidence__history_scoring_options", "processed__historical_evidence__priority_priority",
                                                            "processed__historical_evidence__integer_cert", "processed__historical_evidence__integer_audit", "processed__historical_evidence__final_turnover_probability"), ".csv")), format = "file"),
  tar_target(legacy_env, rd(legacy_files[1])),
  tar_target(legacy_options, hg_tg_legacy_options(rd(legacy_files[2]))),
  tar_target(legacy_priority, { x <- rd(legacy_files[3]); for (v in c("E", "W", "R", "C", "L_nom", "D")) x[[v]] <- as.numeric(x[[v]]); x }),
  tar_target(legacy_storms, sort(unique(legacy_env$storm_id))),
  tar_target(legacy_cert_storm, hg_certification_study(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_options[legacy_options$target_storm == legacy_storms, ], hg_tg_cfg(P, "rain_complete")), pattern = map(legacy_storms), iteration = "list"),
  tar_target(legacy_cert, hg_study_outcomes(hg_combine(legacy_cert_storm), hg_tg_cfg(P, "rain_complete"), legacy_options, legacy_env, periods, unique(outcomes$facility_linked[c("target_storm", "REGISTRY_ID")]))),
  tar_target(legacy_supp_storm, hg_certification_supplement(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_options[legacy_options$target_storm == legacy_storms, ], hg_tg_cfg(P, "rain_complete"),
                                                            legacy_priority[legacy_priority$target_storm == legacy_storms, c("target_storm", "REGISTRY_ID", "D")], NULL,
                                                            hg_tg_reference(legacy_priority[legacy_priority$target_storm == legacy_storms, ], rd(legacy_files[4]))), pattern = map(legacy_storms), iteration = "list"),
  tar_target(legacy_supp, { x <- hg_combine(legacy_supp_storm); x$facility <- legacy_cert$facility; hg_supplement_outcomes(x, hg_tg_cfg(P, "rain_complete"), outcomes) }),
  tar_target(legacy_headlines, hg_study_headlines(legacy_cert, "storms12")),
  tar_target(regression, hg_tg_regression(legacy_cert, rd(legacy_files[5]), rd(legacy_files[6]))),
  # Reporting: tables, figures, bibliography, claims register, limitations and QA
  tar_target(report_tables, { w <- function(n, x) hg_table(n, x)
    c(w("cohort_storms", hg_tab_cohort(cohort, cohort_inputs, env_qc)), w("data_sources", hg_tab_sources(root, input_checks)), w("methodology", hg_tab_methods(P)),
      w("cohort_score_summary", score_tables$storms), w("comparator_overlap", score_tables$comparators), w("weighting_sensitivity", score_tables$weighting),
      w("history_audit", history$audit), w("history_candidates_summary", data.frame(tx_incidents = nrow(nrc_tx), with_candidates = sum(history_candidates$matching$final_n > 0),
        option_incidents = length(unique(history_candidates$options$incident_id)), options = nrow(history_candidates$options), b8_threshold = P$profile$scoring$b8_threshold, b8_state = "provisional (SB11)")),
      unlist(lapply(setdiff(names(cert), "facility"), function(n) w(paste0("cohort32_", n), cert[[n]]))), unlist(lapply(setdiff(names(supp), c("nominal_outside", "rank_discrepancy_pairs")), function(n) w(paste0("cohort32_", n), supp[[n]]))),
      if (!is.null(supp$nominal_outside)) w("cohort32_nominal_outside", transform(supp$nominal_outside, facility_position = NULL)),
      unlist(lapply(setdiff(names(legacy_cert), "facility"), function(n) w(paste0("storms12_", n), legacy_cert[[n]]))),
      unlist(lapply(setdiff(names(legacy_supp), c("nominal_outside", "rank_discrepancy_pairs")), function(n) w(paste0("storms12_", n), legacy_supp[[n]]))),
      w("solver_verification", rbind(cbind(cohort = "cohort32", hg_tab_solver(cert)), cbind(cohort = "storms12", hg_tab_solver(legacy_cert)))),
      w("headline_findings", rbind(headlines, legacy_headlines)), w("regression_12storm", regression)) }, format = "file"),
  tar_target(report_figures, c(hg_figure("certification_top50", hg_fig_certification(cert$certification)), hg_figure("turnover_exact_vs_monte_carlo", hg_fig_turnover(cert$turnover), height = 9),
                               hg_figure("sensitivity_weighting_beta", hg_fig_sensitivity(cert$certification))), format = "file"),
  tar_target(claims_register, hg_table("claims_to_evidence", hg_claims_register(rbind(headlines, legacy_headlines), P)), format = "file"),
  tar_target(bibliography, { report_tables; b <- hg_bibliography_report(root, c("amadeus", "digest", "geosphere", "jsonlite", "lpSolve", "prism", "RANN", "readr", "readxl", "sf", "stormwindmodel", "stringdist", "targets", "terra", "testthat", "yaml"))
    file.path(hg_report_dir(), c("bibliography.bib", "bibliography.csv")) }, format = "file"),
  tar_target(limitations, hg_limitations_report(root), format = "file"),
  tar_target(qa_report, { m <- function(f) utils::read.csv(file.path(root, "manifests", f), colClasses = "character")
    hg_qa_report(list(run = Sys.getenv("HG_RUN_ID"), commit = Sys.getenv("HG_COMMIT"), profile = profile, progress = tryCatch(tar_progress(), error = function(e) NULL), verification = stats::setNames(lapply(sprintf("phase%s_verification.csv", c("2", "3", "3a", "4", "5")), m), paste0("phase", c("2", "3", "3a", "4", "5"))),
                      blockers = m("scientific_blocker_status.csv"), claims = m("supportable_claims.csv"), inputs = transform(input_checks, check = "hashed"), regression = regression)) }, format = "file"),
  tar_target(report_manifest, hg_table("report_manifest", hg_report_manifest(c(report_tables, report_figures, claims_register, bibliography, limitations, qa_report)), dir = hg_report_dir()), format = "file")
)

# HazardGraph research pipeline (targets), two modes selected by HG_MODE.
# full:  inputs -> cohort and inventories -> storm environments (one branch per storm) -> NRC history -> scoring -> certification, turnover,
#        validation and sensitivity (one branch per storm) -> reporting, plus a versioned history release. The profile (HG_PROFILE) sets the state;
#        Texas adds the quarantined TCEQ outcome tables and the 12-storm regression set from the research inputs.
# delta: loads a history release (HG_RELEASE_FILE) and recomputes only what new inputs touch: the storms named in HG_DELTA_STORMS (new or revised
#        rainfall or track) and every storm whose historical evidence changes when records are corrected or removed (HG_DELTA_OPTIONS).
#        A new NRC, FRS or census snapshot changes every storm's history and needs a new release from full mode.
library(targets)
root <- normalizePath(Sys.getenv("HG_ROOT", "."))
for (f in sort(list.files(file.path(root, "R"), "\\.R$", full.names = TRUE))) source(f)
snap <- Sys.getenv("HG_SNAPSHOTS"); fix <- Sys.getenv("HG_FIXTURES"); profile <- Sys.getenv("HG_PROFILE", "tx_independent_2004_2024"); mode <- Sys.getenv("HG_MODE", "full")
P0 <- hg_config(profile); state <- P0$profile$state_abbr; label <- P0$profile$report_label; tx <- !is.null(P0$profile$tceq_review_2026_12)
tar_option_set(packages = c("sf", "terra", "readr", "lpSolve", "yaml", "digest"), format = "rds", memory = "transient", garbage_collection = TRUE, error = "stop")
rd <- function(p) as.data.frame(readr::read_csv(p, col_types = readr::cols(.default = "c"), progress = FALSE))

# Census blocks of one vintage, kept in memory while consecutive storm branches share it (storms are ordered by vintage)
.hg_blocks <- new.env()
hg_tg_blocks <- function(v, P) {
  if (!identical(.hg_blocks$v, v)) { .hg_blocks$x <- NULL; gc(); cs <- P$profile$census
    .hg_blocks$x <- suppressMessages(hg_census_blocks(file.path(snap, P$profile$census$files[[as.character(v)]]), as.integer(v), cs$state_totals[[as.character(v)]], cs$sf1_positions, point_crs = P$profile$datum$census_2000_point_epsg))
    .hg_blocks$v <- v }
  .hg_blocks$x
}
hg_tg_environment <- function(sid, cohort, inputs, hurdat, frs, tri, P) {
  cp <- getOption("hg.checkpoint"); if (is.function(cp)) cp()   # the runner saves finished branches to Drive during long stages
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
hg_tg_positives <- function(outcomes) if (is.null(outcomes)) NULL else unique(outcomes$facility_linked[c("target_storm", "REGISTRY_ID")])
hg_tg_grid <- function(env) { g <- unique(data.frame(REGISTRY_ID = env$REGISTRY_ID, lat = as.numeric(env$glat), lon = as.numeric(env$glon), registry_date = env$registry_date)); g$registry_year <- as.integer(format(g$registry_date, "%Y")); g }
hg_tg_history <- function(options, periods, cohort, env, catalog, P) { sc <- P$profile$scoring; ready <- env[env$score_ready, ]
  hg_history(options, periods, cohort$storm_id, data.frame(REGISTRY_ID = ready$REGISTRY_ID, target_storm = ready$storm_id), hg_tg_grid(env), catalog$recent, cohort$storm_id, sc$exposure_radius_km, sc$primary_weighting, sc$exposure_rule) }
hg_tg_env <- function(environment) { x <- do.call(rbind, lapply(environment, `[[`, "data")); rownames(x) <- NULL; x }
hg_tg_key <- function(co) { k <- intersect(c("incident_id", "REGISTRY_ID", "storm_id", "D", "contributes", "options_k", "contribution"), names(co))
  vapply(split(co[k], factor(co$target_storm)), function(x) { x <- x[do.call(order, x[c("incident_id", "REGISTRY_ID")]), ]; digest::digest(lapply(x, as.vector)) }, "") }
# Storms whose historical evidence differs between two contribution tables (the storms a corrected or removed record touches)
hg_tg_affected <- function(old, new, storms) { a <- hg_tg_key(old); b <- hg_tg_key(new); s <- union(names(a), names(b)); s <- s[is.na(a[s]) | is.na(b[s]) | a[s] != b[s]]; intersect(storms, s) }
# Release: every input and intermediate a delta run needs, with checksums; facility-level, so it stays in the private Drive folder
hg_tg_release <- function(x, label, inputs) { f <- Sys.getenv("HG_DELTA_OPTIONS")
  v <- paste0(label, if (is.null(x$parent)) "_full_" else "_delta_", substr(digest::digest(list(sort(inputs$sha256), Sys.getenv("HG_COMMIT"), x$parent, Sys.getenv("HG_DELTA_STORMS"), if (nzchar(f)) digest::digest(file = f))), 1, 10))
  x$meta <- list(version = v, profile = Sys.getenv("HG_PROFILE"), commit = Sys.getenv("HG_COMMIT"), created_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"), inputs = inputs)
  d <- Sys.getenv("HG_RELEASE_DIR", file.path(Sys.getenv("HG_REPORTS", "reports"), "..", "release")); dir.create(d, recursive = TRUE, showWarnings = FALSE); p <- file.path(d, paste0("hg_release_", v, ".rds")); saveRDS(x, p)
  m <- data.frame(object = names(x), rows = vapply(x, function(o) if (is.data.frame(o)) nrow(o) else length(o), 0), sha256 = vapply(x, digest::digest, "", algo = "sha256"))
  utils::write.csv(m, file.path(d, paste0("hg_release_", v, "_manifest.csv")), row.names = FALSE); c(p, file.path(d, paste0("hg_release_", v, "_manifest.csv"))) }
# Delta equals full: (1) the latest storm's evidence computed alone equals its evidence in the full run, and its certification is identical;
# (2) removing the latest contributing incident changes the evidence of later storms only and leaves every other storm identical, so their
# certifications (deterministic functions of identical inputs) need no recomputation. The end-to-end delta run is compared with the full run in N2.
hg_tg_delta_check <- function(history, history_candidates, periods, cohort, env, catalog, environment, cert_storm, storm_ids, P) {
  L <- cohort$storm_id[which.max(as.Date(cohort$start_date))]; i <- match(L, storm_ids); co <- history$contributions
  h1 <- hg_tg_history(history_candidates$options, periods, cohort, env, catalog, P)$contributions
  a1 <- !length(hg_tg_affected(co[co$target_storm == L, ], h1[h1$target_storm == L, ], L))
  c1 <- hg_certification_study(environment[[i]]$data, h1[h1$target_storm == L, ], hg_tg_cfg(P)); nt <- function(x) x[!grepl("seconds", names(x))]   # timings differ between runs
  a2 <- identical(nt(c1$certification), nt(cert_storm[[i]]$certification)) && identical(nt(c1$turnover), nt(cert_storm[[i]]$turnover))
  x <- co[co$contributes, ]; inc <- x$incident_id[which.max(as.Date(x$incident_date))]; op <- history_candidates$options[history_candidates$options$incident_id != inc, ]
  h2 <- hg_tg_history(op, periods, cohort, env, catalog, P)$contributions; af <- hg_tg_affected(co, h2, cohort$storm_id)
  later <- cohort$storm_id[as.Date(cohort$start_date) > max(as.Date(x$incident_date[x$incident_id == inc]))]
  data.frame(check = c("latest storm evidence computed alone equals the full run", "latest storm certification and turnover recomputed by the delta path equal the full run",
                       "a removed record changes later storms only", "storms the removed record does not touch keep identical evidence"),
             passed = c(a1, a2, length(af) > 0 && all(af %in% later), !length(hg_tg_affected(co[!co$target_storm %in% af, ], h2[!h2$target_storm %in% af, ], cohort$storm_id))),
             detail = c(L, L, paste("removed incident", inc, "; changed:", paste(af, collapse = " ")), paste(length(setdiff(cohort$storm_id, af)), "storms unchanged")))
}


cfg_targets <- list(
  tar_target(config_file, file.path(root, "config", "study.yml"), format = "file"),
  tar_target(P, { config_file; hg_config(profile) }),
  tar_target(hurdat_file, Sys.getenv("HG_HURDAT", file.path(snap, "hurdat2-1851-2025-092326.txt")), format = "file"),
  tar_target(states_file, file.path(fix, "drive", "cb_2022_us_state_500k.zip"), format = "file"),
  tar_target(census_files, file.path(snap, unlist(P0$profile$census$files)), format = "file"),
  tar_target(prism_dir, file.path(snap, "prism"), format = "file"),
  tar_target(hurdat, suppressMessages(hg_hurdat2(hurdat_file))),
  tar_target(states, sf::st_read(paste0("/vsizip/", states_file), quiet = TRUE)))

tceq_targets <- if (tx) list(
  tar_target(tceq_files, file.path(fix, "p3a", unlist(P0$profile$tceq_review_2026_12$files[c("consensus", "overlap")])), format = "file"),
  tar_target(outcomes, hg_tg_outcomes(suppressMessages({ tr <- P$profile$tceq_review_2026_12; hg_tceq_outcomes(rd(tceq_files[1]), rd(tceq_files[2]), tr$outcome_rules$harvey, tr$outcome_rules$max_site_km, tr$outcome_rules$address_similarity, tr$outcome_rules$max_days_apart) })))) else
  list(tar_target(outcomes, NULL))

full_targets <- list(
  tar_target(NR, { config_file; hg_config("nrc_national_2004_2025")$profile }),
  tar_target(frs_file, file.path(snap, "SRC16_national_single.zip"), format = "file"),
  tar_target(nrc_files, file.path(snap, "nrc", sprintf("CY%02d.xlsx", nrc_year_values %% 100)), pattern = map(nrc_year_values), format = "file"),   # one file branch per NRC year
  tar_target(cohort, { x <- hg_independent_cohort(hurdat, states, P$profile$cohort, P$profile$cohort$borderline_km); stopifnot(is.null(P$profile$cohort$expected$storms) || nrow(x) == P$profile$cohort$expected$storms); x }),
  tar_target(cohort_inputs, hg_cohort_inputs(cohort, unlist(P$profile$historical$census_vintages), P$profile$historical$tri_cutover)),
  tar_target(catalog, hg_storm_catalog(hurdat, states, unlist(P$profile$scoring$catalog_years))),
  tar_target(periods, hg_storm_periods(catalog$recent)),
  tar_target(frs, hg_frs_inventory(frs_file, state)$data),
  tar_target(tri_files, file.path(snap, "zenodo", sprintf("US_%d.zip", sort(unique(cohort_inputs$tri_reporting_year)))), format = "file"),
  tar_target(tri, { ty <- sort(unique(cohort_inputs$tri_reporting_year)); hg_tri_history(do.call(rbind, lapply(seq_along(ty), function(i) suppressMessages(hg_tri_history_records(tri_files[i], ty[i], state)))), ty)$data }),
  tar_target(input_checks, hg_tg_inputs(c(hurdat_file, states_file, frs_file, census_files, tri_files, nrc_files))),
  # Storm environments: one branch per cohort storm, ordered by census vintage
  tar_target(storm_ids, cohort_inputs$storm_id[order(cohort_inputs$population_vintage, cohort_inputs$storm_id)]),
  tar_target(environment, { census_files; prism_dir; hg_tg_environment(storm_ids, cohort, cohort_inputs, hurdat, frs, tri, P) }, pattern = map(storm_ids), iteration = "list"),
  tar_target(env, hg_tg_env(environment)),
  tar_target(env_qc, do.call(rbind, Map(function(e, s) cbind(target_storm = s, e$summary), environment, storm_ids))),
  # NRC incidents (one branch per year), registry links, storm attribution and historical evidence
  tar_target(nrc_year_values, seq(NR$years[1], NR$years[2])),
  tar_target(nrc_years, suppressMessages(hg_nrc_year(nrc_files, nrc_year_values, NR$nrc)), pattern = map(nrc_files, nrc_year_values), iteration = "list"),
  tar_target(nrc_state, { nat <- hg_nrc_national(nrc_years, NR$nrc$update_pattern)$incidents; nat[nat$LOCATION_STATE %in% state & !nat$national_duplicate, ] }),
  tar_target(state_exposure, hg_state_exposure(catalog$recent[catalog$recent$storm_id %in% catalog$study$storm_id, ], states, NR$attribution$state_proximity_km)),
  tar_target(history_candidates, { sc <- P$profile$scoring; hg_history_candidates(nrc_state, frs, NR$matching, sc$b8_threshold, catalog$study, catalog$recent, state_exposure, NR$attribution, unlist(sc$attribution_period), sc$b8_floor) }),
  tar_target(history, hg_tg_history(history_candidates$options, periods, cohort, env, catalog, P)),
  tar_target(scored, { sc <- P$profile$scoring; hg_score_cohort(env, history, unlist(sc$weightings), sc$beta, sc$ready) }),
  tar_target(score_tables, { sc <- P$profile$scoring; m <- match(env_qc$target_storm, cohort$storm_id); n <- match(env_qc$target_storm, cohort_inputs$storm_id)
    hg_score_tables(scored, data.frame(target_storm = env_qc$target_storm, name = cohort$name[m], start_date = cohort$start_date[m], env_facilities = env_qc$facilities, score_ready = env_qc$score_ready,
      tri_matched = env_qc$tri_matched, tri_year = cohort_inputs$tri_reporting_year[n], census_year = cohort_inputs$population_vintage[n]), history$audit, sc$primary_weighting, unlist(sc$budgets)) }),
  # Certification, turnover, validation and sensitivity: one branch per storm, then cohort-level outcomes
  tar_target(cert_storm, hg_certification_study(environment$data, history$contributions[history$contributions$target_storm == storm_ids, ], hg_tg_cfg(P)), pattern = map(storm_ids, environment), iteration = "list"),
  tar_target(cert, hg_study_outcomes(hg_combine(cert_storm), hg_tg_cfg(P), history$contributions, env, periods, hg_tg_positives(outcomes))),
  tar_target(supp_storm, hg_certification_supplement(environment$data, history$contributions[history$contributions$target_storm == storm_ids, ], hg_tg_cfg(P), history$denominators), pattern = map(storm_ids, environment), iteration = "list"),
  tar_target(supp, { x <- hg_combine(supp_storm); x$facility <- cert$facility; hg_supplement_outcomes(x, hg_tg_cfg(P), outcomes) }),
  tar_target(headlines, hg_study_headlines(cert, label)),
  tar_target(delta_check, hg_tg_delta_check(history, history_candidates, periods, cohort, env, catalog, environment, cert_storm, storm_ids, P)),
  tar_target(release, hg_tg_release(list(cohort = cohort, cohort_inputs = cohort_inputs, catalog = catalog, periods = periods, frs = frs, tri = tri, nrc_state = nrc_state, history_candidates = history_candidates,
    history = history, environment = stats::setNames(environment, storm_ids), cert_storm = stats::setNames(cert_storm, storm_ids), supp_storm = stats::setNames(supp_storm, storm_ids)), label, input_checks), format = "file"))

legacy_targets <- if (tx) list(   # regression set: the 12 original storms from the research inputs, compared with the research certification and turnover
  tar_target(legacy_files, file.path(fix, "refs", paste0(c("processed__environment__environment_all_storms", "processed__historical_evidence__history_scoring_options", "processed__historical_evidence__priority_priority",
                                                            "processed__historical_evidence__integer_cert", "processed__historical_evidence__integer_audit", "processed__historical_evidence__final_turnover_probability"), ".csv")), format = "file"),
  tar_target(legacy_env, rd(legacy_files[1])),
  tar_target(legacy_options, hg_tg_legacy_options(rd(legacy_files[2]))),
  tar_target(legacy_priority, { x <- rd(legacy_files[3]); for (v in c("E", "W", "R", "C", "L_nom", "D")) x[[v]] <- as.numeric(x[[v]]); x }),
  tar_target(legacy_storms, sort(unique(legacy_env$storm_id))),
  tar_target(legacy_cert_storm, hg_certification_study(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_options[legacy_options$target_storm == legacy_storms, ], hg_tg_cfg(P, "rain_complete")), pattern = map(legacy_storms), iteration = "list"),
  tar_target(legacy_cert, hg_study_outcomes(hg_combine(legacy_cert_storm), hg_tg_cfg(P, "rain_complete"), legacy_options, legacy_env, periods, hg_tg_positives(outcomes))),
  tar_target(legacy_supp_storm, hg_certification_supplement(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_options[legacy_options$target_storm == legacy_storms, ], hg_tg_cfg(P, "rain_complete"),
                                                            legacy_priority[legacy_priority$target_storm == legacy_storms, c("target_storm", "REGISTRY_ID", "D")], NULL,
                                                            hg_tg_reference(legacy_priority[legacy_priority$target_storm == legacy_storms, ], rd(legacy_files[4]))), pattern = map(legacy_storms), iteration = "list"),
  tar_target(legacy_supp, { x <- hg_combine(legacy_supp_storm); x$facility <- legacy_cert$facility; hg_supplement_outcomes(x, hg_tg_cfg(P, "rain_complete"), outcomes) }),
  tar_target(legacy_headlines, hg_study_headlines(legacy_cert, "storms12")),
  tar_target(regression, hg_tg_regression(legacy_cert, rd(legacy_files[5]), rd(legacy_files[6])))) else
  list(tar_target(legacy_cert, NULL), tar_target(legacy_supp, NULL), tar_target(legacy_headlines, NULL), tar_target(regression, NULL))

delta_targets <- list(   # the release replaces the inventories, NRC history and unchanged storms; only affected storms are recomputed
  tar_target(release_file, Sys.getenv("HG_RELEASE_FILE"), format = "file"),
  tar_target(base, readRDS(release_file)),
  tar_target(delta_ids, { x <- strsplit(Sys.getenv("HG_DELTA_STORMS"), ",")[[1]]; x[nzchar(x)] }),
  tar_target(options_override, { f <- Sys.getenv("HG_DELTA_OPTIONS"); if (nzchar(f)) readRDS(f) else NULL }),
  tar_target(catalog, { y <- unlist(P$profile$scoring$catalog_years); y[2] <- max(c(y[2], as.integer(substr(delta_ids, 5, 8)))); hg_storm_catalog(hurdat, states, y) }),
  tar_target(cohort, { r <- P$profile$cohort; r$years[2] <- max(c(r$years[2], as.integer(substr(delta_ids, 5, 8)))); x <- hg_independent_cohort(hurdat, states, r, r$borderline_km)
    if (length(miss <- setdiff(delta_ids, x$storm_id))) stop("Storms outside the frozen cohort rule: ", paste(miss, collapse = ", "))
    rbind(base$cohort[!base$cohort$storm_id %in% delta_ids, ], x[x$storm_id %in% delta_ids, names(base$cohort)]) }),
  tar_target(cohort_inputs, { x <- hg_cohort_inputs(cohort, unlist(P$profile$historical$census_vintages), P$profile$historical$tri_cutover)
    if (length(ny <- setdiff(x$tri_reporting_year[x$storm_id %in% delta_ids], unique(base$tri$tri_year)))) stop("TRI year(s) ", paste(ny, collapse = ", "), " are not in the release; build a new release in full mode"); x }),
  tar_target(periods, hg_storm_periods(catalog$recent)),
  tar_target(environment_delta, { census_files; prism_dir; hg_tg_environment(delta_ids, cohort, cohort_inputs, hurdat, base$frs, base$tri, P) }, pattern = map(delta_ids), iteration = "list"),
  tar_target(environment, { e <- base$environment[setdiff(names(base$environment), delta_ids)]; e[delta_ids] <- environment_delta; e[cohort$storm_id] }),
  tar_target(env, hg_tg_env(environment)),
  tar_target(history_candidates, if (is.null(options_override)) base$history_candidates else utils::modifyList(base$history_candidates, list(options = options_override))),
  tar_target(history, hg_tg_history(history_candidates$options, periods, cohort, env, catalog, P)),
  tar_target(affected, union(delta_ids, hg_tg_affected(base$history$contributions, history$contributions, cohort$storm_id))),
  tar_target(affected_env, environment[affected], iteration = "list"),
  tar_target(cert_delta, hg_certification_study(affected_env$data, history$contributions[history$contributions$target_storm == affected, ], hg_tg_cfg(P)), pattern = map(affected, affected_env), iteration = "list"),
  tar_target(supp_delta, hg_certification_supplement(affected_env$data, history$contributions[history$contributions$target_storm == affected, ], hg_tg_cfg(P), history$denominators), pattern = map(affected, affected_env), iteration = "list"),
  tar_target(cert_storm, { x <- base$cert_storm; x[affected] <- cert_delta; x[cohort$storm_id] }),
  tar_target(supp_storm, { x <- base$supp_storm; x[affected] <- supp_delta; x[cohort$storm_id] }),
  tar_target(cert, hg_study_outcomes(hg_combine(cert_storm), hg_tg_cfg(P), history$contributions, env, periods, hg_tg_positives(outcomes))),
  tar_target(supp, { x <- hg_combine(supp_storm); x$facility <- cert$facility; hg_supplement_outcomes(x, hg_tg_cfg(P), outcomes) }),
  tar_target(headlines, hg_study_headlines(cert, label)),
  tar_target(delta_report, hg_table("delta_storms", data.frame(storm = affected, reason = ifelse(affected %in% delta_ids, "new or revised storm inputs", "historical evidence changed"),
    base_release = base$meta$version))),
  tar_target(release, hg_tg_release(list(cohort = cohort, cohort_inputs = cohort_inputs, catalog = catalog, periods = periods, frs = base$frs, tri = base$tri, nrc_state = base$nrc_state, history_candidates = history_candidates,
    history = history, environment = environment, cert_storm = cert_storm, supp_storm = supp_storm, parent = base$meta$version), label, base$meta$inputs), format = "file"))

report_targets <- list(
  tar_target(report_tables, { w <- function(n, x) hg_table(n, x); pre <- paste0(label, "_")
    c(if (mode == "full") c(w(paste0(pre, "cohort_storms"), hg_tab_cohort(cohort, cohort_inputs, env_qc)), w(paste0(pre, "score_summary"), score_tables$storms), w(paste0(pre, "comparator_overlap"), score_tables$comparators),
        w(paste0(pre, "weighting_sensitivity"), score_tables$weighting), w(paste0(pre, "history_audit"), history$audit), w(paste0(pre, "delta_check"), delta_check),
        w(paste0(pre, "history_candidates_summary"), data.frame(incidents = nrow(nrc_state), with_candidates = sum(history_candidates$matching$final_n > 0), option_incidents = length(unique(history_candidates$options$incident_id)),
          options = nrow(history_candidates$options), b8_threshold = P$profile$scoring$b8_threshold, b8_state = "provisional (SB11)")), w(paste0(pre, "data_sources"), hg_tab_sources(root, input_checks))),
      w("methodology", hg_tab_methods(P)),
      unlist(lapply(setdiff(names(cert), "facility"), function(n) w(paste0(pre, n), cert[[n]]))), unlist(lapply(setdiff(names(supp), c("nominal_outside", "rank_discrepancy_pairs")), function(n) w(paste0(pre, n), supp[[n]]))),
      if (!is.null(supp$nominal_outside)) w(paste0(pre, "nominal_outside"), transform(supp$nominal_outside, facility_position = NULL)),
      if (!is.null(legacy_cert)) c(unlist(lapply(setdiff(names(legacy_cert), "facility"), function(n) w(paste0("storms12_", n), legacy_cert[[n]]))),
        unlist(lapply(setdiff(names(legacy_supp), c("nominal_outside", "rank_discrepancy_pairs")), function(n) w(paste0("storms12_", n), legacy_supp[[n]]))), w("regression_12storm", regression)),
      w(paste0(pre, "solver_verification"), rbind(cbind(cohort = label, hg_tab_solver(cert)), if (!is.null(legacy_cert)) cbind(cohort = "storms12", hg_tab_solver(legacy_cert)))),
      w(paste0(pre, "headline_findings"), rbind(headlines, legacy_headlines))) }, format = "file"),
  tar_target(report_figures, c(hg_figure(paste0(label, "_certification_top50"), hg_fig_certification(cert$certification)), hg_figure(paste0(label, "_turnover_exact_vs_monte_carlo"), hg_fig_turnover(cert$turnover), height = 9),
                               hg_figure(paste0(label, "_sensitivity_weighting_beta"), hg_fig_sensitivity(cert$certification))), format = "file"),
  tar_target(claims_register, hg_table(paste0(label, "_claims_to_evidence"), hg_claims_register(rbind(headlines, legacy_headlines), P, paste0("tables/", label, "_headline_findings.csv"))), format = "file"),
  tar_target(bibliography, { report_tables; b <- hg_bibliography_report(root, c("amadeus", "digest", "geosphere", "jsonlite", "lpSolve", "prism", "RANN", "readr", "readxl", "sf", "stormwindmodel", "stringdist", "targets", "terra", "testthat", "yaml"))
    file.path(hg_report_dir(), c("bibliography.bib", "bibliography.csv")) }, format = "file"),
  tar_target(limitations, hg_limitations_report(root), format = "file"),
  tar_target(qa_report, { m <- function(f) utils::read.csv(file.path(root, "manifests", f), colClasses = "character")
    hg_qa_report(list(run = Sys.getenv("HG_RUN_ID"), commit = Sys.getenv("HG_COMMIT"), profile = paste(profile, mode), verification = stats::setNames(lapply(sprintf("phase%s_verification.csv", c("2", "3", "3a", "4", "5")), m), paste0("phase", c("2", "3", "3a", "4", "5"))),
                      blockers = m("scientific_blocker_status.csv"), claims = m("supportable_claims.csv"), regression = regression)) }, format = "file"),
  tar_target(report_manifest, hg_table("report_manifest", hg_report_manifest(c(report_tables, report_figures, claims_register, bibliography, limitations, qa_report)), dir = hg_report_dir()), format = "file"))

if (mode == "delta") c(cfg_targets, tceq_targets, delta_targets, list(tar_target(legacy_cert, NULL), tar_target(legacy_supp, NULL), tar_target(legacy_headlines, NULL), tar_target(regression, NULL)), report_targets) else
  c(cfg_targets, tceq_targets, full_targets, legacy_targets, report_targets)

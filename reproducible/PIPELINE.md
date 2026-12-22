# Pipeline dependency graph

Generated with `targets::tar_mermaid(targets_only = TRUE)` and `targets::tar_manifest()` from `_targets.R`. Dynamic targets branch over the 32 cohort storms (`environment`, `cert_storm`, `supp_storm`), the 12 regression storms (`legacy_cert_storm`, `legacy_supp_storm`) and the NRC years (`nrc_years`).

```mermaid
graph LR
  style Legend fill:#FFFFFF00,stroke:#000000;
  style Graph fill:#FFFFFF00,stroke:#000000;
  subgraph Legend
    direction LR
    x0a52b03877696646([""Outdated""]):::outdated --- xbf4603d6c2c2ad6b([""Stem""]):::none
    xbf4603d6c2c2ad6b([""Stem""]):::none --- x70a5fa6bea6f298d[""Pattern""]:::none
  end
  subgraph Graph
    direction LR
    x60f60626e794fd17(["P"]):::outdated --> x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated
    x6f028ed5d13cc537(["legacy_env"]):::outdated --> x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated
    x6e9ee25dcbc61c4f(["legacy_files"]):::outdated --> x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated
    x1a62bf50016a6d37(["legacy_options"]):::outdated --> x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated
    xda84dab9c817cd73(["legacy_priority"]):::outdated --> x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated
    xd6249e72db9211c8(["legacy_storms"]):::outdated --> x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated
    x60f60626e794fd17(["P"]):::outdated --> xc1006e80d2f41bc7(["outcomes"]):::outdated
    x02e75c5bf0d97c3b(["tceq_files"]):::outdated --> xc1006e80d2f41bc7(["outcomes"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xa62089970b7c37bf(["cert"]):::outdated
    x7a0fb57072c61459["cert_storm"]:::outdated --> xa62089970b7c37bf(["cert"]):::outdated
    xe5b02267f119a0f7(["env"]):::outdated --> xa62089970b7c37bf(["cert"]):::outdated
    xa55e12d9984ae2e9(["history"]):::outdated --> xa62089970b7c37bf(["cert"]):::outdated
    xc1006e80d2f41bc7(["outcomes"]):::outdated --> xa62089970b7c37bf(["cert"]):::outdated
    x355bd6a2520227dc(["periods"]):::outdated --> xa62089970b7c37bf(["cert"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xf657d0b1acfbedcd(["cohort"]):::outdated
    x2856bc03bc6c6569(["hurdat"]):::outdated --> xf657d0b1acfbedcd(["cohort"]):::outdated
    x3ab44004770c38b0(["states"]):::outdated --> xf657d0b1acfbedcd(["cohort"]):::outdated
    x9006df7612960d67(["NR"]):::outdated --> x377bc5e88c35f085(["nrc_tx"]):::outdated
    x554c8014b8cc8624["nrc_years"]:::outdated --> x377bc5e88c35f085(["nrc_tx"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x007a70cc9bcc7254(["legacy_supp"]):::outdated
    xf2f1d52f5c0ce000(["legacy_cert"]):::outdated --> x007a70cc9bcc7254(["legacy_supp"]):::outdated
    x33d7a0e94cbb6c30["legacy_supp_storm"]:::outdated --> x007a70cc9bcc7254(["legacy_supp"]):::outdated
    xc1006e80d2f41bc7(["outcomes"]):::outdated --> x007a70cc9bcc7254(["legacy_supp"]):::outdated
    x10a542c7b1d80049(["cohort_inputs"]):::outdated --> x8217b6227a206ad5(["tri"]):::outdated
    x835dacb7c7e18e15(["tri_files"]):::outdated --> x8217b6227a206ad5(["tri"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x10a542c7b1d80049(["cohort_inputs"]):::outdated
    xf657d0b1acfbedcd(["cohort"]):::outdated --> x10a542c7b1d80049(["cohort_inputs"]):::outdated
    xa62089970b7c37bf(["cert"]):::outdated --> xdec8f91a53aa48e1(["headlines"]):::outdated
    xa863d4c29c1b310b(["config_file"]):::outdated --> x60f60626e794fd17(["P"]):::outdated
    xeda5fc3f2a4ada78(["input_checks"]):::outdated --> x3dabd75688585883(["qa_report"]):::outdated
    x2af8164e6b30c875(["regression"]):::outdated --> x3dabd75688585883(["qa_report"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x7a0fb57072c61459["cert_storm"]:::outdated
    x8489c8c2677f3b3d["environment"]:::outdated --> x7a0fb57072c61459["cert_storm"]:::outdated
    xa55e12d9984ae2e9(["history"]):::outdated --> x7a0fb57072c61459["cert_storm"]:::outdated
    x950eea71dac57a37(["storm_ids"]):::outdated --> x7a0fb57072c61459["cert_storm"]:::outdated
    x60f60626e794fd17(["P"]):::outdated --> x0cab1c9b232d1740(["score_tables"]):::outdated
    xf657d0b1acfbedcd(["cohort"]):::outdated --> x0cab1c9b232d1740(["score_tables"]):::outdated
    x10a542c7b1d80049(["cohort_inputs"]):::outdated --> x0cab1c9b232d1740(["score_tables"]):::outdated
    x76d90305c3598ed4(["env_qc"]):::outdated --> x0cab1c9b232d1740(["score_tables"]):::outdated
    xa55e12d9984ae2e9(["history"]):::outdated --> x0cab1c9b232d1740(["score_tables"]):::outdated
    x011ac9f8e07967ea(["scored"]):::outdated --> x0cab1c9b232d1740(["score_tables"]):::outdated
    x6f028ed5d13cc537(["legacy_env"]):::outdated --> xd6249e72db9211c8(["legacy_storms"]):::outdated
    xda1dc82babe905fc(["bibliography"]):::outdated --> xd0c7f37816a88482(["report_manifest"]):::outdated
    x7bdd0c0ab9866959(["claims_register"]):::outdated --> xd0c7f37816a88482(["report_manifest"]):::outdated
    xcf1021da0bb7ba95(["limitations"]):::outdated --> xd0c7f37816a88482(["report_manifest"]):::outdated
    x3dabd75688585883(["qa_report"]):::outdated --> xd0c7f37816a88482(["report_manifest"]):::outdated
    xfdb71af161538601(["report_figures"]):::outdated --> xd0c7f37816a88482(["report_manifest"]):::outdated
    xf77244ae38979ce9(["report_tables"]):::outdated --> xd0c7f37816a88482(["report_manifest"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x011ac9f8e07967ea(["scored"]):::outdated
    xe5b02267f119a0f7(["env"]):::outdated --> x011ac9f8e07967ea(["scored"]):::outdated
    xa55e12d9984ae2e9(["history"]):::outdated --> x011ac9f8e07967ea(["scored"]):::outdated
    x8489c8c2677f3b3d["environment"]:::outdated --> x76d90305c3598ed4(["env_qc"]):::outdated
    x950eea71dac57a37(["storm_ids"]):::outdated --> x76d90305c3598ed4(["env_qc"]):::outdated
    x10a542c7b1d80049(["cohort_inputs"]):::outdated --> x950eea71dac57a37(["storm_ids"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x6f2f3852d35d8cd5(["catalog"]):::outdated
    x2856bc03bc6c6569(["hurdat"]):::outdated --> x6f2f3852d35d8cd5(["catalog"]):::outdated
    x3ab44004770c38b0(["states"]):::outdated --> x6f2f3852d35d8cd5(["catalog"]):::outdated
    x69f2eabb630e7320(["census_files"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    xc465670c23de09db(["frs_file"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    x0b54829fa3a43fc4(["hurdat_file"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    xca86136fb655224c(["nrc_files"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    x514a9f776227960e(["states_file"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    x02e75c5bf0d97c3b(["tceq_files"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    x835dacb7c7e18e15(["tri_files"]):::outdated --> xeda5fc3f2a4ada78(["input_checks"]):::outdated
    xc465670c23de09db(["frs_file"]):::outdated --> x23c8cb940a5b8454(["frs"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x193436a2cbc4a82e(["supp"]):::outdated
    xa62089970b7c37bf(["cert"]):::outdated --> x193436a2cbc4a82e(["supp"]):::outdated
    xc1006e80d2f41bc7(["outcomes"]):::outdated --> x193436a2cbc4a82e(["supp"]):::outdated
    xe0019ef11a53cb61["supp_storm"]:::outdated --> x193436a2cbc4a82e(["supp"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xe0019ef11a53cb61["supp_storm"]:::outdated
    x8489c8c2677f3b3d["environment"]:::outdated --> xe0019ef11a53cb61["supp_storm"]:::outdated
    xa55e12d9984ae2e9(["history"]):::outdated --> xe0019ef11a53cb61["supp_storm"]:::outdated
    x950eea71dac57a37(["storm_ids"]):::outdated --> xe0019ef11a53cb61["supp_storm"]:::outdated
    xa863d4c29c1b310b(["config_file"]):::outdated --> x9006df7612960d67(["NR"]):::outdated
    xf2f1d52f5c0ce000(["legacy_cert"]):::outdated --> x326ad54fb8b1f48b(["legacy_headlines"]):::outdated
    x9006df7612960d67(["NR"]):::outdated --> xb312184d914a13f6(["history_candidates"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xb312184d914a13f6(["history_candidates"]):::outdated
    x6f2f3852d35d8cd5(["catalog"]):::outdated --> xb312184d914a13f6(["history_candidates"]):::outdated
    x23c8cb940a5b8454(["frs"]):::outdated --> xb312184d914a13f6(["history_candidates"]):::outdated
    x377bc5e88c35f085(["nrc_tx"]):::outdated --> xb312184d914a13f6(["history_candidates"]):::outdated
    xb3df2eb83dd462a3(["state_exposure"]):::outdated --> xb312184d914a13f6(["history_candidates"]):::outdated
    x6e9ee25dcbc61c4f(["legacy_files"]):::outdated --> xda84dab9c817cd73(["legacy_priority"]):::outdated
    x9006df7612960d67(["NR"]):::outdated --> xca86136fb655224c(["nrc_files"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x69f2eabb630e7320(["census_files"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    xf657d0b1acfbedcd(["cohort"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x10a542c7b1d80049(["cohort_inputs"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x23c8cb940a5b8454(["frs"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x2856bc03bc6c6569(["hurdat"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x15dae25879e35b72(["prism_dir"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x950eea71dac57a37(["storm_ids"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    x8217b6227a206ad5(["tri"]):::outdated --> x8489c8c2677f3b3d["environment"]:::outdated
    xf2f1d52f5c0ce000(["legacy_cert"]):::outdated --> x2af8164e6b30c875(["regression"]):::outdated
    x6e9ee25dcbc61c4f(["legacy_files"]):::outdated --> x2af8164e6b30c875(["regression"]):::outdated
    x6e9ee25dcbc61c4f(["legacy_files"]):::outdated --> x6f028ed5d13cc537(["legacy_env"]):::outdated
    x514a9f776227960e(["states_file"]):::outdated --> x3ab44004770c38b0(["states"]):::outdated
    x0b54829fa3a43fc4(["hurdat_file"]):::outdated --> x2856bc03bc6c6569(["hurdat"]):::outdated
    xf77244ae38979ce9(["report_tables"]):::outdated --> xda1dc82babe905fc(["bibliography"]):::outdated
    xa62089970b7c37bf(["cert"]):::outdated --> xfdb71af161538601(["report_figures"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xa62089970b7c37bf(["cert"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xf657d0b1acfbedcd(["cohort"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x10a542c7b1d80049(["cohort_inputs"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x76d90305c3598ed4(["env_qc"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xdec8f91a53aa48e1(["headlines"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xa55e12d9984ae2e9(["history"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xb312184d914a13f6(["history_candidates"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xeda5fc3f2a4ada78(["input_checks"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    xf2f1d52f5c0ce000(["legacy_cert"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x326ad54fb8b1f48b(["legacy_headlines"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x007a70cc9bcc7254(["legacy_supp"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x377bc5e88c35f085(["nrc_tx"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x2af8164e6b30c875(["regression"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x0cab1c9b232d1740(["score_tables"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x193436a2cbc4a82e(["supp"]):::outdated --> xf77244ae38979ce9(["report_tables"]):::outdated
    x9006df7612960d67(["NR"]):::outdated --> x554c8014b8cc8624["nrc_years"]:::outdated
    xca86136fb655224c(["nrc_files"]):::outdated --> x554c8014b8cc8624["nrc_years"]:::outdated
    x3e73d22914d8d235(["nrc_year_values"]):::outdated --> x554c8014b8cc8624["nrc_years"]:::outdated
    x60f60626e794fd17(["P"]):::outdated --> x02e75c5bf0d97c3b(["tceq_files"]):::outdated
    x10a542c7b1d80049(["cohort_inputs"]):::outdated --> x835dacb7c7e18e15(["tri_files"]):::outdated
    x9006df7612960d67(["NR"]):::outdated --> xb3df2eb83dd462a3(["state_exposure"]):::outdated
    x6f2f3852d35d8cd5(["catalog"]):::outdated --> xb3df2eb83dd462a3(["state_exposure"]):::outdated
    x3ab44004770c38b0(["states"]):::outdated --> xb3df2eb83dd462a3(["state_exposure"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> x7bdd0c0ab9866959(["claims_register"]):::outdated
    xdec8f91a53aa48e1(["headlines"]):::outdated --> x7bdd0c0ab9866959(["claims_register"]):::outdated
    x326ad54fb8b1f48b(["legacy_headlines"]):::outdated --> x7bdd0c0ab9866959(["claims_register"]):::outdated
    x8489c8c2677f3b3d["environment"]:::outdated --> xe5b02267f119a0f7(["env"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xdb80b79c411e2c86["legacy_cert_storm"]:::outdated
    x6f028ed5d13cc537(["legacy_env"]):::outdated --> xdb80b79c411e2c86["legacy_cert_storm"]:::outdated
    x1a62bf50016a6d37(["legacy_options"]):::outdated --> xdb80b79c411e2c86["legacy_cert_storm"]:::outdated
    xd6249e72db9211c8(["legacy_storms"]):::outdated --> xdb80b79c411e2c86["legacy_cert_storm"]:::outdated
    x9006df7612960d67(["NR"]):::outdated --> x3e73d22914d8d235(["nrc_year_values"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xf2f1d52f5c0ce000(["legacy_cert"]):::outdated
    xdb80b79c411e2c86["legacy_cert_storm"]:::outdated --> xf2f1d52f5c0ce000(["legacy_cert"]):::outdated
    x6f028ed5d13cc537(["legacy_env"]):::outdated --> xf2f1d52f5c0ce000(["legacy_cert"]):::outdated
    x1a62bf50016a6d37(["legacy_options"]):::outdated --> xf2f1d52f5c0ce000(["legacy_cert"]):::outdated
    xc1006e80d2f41bc7(["outcomes"]):::outdated --> xf2f1d52f5c0ce000(["legacy_cert"]):::outdated
    x355bd6a2520227dc(["periods"]):::outdated --> xf2f1d52f5c0ce000(["legacy_cert"]):::outdated
    x60f60626e794fd17(["P"]):::outdated --> xa55e12d9984ae2e9(["history"]):::outdated
    x6f2f3852d35d8cd5(["catalog"]):::outdated --> xa55e12d9984ae2e9(["history"]):::outdated
    xf657d0b1acfbedcd(["cohort"]):::outdated --> xa55e12d9984ae2e9(["history"]):::outdated
    xe5b02267f119a0f7(["env"]):::outdated --> xa55e12d9984ae2e9(["history"]):::outdated
    xb312184d914a13f6(["history_candidates"]):::outdated --> xa55e12d9984ae2e9(["history"]):::outdated
    x355bd6a2520227dc(["periods"]):::outdated --> xa55e12d9984ae2e9(["history"]):::outdated
    x6f2f3852d35d8cd5(["catalog"]):::outdated --> x355bd6a2520227dc(["periods"]):::outdated
    x6e9ee25dcbc61c4f(["legacy_files"]):::outdated --> x1a62bf50016a6d37(["legacy_options"]):::outdated
  end
  classDef outdated stroke:#000000,color:#000000,fill:#78B7C5;
  classDef none stroke:#000000,color:#000000,fill:#94a4ac;
  linkStyle 0 stroke-width:0px;
  linkStyle 1 stroke-width:0px;
```

| Target | Pattern | Command (start) |
| --- | --- | --- |
| `legacy_files` |  | `file.path(fix, "refs", paste0(c("processed__environment__environment_all_storms", "process` |
| `census_files` |  | `file.path(snap, census_map)` |
| `config_file` |  | `file.path(root, "config", "study.yml")` |
| `limitations` |  | `hg_limitations_report(root)` |
| `frs_file` |  | `file.path(snap, "SRC16_national_single.zip")` |
| `hurdat_file` |  | `file.path(snap, "hurdat2-1851-2025-092326.txt")` |
| `states_file` |  | `file.path(fix, "drive", "cb_2022_us_state_500k.zip")` |
| `prism_dir` |  | `file.path(snap, "prism")` |
| `legacy_env` |  | `rd(legacy_files[1])` |
| `legacy_options` |  | `hg_tg_legacy_options(rd(legacy_files[2]))` |
| `legacy_priority` |  | `{ x <- rd(legacy_files[3]) for (v in c("E", "W", "R", "C", "L_nom", "D")) x[[v]] <- as.num` |
| `P` |  | `{ config_file hg_config(profile) }` |
| `NR` |  | `{ config_file hg_config("nrc_national_2004_2025")$profile }` |
| `frs` |  | `hg_frs_inventory(frs_file, "TX")$data` |
| `hurdat` |  | `suppressMessages(hg_hurdat2(hurdat_file))` |
| `states` |  | `sf::st_read(paste0("/vsizip/", states_file), quiet = TRUE)` |
| `legacy_storms` |  | `sort(unique(legacy_env$storm_id))` |
| `tceq_files` |  | `file.path(fix, "p3a", unlist(P$profile$tceq_review_2026_12$files[c("consensus", "overlap")` |
| `nrc_files` |  | `file.path(snap, "nrc", sprintf("CY%02d.xlsx", seq(NR$years[1], NR$years[2])%%100))` |
| `nrc_year_values` |  | `seq(NR$years[1], NR$years[2])` |
| `cohort` |  | `{ x <- hg_independent_cohort(hurdat, states, P$profile$cohort, P$profile$cohort$borderline` |
| `catalog` |  | `hg_storm_catalog(hurdat, states, unlist(P$profile$scoring$catalog_years))` |
| `legacy_supp_storm` | map(legacy_storms) | `hg_certification_supplement(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_opt` |
| `legacy_cert_storm` | map(legacy_storms) | `hg_certification_study(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_options[` |
| `outcomes` |  | `hg_tg_outcomes(suppressMessages({ tr <- P$profile$tceq_review_2026_12 hg_tceq_outcomes(rd(` |
| `nrc_years` | map(nrc_files, nrc_year_values) | `suppressMessages(hg_nrc_year(nrc_files, nrc_year_values, NR$nrc))` |
| `cohort_inputs` |  | `hg_cohort_inputs(cohort, unlist(P$profile$historical$census_vintages), P$profile$historica` |
| `periods` |  | `hg_storm_periods(catalog$recent)` |
| `state_exposure` |  | `hg_state_exposure(catalog$recent[catalog$recent$storm_id %in% catalog$study$storm_id, ], s` |
| `nrc_tx` |  | `{ nat <- hg_nrc_national(nrc_years, NR$nrc$update_pattern)$incidents nat[nat$LOCATION_STAT` |
| `tri_files` |  | `file.path(snap, "zenodo", sprintf("US_%d.zip", sort(unique(cohort_inputs$tri_reporting_yea` |
| `storm_ids` |  | `cohort_inputs$storm_id[order(cohort_inputs$population_vintage, cohort_inputs$storm_id)]` |
| `legacy_cert` |  | `hg_study_outcomes(hg_combine(legacy_cert_storm), hg_tg_cfg(P, "rain_complete"), legacy_opt` |
| `history_candidates` |  | `{ sc <- P$profile$scoring hg_history_candidates(nrc_tx, frs, NR$matching, sc$b8_threshold,` |
| `tri` |  | `{ ty <- sort(unique(cohort_inputs$tri_reporting_year)) hg_tri_history(do.call(rbind, lappl` |
| `input_checks` |  | `hg_tg_inputs(c(hurdat_file, states_file, frs_file, census_files, tri_files, nrc_files, tce` |
| `legacy_supp` |  | `{ x <- hg_combine(legacy_supp_storm) x$facility <- legacy_cert$facility hg_supplement_outc` |
| `regression` |  | `hg_tg_regression(legacy_cert, rd(legacy_files[5]), rd(legacy_files[6]))` |
| `legacy_headlines` |  | `hg_study_headlines(legacy_cert, "storms12")` |
| `environment` | map(storm_ids) | `{ census_files prism_dir hg_tg_environment(storm_ids, cohort, cohort_inputs, hurdat, frs, ` |
| `qa_report` |  | `{ m <- function(f) utils::read.csv(file.path(root, "manifests", f), colClasses = "characte` |
| `env` |  | `{ x <- do.call(rbind, lapply(environment, `[[`, "data")) rownames(x) <- NULL x }` |
| `env_qc` |  | `do.call(rbind, Map(function(e, s) cbind(target_storm = s, e$summary), environment, storm_i` |
| `history` |  | `{ sc <- P$profile$scoring ready <- env[env$score_ready, ] grid <- unique(data.frame(REGIST` |
| `cert_storm` | map(storm_ids, environment) | `hg_certification_study(environment$data, history$contributions[history$contributions$targe` |
| `scored` |  | `{ sc <- P$profile$scoring hg_score_cohort(env, history, unlist(sc$weightings), sc$beta, sc` |
| `supp_storm` | map(storm_ids, environment) | `hg_certification_supplement(environment$data, history$contributions[history$contributions$` |
| `cert` |  | `hg_study_outcomes(hg_combine(cert_storm), hg_tg_cfg(P), history$contributions, env, period` |
| `score_tables` |  | `{ sc <- P$profile$scoring es <- data.frame(target_storm = env_qc$target_storm, name = coho` |
| `headlines` |  | `hg_study_headlines(cert, "cohort32")` |
| `report_figures` |  | `c(hg_figure("certification_top50", hg_fig_certification(cert$certification)), hg_figure("t` |
| `supp` |  | `{ x <- hg_combine(supp_storm) x$facility <- cert$facility hg_supplement_outcomes(x, hg_tg_` |
| `claims_register` |  | `hg_table("claims_to_evidence", hg_claims_register(rbind(headlines, legacy_headlines), P))` |
| `report_tables` |  | `{ w <- function(n, x) hg_table(n, x) c(w("cohort_storms", hg_tab_cohort(cohort, cohort_inp` |
| `bibliography` |  | `{ report_tables b <- hg_bibliography_report(root, c("amadeus", "digest", "geosphere", "jso` |
| `report_manifest` |  | `hg_table("report_manifest", hg_report_manifest(c(report_tables, report_figures, claims_reg` |

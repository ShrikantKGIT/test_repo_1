# Pipeline dependency graph

Generated with `targets::tar_mermaid()` (graph of the Texas full run, `manifests/phase6_runs/cohort32/pipeline_graph.md`) and `targets::tar_manifest()` from `_targets.R`. The mode (`HG_MODE`: full or delta) and the profile (`HG_PROFILE`) decide the target list. Dynamic targets branch over the cohort storms (`environment`, `cert_storm`, `supp_storm`; delta: `environment_delta`, `cert_delta`, `supp_delta`), the NRC years (`nrc_files`, `nrc_years`) and, for Texas, the 12 regression storms (`legacy_cert_storm`, `legacy_supp_storm`). Graphs of the Louisiana and North Carolina runs: `manifests/phase6_runs/<cohort>/pipeline_graph.md`.

| Profile | Mode | Targets | Dynamic |
| --- | --- | --- | --- |
| Texas | full | 58 | 7 |
| Texas | delta | 45 | 3 |
| Louisiana, North Carolina | full | 50 | 5 |
| Louisiana, North Carolina | delta | 44 | 3 |

## Texas full-mode graph

```mermaid
graph LR
  style Legend fill:#FFFFFF00,stroke:#000000;
  style Graph fill:#FFFFFF00,stroke:#000000;
  subgraph Legend
    xf1522833a4d242c5(["Up to date"]):::uptodate
    xd03d7c7dd2ddda2b(["Regular target"]):::none
    x6f7e04ea3427f824["Dynamic branches"]:::none
  end
  subgraph Graph
    direction LR
    x3986023f95edc928(["report_tables"]):::uptodate --> x23af1f0c13ace04e(["bibliography"]):::uptodate
    x26cf19d2d1da82b7(["states"]):::uptodate --> xab2e07fcba6528b4(["catalog"]):::uptodate
    xf5b8f8d857679155(["hurdat"]):::uptodate --> xab2e07fcba6528b4(["catalog"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xab2e07fcba6528b4(["catalog"]):::uptodate
    x8cc67c0adc003505["cert_storm"]:::uptodate --> xd3c6e4ab72fd07e6(["cert"]):::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> xd3c6e4ab72fd07e6(["cert"]):::uptodate
    x26c392fb5f60d23e(["periods"]):::uptodate --> xd3c6e4ab72fd07e6(["cert"]):::uptodate
    xc3df3cc601bcb6a7(["env"]):::uptodate --> xd3c6e4ab72fd07e6(["cert"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xd3c6e4ab72fd07e6(["cert"]):::uptodate
    x5f42ed79c543b6cd(["outcomes"]):::uptodate --> xd3c6e4ab72fd07e6(["cert"]):::uptodate
    x5821864e4db2c76b["environment"]:::uptodate --> x8cc67c0adc003505["cert_storm"]:::uptodate
    x1506f1024e64036b(["storm_ids"]):::uptodate --> x8cc67c0adc003505["cert_storm"]:::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> x8cc67c0adc003505["cert_storm"]:::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x8cc67c0adc003505["cert_storm"]:::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xc0a00c4043960bc6(["claims_register"]):::uptodate
    x3fb79bf65ab2c486(["headlines"]):::uptodate --> xc0a00c4043960bc6(["claims_register"]):::uptodate
    x8361dd66e5d57dfc(["legacy_headlines"]):::uptodate --> xc0a00c4043960bc6(["claims_register"]):::uptodate
    x26cf19d2d1da82b7(["states"]):::uptodate --> x0237886fcb9141e1(["cohort"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x0237886fcb9141e1(["cohort"]):::uptodate
    xf5b8f8d857679155(["hurdat"]):::uptodate --> x0237886fcb9141e1(["cohort"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate
    x8cc67c0adc003505["cert_storm"]:::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    xab2e07fcba6528b4(["catalog"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x1506f1024e64036b(["storm_ids"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x5821864e4db2c76b["environment"]:::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    xc85be15c8e0acdc1(["history_candidates"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x26c392fb5f60d23e(["periods"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    xc3df3cc601bcb6a7(["env"]):::uptodate --> x9990e2d3f88f88b9(["delta_check"]):::uptodate
    x5821864e4db2c76b["environment"]:::uptodate --> xc3df3cc601bcb6a7(["env"]):::uptodate
    x1506f1024e64036b(["storm_ids"]):::uptodate --> x7d8de5c0eb11901b(["env_qc"]):::uptodate
    x5821864e4db2c76b["environment"]:::uptodate --> x7d8de5c0eb11901b(["env_qc"]):::uptodate
    xf5b8f8d857679155(["hurdat"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x1506f1024e64036b(["storm_ids"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    xdfd0e27e1ee73350(["census_files"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x4ca834bff8ebd774(["frs"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x76e2fc6a458df380(["tri"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x1c730215062c79f1(["prism_dir"]):::uptodate --> x5821864e4db2c76b["environment"]:::uptodate
    x20711bb0ebd9dd7d(["frs_file"]):::uptodate --> x4ca834bff8ebd774(["frs"]):::uptodate
    xd3c6e4ab72fd07e6(["cert"]):::uptodate --> x3fb79bf65ab2c486(["headlines"]):::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> x6476311b69d4ab55(["history"]):::uptodate
    xc85be15c8e0acdc1(["history_candidates"]):::uptodate --> x6476311b69d4ab55(["history"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x6476311b69d4ab55(["history"]):::uptodate
    x26c392fb5f60d23e(["periods"]):::uptodate --> x6476311b69d4ab55(["history"]):::uptodate
    xc3df3cc601bcb6a7(["env"]):::uptodate --> x6476311b69d4ab55(["history"]):::uptodate
    xab2e07fcba6528b4(["catalog"]):::uptodate --> x6476311b69d4ab55(["history"]):::uptodate
    xab2e07fcba6528b4(["catalog"]):::uptodate --> xc85be15c8e0acdc1(["history_candidates"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xc85be15c8e0acdc1(["history_candidates"]):::uptodate
    x082ad0aee153f19f(["state_exposure"]):::uptodate --> xc85be15c8e0acdc1(["history_candidates"]):::uptodate
    x5dcbe91251e635fb(["nrc_state"]):::uptodate --> xc85be15c8e0acdc1(["history_candidates"]):::uptodate
    xccb86cb30f488588(["NR"]):::uptodate --> xc85be15c8e0acdc1(["history_candidates"]):::uptodate
    x4ca834bff8ebd774(["frs"]):::uptodate --> xc85be15c8e0acdc1(["history_candidates"]):::uptodate
    x571b642631eb2fbc(["hurdat_file"]):::uptodate --> xf5b8f8d857679155(["hurdat"]):::uptodate
    x20711bb0ebd9dd7d(["frs_file"]):::uptodate --> xff6f48733e6e6b66(["input_checks"]):::uptodate
    x2f32d23f63497fbf(["tri_files"]):::uptodate --> xff6f48733e6e6b66(["input_checks"]):::uptodate
    x571b642631eb2fbc(["hurdat_file"]):::uptodate --> xff6f48733e6e6b66(["input_checks"]):::uptodate
    xc255c1f253309cfa["nrc_files"]:::uptodate --> xff6f48733e6e6b66(["input_checks"]):::uptodate
    xdfd0e27e1ee73350(["census_files"]):::uptodate --> xff6f48733e6e6b66(["input_checks"]):::uptodate
    x02a49808867db746(["states_file"]):::uptodate --> xff6f48733e6e6b66(["input_checks"]):::uptodate
    x26c392fb5f60d23e(["periods"]):::uptodate --> xb4b73a305b1f612c(["legacy_cert"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xb4b73a305b1f612c(["legacy_cert"]):::uptodate
    x5f42ed79c543b6cd(["outcomes"]):::uptodate --> xb4b73a305b1f612c(["legacy_cert"]):::uptodate
    xba49f6832c052a7b["legacy_cert_storm"]:::uptodate --> xb4b73a305b1f612c(["legacy_cert"]):::uptodate
    x1dbf36d5ccc7bec4(["legacy_env"]):::uptodate --> xb4b73a305b1f612c(["legacy_cert"]):::uptodate
    x73eb23205edb5900(["legacy_options"]):::uptodate --> xb4b73a305b1f612c(["legacy_cert"]):::uptodate
    x73eb23205edb5900(["legacy_options"]):::uptodate --> xba49f6832c052a7b["legacy_cert_storm"]:::uptodate
    x1dbf36d5ccc7bec4(["legacy_env"]):::uptodate --> xba49f6832c052a7b["legacy_cert_storm"]:::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xba49f6832c052a7b["legacy_cert_storm"]:::uptodate
    x439b3e0f39c9f6c4(["legacy_storms"]):::uptodate --> xba49f6832c052a7b["legacy_cert_storm"]:::uptodate
    x0f5022b3109f8545(["legacy_files"]):::uptodate --> x1dbf36d5ccc7bec4(["legacy_env"]):::uptodate
    xb4b73a305b1f612c(["legacy_cert"]):::uptodate --> x8361dd66e5d57dfc(["legacy_headlines"]):::uptodate
    x0f5022b3109f8545(["legacy_files"]):::uptodate --> x73eb23205edb5900(["legacy_options"]):::uptodate
    x0f5022b3109f8545(["legacy_files"]):::uptodate --> x48af74867e07bba0(["legacy_priority"]):::uptodate
    x1dbf36d5ccc7bec4(["legacy_env"]):::uptodate --> x439b3e0f39c9f6c4(["legacy_storms"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x078004754090cd2d(["legacy_supp"]):::uptodate
    xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate --> x078004754090cd2d(["legacy_supp"]):::uptodate
    xb4b73a305b1f612c(["legacy_cert"]):::uptodate --> x078004754090cd2d(["legacy_supp"]):::uptodate
    x5f42ed79c543b6cd(["outcomes"]):::uptodate --> x078004754090cd2d(["legacy_supp"]):::uptodate
    x439b3e0f39c9f6c4(["legacy_storms"]):::uptodate --> xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate
    x48af74867e07bba0(["legacy_priority"]):::uptodate --> xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate
    x1dbf36d5ccc7bec4(["legacy_env"]):::uptodate --> xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate
    x0f5022b3109f8545(["legacy_files"]):::uptodate --> xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate
    x73eb23205edb5900(["legacy_options"]):::uptodate --> xdf21166f95f5d94d["legacy_supp_storm"]:::uptodate
    x9909b451a6a56060(["config_file"]):::uptodate --> xccb86cb30f488588(["NR"]):::uptodate
    xd2d846931893eddb(["nrc_year_values"]):::uptodate --> xc255c1f253309cfa["nrc_files"]:::uptodate
    xccb86cb30f488588(["NR"]):::uptodate --> x5dcbe91251e635fb(["nrc_state"]):::uptodate
    xb7dc4bd7e18c0730["nrc_years"]:::uptodate --> x5dcbe91251e635fb(["nrc_state"]):::uptodate
    xccb86cb30f488588(["NR"]):::uptodate --> xd2d846931893eddb(["nrc_year_values"]):::uptodate
    xccb86cb30f488588(["NR"]):::uptodate --> xb7dc4bd7e18c0730["nrc_years"]:::uptodate
    xc255c1f253309cfa["nrc_files"]:::uptodate --> xb7dc4bd7e18c0730["nrc_years"]:::uptodate
    xd2d846931893eddb(["nrc_year_values"]):::uptodate --> xb7dc4bd7e18c0730["nrc_years"]:::uptodate
    x670de08e6cd3c85a(["tceq_files"]):::uptodate --> x5f42ed79c543b6cd(["outcomes"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x5f42ed79c543b6cd(["outcomes"]):::uptodate
    x9909b451a6a56060(["config_file"]):::uptodate --> x7d3537e7a1d5c056(["P"]):::uptodate
    xab2e07fcba6528b4(["catalog"]):::uptodate --> x26c392fb5f60d23e(["periods"]):::uptodate
    xdc356c1aae253c49(["regression"]):::uptodate --> xb5a9c949bba70ecb(["qa_report"]):::uptodate
    x0f5022b3109f8545(["legacy_files"]):::uptodate --> xdc356c1aae253c49(["regression"]):::uptodate
    xb4b73a305b1f612c(["legacy_cert"]):::uptodate --> xdc356c1aae253c49(["regression"]):::uptodate
    x5821864e4db2c76b["environment"]:::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x4ca834bff8ebd774(["frs"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x1506f1024e64036b(["storm_ids"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x26c392fb5f60d23e(["periods"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    xab2e07fcba6528b4(["catalog"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x5dcbe91251e635fb(["nrc_state"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    xff6f48733e6e6b66(["input_checks"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x76e2fc6a458df380(["tri"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    xa24ef81aefdd6f4a["supp_storm"]:::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    xc85be15c8e0acdc1(["history_candidates"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    x8cc67c0adc003505["cert_storm"]:::uptodate --> x6243c49dd0fad323(["release"]):::uptodate
    xd3c6e4ab72fd07e6(["cert"]):::uptodate --> x80be970d17254a4a(["report_figures"]):::uptodate
    x23af1f0c13ace04e(["bibliography"]):::uptodate --> xc5cd6d4183215e42(["report_manifest"]):::uptodate
    x80be970d17254a4a(["report_figures"]):::uptodate --> xc5cd6d4183215e42(["report_manifest"]):::uptodate
    xc0a00c4043960bc6(["claims_register"]):::uptodate --> xc5cd6d4183215e42(["report_manifest"]):::uptodate
    x06cc6eaa224f5a53(["limitations"]):::uptodate --> xc5cd6d4183215e42(["report_manifest"]):::uptodate
    xb5a9c949bba70ecb(["qa_report"]):::uptodate --> xc5cd6d4183215e42(["report_manifest"]):::uptodate
    x3986023f95edc928(["report_tables"]):::uptodate --> xc5cd6d4183215e42(["report_manifest"]):::uptodate
    x5dcbe91251e635fb(["nrc_state"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    xd3c6e4ab72fd07e6(["cert"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x3fb79bf65ab2c486(["headlines"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x7d8de5c0eb11901b(["env_qc"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x078004754090cd2d(["legacy_supp"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    xdc356c1aae253c49(["regression"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    xc85be15c8e0acdc1(["history_candidates"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x9990e2d3f88f88b9(["delta_check"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x8361dd66e5d57dfc(["legacy_headlines"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x02eebfcff5313f5a(["supp"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x744abfd41c63b1cd(["score_tables"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    xb4b73a305b1f612c(["legacy_cert"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    xff6f48733e6e6b66(["input_checks"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x3986023f95edc928(["report_tables"]):::uptodate
    x0237886fcb9141e1(["cohort"]):::uptodate --> x744abfd41c63b1cd(["score_tables"]):::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> x744abfd41c63b1cd(["score_tables"]):::uptodate
    xc1bd40c6dd032102(["scored"]):::uptodate --> x744abfd41c63b1cd(["score_tables"]):::uptodate
    x7d8de5c0eb11901b(["env_qc"]):::uptodate --> x744abfd41c63b1cd(["score_tables"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x744abfd41c63b1cd(["score_tables"]):::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x744abfd41c63b1cd(["score_tables"]):::uptodate
    xc3df3cc601bcb6a7(["env"]):::uptodate --> xc1bd40c6dd032102(["scored"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xc1bd40c6dd032102(["scored"]):::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> xc1bd40c6dd032102(["scored"]):::uptodate
    xab2e07fcba6528b4(["catalog"]):::uptodate --> x082ad0aee153f19f(["state_exposure"]):::uptodate
    x26cf19d2d1da82b7(["states"]):::uptodate --> x082ad0aee153f19f(["state_exposure"]):::uptodate
    xccb86cb30f488588(["NR"]):::uptodate --> x082ad0aee153f19f(["state_exposure"]):::uptodate
    x02a49808867db746(["states_file"]):::uptodate --> x26cf19d2d1da82b7(["states"]):::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x1506f1024e64036b(["storm_ids"]):::uptodate
    xd3c6e4ab72fd07e6(["cert"]):::uptodate --> x02eebfcff5313f5a(["supp"]):::uptodate
    xa24ef81aefdd6f4a["supp_storm"]:::uptodate --> x02eebfcff5313f5a(["supp"]):::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> x02eebfcff5313f5a(["supp"]):::uptodate
    x5f42ed79c543b6cd(["outcomes"]):::uptodate --> x02eebfcff5313f5a(["supp"]):::uptodate
    x1506f1024e64036b(["storm_ids"]):::uptodate --> xa24ef81aefdd6f4a["supp_storm"]:::uptodate
    x5821864e4db2c76b["environment"]:::uptodate --> xa24ef81aefdd6f4a["supp_storm"]:::uptodate
    x7d3537e7a1d5c056(["P"]):::uptodate --> xa24ef81aefdd6f4a["supp_storm"]:::uptodate
    x6476311b69d4ab55(["history"]):::uptodate --> xa24ef81aefdd6f4a["supp_storm"]:::uptodate
    x2f32d23f63497fbf(["tri_files"]):::uptodate --> x76e2fc6a458df380(["tri"]):::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x76e2fc6a458df380(["tri"]):::uptodate
    xc7dfb55d8db984f6(["cohort_inputs"]):::uptodate --> x2f32d23f63497fbf(["tri_files"]):::uptodate
    
  end
  classDef uptodate stroke:#000000,color:#ffffff,fill:#354823;
  classDef none stroke:#000000,color:#000000,fill:#94a4ac;
```

## Targets: Texas, full mode

| Target | Pattern | Command (start) |
| --- | --- | --- |
| `config_file` |  | `file.path(root, "config", "study.yml")` |
| `tceq_files` |  | `file.path(fix, "p3a", unlist(P0$profile$tceq_review_2026_12$files[c("consensus", "overlap"` |
| `hurdat_file` |  | `Sys.getenv("HG_HURDAT", file.path(snap, "hurdat2-1851-2025-092326.txt"))` |
| `legacy_files` |  | `file.path(fix, "refs", paste0(c("processed__environment__environment_all_storms", "process` |
| `census_files` |  | `file.path(snap, unlist(P0$profile$census$files))` |
| `prism_dir` |  | `file.path(snap, "prism")` |
| `limitations` |  | `hg_limitations_report(root)` |
| `states_file` |  | `file.path(fix, "drive", "cb_2022_us_state_500k.zip")` |
| `frs_file` |  | `file.path(snap, "SRC16_national_single.zip")` |
| `NR` |  | `{ config_file hg_config("nrc_national_2004_2025")$profile }` |
| `P` |  | `{ config_file hg_config(profile) }` |
| `hurdat` |  | `suppressMessages(hg_hurdat2(hurdat_file))` |
| `legacy_env` |  | `rd(legacy_files[1])` |
| `legacy_options` |  | `hg_tg_legacy_options(rd(legacy_files[2]))` |
| `legacy_priority` |  | `{ x <- rd(legacy_files[3]) for (v in c("E", "W", "R", "C", "L_nom", "D")) x[[v]] <- as.num` |
| `states` |  | `sf::st_read(paste0("/vsizip/", states_file), quiet = TRUE)` |
| `frs` |  | `hg_frs_inventory(frs_file, state)$data` |
| `nrc_year_values` |  | `seq(NR$years[1], NR$years[2])` |
| `outcomes` |  | `hg_tg_outcomes(suppressMessages({ tr <- P$profile$tceq_review_2026_12 hg_tceq_outcomes(rd(` |
| `legacy_storms` |  | `sort(unique(legacy_env$storm_id))` |
| `catalog` |  | `hg_storm_catalog(hurdat, states, unlist(P$profile$scoring$catalog_years))` |
| `cohort` |  | `{ x <- hg_independent_cohort(hurdat, states, P$profile$cohort, P$profile$cohort$borderline` |
| `nrc_files` | map(nrc_year_values) | `file.path(snap, "nrc", sprintf("CY%02d.xlsx", nrc_year_values%%100))` |
| `legacy_supp_storm` | map(legacy_storms) | `hg_certification_supplement(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_opt` |
| `legacy_cert_storm` | map(legacy_storms) | `hg_certification_study(legacy_env[legacy_env$storm_id == legacy_storms, ], legacy_options[` |
| `periods` |  | `hg_storm_periods(catalog$recent)` |
| `state_exposure` |  | `hg_state_exposure(catalog$recent[catalog$recent$storm_id %in% catalog$study$storm_id, ], s` |
| `cohort_inputs` |  | `hg_cohort_inputs(cohort, unlist(P$profile$historical$census_vintages), P$profile$historica` |
| `nrc_years` | map(nrc_files, nrc_year_values) | `suppressMessages(hg_nrc_year(nrc_files, nrc_year_values, NR$nrc))` |
| `legacy_cert` |  | `hg_study_outcomes(hg_combine(legacy_cert_storm), hg_tg_cfg(P, "rain_complete"), legacy_opt` |
| `storm_ids` |  | `cohort_inputs$storm_id[order(cohort_inputs$population_vintage, cohort_inputs$storm_id)]` |
| `tri_files` |  | `file.path(snap, "zenodo", sprintf("US_%d.zip", sort(unique(cohort_inputs$tri_reporting_yea` |
| `nrc_state` |  | `{ nat <- hg_nrc_national(nrc_years, NR$nrc$update_pattern)$incidents nat[nat$LOCATION_STAT` |
| `regression` |  | `hg_tg_regression(legacy_cert, rd(legacy_files[5]), rd(legacy_files[6]))` |
| `legacy_headlines` |  | `hg_study_headlines(legacy_cert, "storms12")` |
| `legacy_supp` |  | `{ x <- hg_combine(legacy_supp_storm) x$facility <- legacy_cert$facility hg_supplement_outc` |
| `tri` |  | `{ ty <- sort(unique(cohort_inputs$tri_reporting_year)) hg_tri_history(do.call(rbind, lappl` |
| `input_checks` |  | `hg_tg_inputs(c(hurdat_file, states_file, frs_file, census_files, tri_files, nrc_files))` |
| `history_candidates` |  | `{ sc <- P$profile$scoring hg_history_candidates(nrc_state, frs, NR$matching, sc$b8_thresho` |
| `qa_report` |  | `{ m <- function(f) utils::read.csv(file.path(root, "manifests", f), colClasses = "characte` |
| `environment` | map(storm_ids) | `{ census_files prism_dir hg_tg_environment(storm_ids, cohort, cohort_inputs, hurdat, frs, ` |
| `env` |  | `hg_tg_env(environment)` |
| `env_qc` |  | `do.call(rbind, Map(function(e, s) cbind(target_storm = s, e$summary), environment, storm_i` |
| `history` |  | `hg_tg_history(history_candidates$options, periods, cohort, env, catalog, P)` |
| `cert_storm` | map(storm_ids, environment) | `hg_certification_study(environment$data, history$contributions[history$contributions$targe` |
| `supp_storm` | map(storm_ids, environment) | `hg_certification_supplement(environment$data, history$contributions[history$contributions$` |
| `scored` |  | `{ sc <- P$profile$scoring hg_score_cohort(env, history, unlist(sc$weightings), sc$beta, sc` |
| `cert` |  | `hg_study_outcomes(hg_combine(cert_storm), hg_tg_cfg(P), history$contributions, env, period` |
| `delta_check` |  | `hg_tg_delta_check(history, history_candidates, periods, cohort, env, catalog, environment,` |
| `release` |  | `hg_tg_release(list(cohort = cohort, cohort_inputs = cohort_inputs, catalog = catalog, peri` |
| `score_tables` |  | `{ sc <- P$profile$scoring m <- match(env_qc$target_storm, cohort$storm_id) n <- match(env_` |
| `supp` |  | `{ x <- hg_combine(supp_storm) x$facility <- cert$facility hg_supplement_outcomes(x, hg_tg_` |
| `report_figures` |  | `c(hg_figure(paste0(label, "_certification_top50"), hg_fig_certification(cert$certification` |
| `headlines` |  | `hg_study_headlines(cert, label)` |
| `claims_register` |  | `hg_table(paste0(label, "_claims_to_evidence"), hg_claims_register(rbind(headlines, legacy_` |
| `report_tables` |  | `{ w <- function(n, x) hg_table(n, x) pre <- paste0(label, "_") c(if (mode == "full") c(w(p` |
| `bibliography` |  | `{ report_tables b <- hg_bibliography_report(root, c("amadeus", "digest", "geosphere", "jso` |
| `report_manifest` |  | `hg_table("report_manifest", hg_report_manifest(c(report_tables, report_figures, claims_reg` |

## Targets: Texas, delta mode

| Target | Pattern | Command (start) |
| --- | --- | --- |
| `options_override` |  | `{ f <- Sys.getenv("HG_DELTA_OPTIONS") if (nzchar(f)) readRDS(f) else NULL }` |
| `delta_ids` |  | `{ x <- strsplit(Sys.getenv("HG_DELTA_STORMS"), ",")[[1]] x[nzchar(x)] }` |
| `regression` |  | `NULL` |
| `census_files` |  | `file.path(snap, unlist(P0$profile$census$files))` |
| `release_file` |  | `Sys.getenv("HG_RELEASE_FILE")` |
| `legacy_cert` |  | `NULL` |
| `legacy_headlines` |  | `NULL` |
| `legacy_supp` |  | `NULL` |
| `tceq_files` |  | `file.path(fix, "p3a", unlist(P0$profile$tceq_review_2026_12$files[c("consensus", "overlap"` |
| `config_file` |  | `file.path(root, "config", "study.yml")` |
| `hurdat_file` |  | `Sys.getenv("HG_HURDAT", file.path(snap, "hurdat2-1851-2025-092326.txt"))` |
| `prism_dir` |  | `file.path(snap, "prism")` |
| `limitations` |  | `hg_limitations_report(root)` |
| `states_file` |  | `file.path(fix, "drive", "cb_2022_us_state_500k.zip")` |
| `qa_report` |  | `{ m <- function(f) utils::read.csv(file.path(root, "manifests", f), colClasses = "characte` |
| `base` |  | `readRDS(release_file)` |
| `P` |  | `{ config_file hg_config(profile) }` |
| `hurdat` |  | `suppressMessages(hg_hurdat2(hurdat_file))` |
| `states` |  | `sf::st_read(paste0("/vsizip/", states_file), quiet = TRUE)` |
| `history_candidates` |  | `if (is.null(options_override)) base$history_candidates else utils::modifyList(base$history` |
| `outcomes` |  | `hg_tg_outcomes(suppressMessages({ tr <- P$profile$tceq_review_2026_12 hg_tceq_outcomes(rd(` |
| `cohort` |  | `{ r <- P$profile$cohort r$years[2] <- max(c(r$years[2], as.integer(substr(delta_ids, 5, 8)` |
| `catalog` |  | `{ y <- unlist(P$profile$scoring$catalog_years) y[2] <- max(c(y[2], as.integer(substr(delta` |
| `cohort_inputs` |  | `{ x <- hg_cohort_inputs(cohort, unlist(P$profile$historical$census_vintages), P$profile$hi` |
| `periods` |  | `hg_storm_periods(catalog$recent)` |
| `environment_delta` | map(delta_ids) | `{ census_files prism_dir hg_tg_environment(delta_ids, cohort, cohort_inputs, hurdat, base$` |
| `environment` |  | `{ e <- base$environment[setdiff(names(base$environment), delta_ids)] e[delta_ids] <- envir` |
| `env` |  | `hg_tg_env(environment)` |
| `history` |  | `hg_tg_history(history_candidates$options, periods, cohort, env, catalog, P)` |
| `affected` |  | `union(delta_ids, hg_tg_affected(base$history$contributions, history$contributions, cohort$` |
| `affected_env` |  | `environment[affected]` |
| `delta_report` |  | `hg_table("delta_storms", data.frame(storm = affected, reason = ifelse(affected %in% delta_` |
| `supp_delta` | map(affected, affected_env) | `hg_certification_supplement(affected_env$data, history$contributions[history$contributions` |
| `cert_delta` | map(affected, affected_env) | `hg_certification_study(affected_env$data, history$contributions[history$contributions$targ` |
| `supp_storm` |  | `{ x <- base$supp_storm x[affected] <- supp_delta x[cohort$storm_id] }` |
| `cert_storm` |  | `{ x <- base$cert_storm x[affected] <- cert_delta x[cohort$storm_id] }` |
| `cert` |  | `hg_study_outcomes(hg_combine(cert_storm), hg_tg_cfg(P), history$contributions, env, period` |
| `release` |  | `hg_tg_release(list(cohort = cohort, cohort_inputs = cohort_inputs, catalog = catalog, peri` |
| `headlines` |  | `hg_study_headlines(cert, label)` |
| `supp` |  | `{ x <- hg_combine(supp_storm) x$facility <- cert$facility hg_supplement_outcomes(x, hg_tg_` |
| `report_figures` |  | `c(hg_figure(paste0(label, "_certification_top50"), hg_fig_certification(cert$certification` |
| `claims_register` |  | `hg_table(paste0(label, "_claims_to_evidence"), hg_claims_register(rbind(headlines, legacy_` |
| `report_tables` |  | `{ w <- function(n, x) hg_table(n, x) pre <- paste0(label, "_") c(if (mode == "full") c(w(p` |
| `bibliography` |  | `{ report_tables b <- hg_bibliography_report(root, c("amadeus", "digest", "geosphere", "jso` |
| `report_manifest` |  | `hg_table("report_manifest", hg_report_manifest(c(report_tables, report_figures, claims_reg` |

# HazardGraph pipeline runner. hg_run(profile, targets, publish) checks the runtime and the pinned PROJ grids, runs the targets pipeline in stages
# with tar_make(callr_function = NULL), keeps a resumable copy of the store on Drive, writes renv.lock and a run manifest, and publishes the reports.
# The input helpers fetch every file listed in tests/logic/fixtures*.csv and check it against its recorded checksum. Drive writes go only to the
# run's own folder and to the pipeline-store folder under HazardGraph_rebuild_runs; nothing is written to the research folders.
local({ r <- normalizePath(Sys.getenv("HG_ROOT", ".")); for (f in sort(list.files(file.path(r, "R"), "\\.R$", full.names = TRUE))) source(f) })

hg_run_settings <- function(...) utils::modifyList(list(
  google_account = "shrikant.p.khaire@gmail.com", snapshot_folder = "13i60WqM6nVfs_oTRYSzlHBNc_RPyPqa4", runs_folder = "18wwFNZaGyvQWv-Ri52JvTc1-jJvIYY61",
  cran_snapshot = "https://packagemanager.posit.co/cran/__linux__/noble/2026-12-19",
  stormwindmodel = c(url = "https://github.com/geanders/stormwindmodel.git", commit = "03e80bebdb96e9f24978e1174218c7b2688f8516", version = "0.1.5.9"),
  weathermetrics = c(url = "https://github.com/geanders/weathermetrics.git", commit = "52643efaa2dda36632fc721815913d14e1a7c5bf", version = "1.2.2"),
  packages = c("testthat", "writexl", "yaml", "digest", "jsonlite", "curl", "xml2", "readxl", "units", "stringdist", "RANN", "geosphere", "prism", "Rcpp", "lubridate", "maps", "plyr", "stringr", "tibble", "tidyr", "rlang"),
  checkpoint_minutes = 20,
  stages = list(inputs = c("cohort", "frs", "tri", "input_checks"), environment = "environment", history = c("history", "scored", "score_tables"),
                certification = c("cert", "supp", "headlines", "delta_check", "release"), regression = c("legacy_cert", "legacy_supp", "regression"), reporting = "report_manifest")), list(...))

hg_run_paths <- function(work = if (dir.exists("/content")) "/content" else tempdir(), root = normalizePath(Sys.getenv("HG_ROOT", "."))) {
  p <- list(root = root, extra_lib = file.path(work, "hg-extra-lib"), fixtures = file.path(work, "hg_fixtures"), snap = file.path(work, "hg_snapshots"), inputs = file.path(work, "hg_inputs"),
            grids = file.path(work, "hg_proj_grids"), store = file.path(work, "hg_store"), reports = file.path(work, "hg_reports"), out = file.path(work, "hg_run"), release = file.path(work, "hg_release"))
  for (d in p[-1]) dir.create(d, recursive = TRUE, showWarnings = FALSE); p
}

hg_log <- function(paths, ...) { m <- paste0(format(Sys.time(), "%H:%M:%S "), ...); cat(m, "\n"); cat(m, "\n", file = file.path(paths$out, "run_log.txt"), append = TRUE) }

# Packages the research archive lacks: binaries from the dated CRAN snapshot; the wind model and its helper from pinned Git commits
hg_run_packages <- function(s, paths) {
  .libPaths(c(paths$extra_lib, .libPaths())); options(repos = c(CRAN = s$cran_snapshot), timeout = 3600)
  added <- s$packages[!vapply(s$packages, requireNamespace, logical(1), quietly = TRUE)]; if (length(added)) utils::install.packages(added, lib = paths$extra_lib)
  pin <- function(spec, pkg) { if (identical(tryCatch(as.character(utils::packageVersion(pkg)), error = function(e) ""), spec[["version"]])) return(invisible())
    src <- file.path(tempdir(), paste0(pkg, "-src")); unlink(src, recursive = TRUE)
    stopifnot(system2("git", c("clone", "-q", spec[["url"]], src)) == 0, system2("git", c("-C", src, "checkout", "-q", spec[["commit"]])) == 0,
              system2("R", c("CMD", "INSTALL", "--no-multiarch", paste0("--library=", paths$extra_lib), src)) == 0) }
  pin(s$weathermetrics, "weathermetrics"); pin(s$stormwindmodel, "stormwindmodel")
  Sys.setenv(R_LIBS = paste(.libPaths(), collapse = ":"))
  pk <- utils::installed.packages(lib.loc = .libPaths()); pk <- pk[!duplicated(pk[, "Package"]), , drop = FALSE]
  v <- data.frame(package = pk[, "Package"], version = pk[, "Version"], library = pk[, "LibPath"], stringsAsFactors = FALSE, row.names = NULL)
  v$origin <- ifelse(v$library == paths$extra_lib, "added for this run", ifelse(grepl("local-library", v$library), "research archive", "Colab base"))
  v$pinned_commit <- ifelse(v$package == "stormwindmodel", s$stormwindmodel[["commit"]], ifelse(v$package == "weathermetrics" & v$origin == "added for this run", s$weathermetrics[["commit"]], ""))
  utils::write.csv(v, file.path(paths$out, "packages.csv"), row.names = FALSE); v
}

# renv.lock from the packages the run actually used (R version, CRAN snapshot, research archive and pinned Git commits)
hg_lockfile <- function(versions, s, path) {
  pk <- lapply(split(versions, versions$package), function(x) { x <- x[1, ]
    e <- list(Package = x$package, Version = x$version, Source = if (nzchar(x$pinned_commit)) "GitHub" else "Repository",
              Repository = if (x$origin == "research archive") "AMADEUS runtime archive" else if (x$origin == "Colab base") "Colab base image" else "CRAN")
    if (nzchar(x$pinned_commit)) e <- c(e, list(RemoteType = "github", RemoteSha = x$pinned_commit, RemoteUrl = s[[x$package]][["url"]])); e })
  lock <- list(R = list(Version = as.character(getRversion()), Repositories = list(list(Name = "CRAN", URL = s$cran_snapshot))), Packages = pk)
  writeLines(jsonlite::toJSON(lock, auto_unbox = TRUE, pretty = TRUE), path); path
}

# Test fixtures (tests/logic/fixtures.csv), each checked against its md5
hg_fetch_fixtures <- function(paths) {
  fx <- utils::read.csv(file.path(paths$root, "tests", "logic", "fixtures.csv"), colClasses = "character"); got <- list(); frozen <- utils::read.csv(file.path(paths$root, "manifests", "frozen_inputs.csv"), colClasses = "character")
  for (i in seq_len(nrow(fx))) { d <- file.path(paths$fixtures, fx$fixture_path[i]); dir.create(dirname(d), recursive = TRUE, showWarnings = FALSE)
    if (file.exists(d) && unname(tools::md5sum(d)) == fx$md5[i]) next
    z <- frozen$drive_file_id[match(fx$fixture_path[i], frozen$target)]
    if (fx$source[i] == "github" && !is.na(z) && !inherits(try(googledrive::drive_download(googledrive::as_id(z), d, overwrite = TRUE), silent = TRUE), "try-error")) next   # frozen copy first
    if (fx$source[i] == "github") utils::download.file(fx$url[i], d, mode = "wb", quiet = TRUE)
    else if (!is.null(got[[fx$drive_file_id[i]]])) file.copy(got[[fx$drive_file_id[i]]], d, overwrite = TRUE)
    else { googledrive::drive_download(googledrive::as_id(fx$drive_file_id[i]), d, overwrite = TRUE); got[[fx$drive_file_id[i]]] <- d } }
  fx$match <- unname(tools::md5sum(file.path(paths$fixtures, fx$fixture_path))) == fx$md5; utils::write.csv(fx, file.path(paths$out, "fixture_check.csv"), row.names = FALSE); fx
}

# Pinned PROJ grids (manifests/proj_grids.csv), Drive copy first, PROJ-data release as fallback, sha256 checked
hg_fetch_grids <- function(paths) {
  gm <- utils::read.csv(file.path(paths$root, "manifests", "proj_grids.csv"), colClasses = "character")
  for (i in seq_len(nrow(gm))) { d <- file.path(paths$grids, gm$grid[i]); sha <- function() if (file.exists(d)) hg_sha256(d) else ""
    if (sha() != gm$sha256[i]) tryCatch(googledrive::drive_download(googledrive::as_id(gm$drive_file_id[i]), d, overwrite = TRUE), error = function(e) NULL)
    if (sha() != gm$sha256[i]) utils::download.file(gm$url[i], d, mode = "wb", quiet = TRUE); gm$observed_sha256[i] <- sha() }
  gm$match <- gm$observed_sha256 == gm$sha256; utils::write.csv(gm, file.path(paths$out, "proj_grid_check.csv"), row.names = FALSE); stopifnot(all(gm$match)); gm
}

# Provider snapshots and review packages (tests/logic/fixtures_phase3a.csv and fixtures_phase4.csv): split archives reassembled, members extracted, checksums recorded
hg_fetch_inputs <- function(paths, s, only = NULL) {   # only: optional regular expression on target paths
  lg <- file.path(paths$root, "tests", "logic"); fs <- file.path(lg, c("fixtures_phase3a.csv", "fixtures_phase4.csv", "fixtures_phase6.csv")); fs <- fs[file.exists(fs)]
  pa <- do.call(rbind, lapply(fs, function(f) utils::read.csv(f, colClasses = "character")))
  pa <- pa[!duplicated(paste(pa$target, pa$snapshot_name, pa$member)), ]; if (!is.null(only)) pa <- pa[grepl(only, pa$target), ]
  frozen <- utils::read.csv(file.path(paths$root, "manifests", "frozen_inputs.csv"), colClasses = "character"); roots <- c(fixtures = paths$fixtures, snapshots = paths$snap)
  ls <- googledrive::drive_ls(googledrive::as_id(s$snapshot_folder)); ls$id <- as.character(ls$id)
  snapshot <- function(name) { w <- file.path(paths$inputs, name); if (file.exists(w)) return(w)
    k <- which(ls$name == name); if (!length(k)) k <- which(startsWith(ls$name, paste0(name, ".part"))); k <- k[order(ls$name[k])]; if (!length(k)) stop("Snapshot not found: ", name)
    l <- file.path(paths$inputs, ls$name[k]); for (j in seq_along(k)) googledrive::drive_download(googledrive::as_id(ls$id[k[j]]), l[j], overwrite = TRUE)
    if (length(k) > 1) { system(paste("cat", paste(shQuote(l), collapse = " "), ">", shQuote(w))); unlink(l) }; w }
  for (i in seq_len(nrow(pa))) { d <- file.path(roots[[pa$root[i]]], pa$target[i]); dir.create(if (pa$member[i] == "*") d else dirname(d), recursive = TRUE, showWarnings = FALSE)
    if (pa$member[i] != "*" && file.exists(d)) next
    if (pa$kind[i] == "drive") { googledrive::drive_download(googledrive::as_id(pa$drive_file_id[i]), d, overwrite = TRUE); next }
    if (pa$kind[i] == "url") { z <- frozen$drive_file_id[match(pa$target[i], frozen$target)]   # frozen Drive copy first, provider URL as fallback
      if (!is.na(z) && nzchar(z) && !inherits(try(googledrive::drive_download(googledrive::as_id(z), d, overwrite = TRUE), silent = TRUE), "try-error")) next
      for (a in 1:3) if (!inherits(try(utils::download.file(pa$url[i], d, mode = "wb", quiet = TRUE), silent = TRUE), "try-error")) break; next }
    src <- snapshot(pa$snapshot_name[i])
    if (pa$member[i] == "") file.copy(src, d, overwrite = TRUE) else if (pa$member[i] == "*") utils::unzip(src, exdir = d)
    else { utils::unzip(src, files = pa$member[i], exdir = paths$inputs); file.rename(file.path(paths$inputs, pa$member[i]), d) } }
  pa$path <- file.path(roots[pa$root], pa$target); pa$present <- file.exists(pa$path); f <- pa$present & !dir.exists(pa$path)
  pa$observed_sha256 <- NA_character_; pa$observed_sha256[f] <- hg_sha256(pa$path[f]); pa$observed_md5 <- NA_character_; pa$observed_md5[f] <- hg_md5(pa$path[f])
  pa$check <- ifelse(!pa$present, "missing", ifelse(pa$sha256 != "" & !is.na(pa$observed_sha256), ifelse(pa$observed_sha256 == pa$sha256, "sha256_match", "sha256_mismatch"),
                     ifelse(pa$md5 != "" & !is.na(pa$observed_md5), ifelse(pa$observed_md5 == pa$md5, "md5_match", "md5_mismatch"), "recorded_first_observation")))
  utils::write.csv(pa[setdiff(names(pa), "path")], file.path(paths$out, "input_check.csv"), row.names = FALSE); unlink(list.files(paths$inputs, full.names = TRUE))
  if (any(grepl("mismatch|missing", pa$check))) stop("Inputs missing or changed: ", paste(pa$target[grepl("mismatch|missing", pa$check)], collapse = ", ")); pa
}

# Resumable store: a tarball in HazardGraph_rebuild_runs/pipeline_store, named by profile (restored before the run, saved after each stage)
hg_store_name <- function(profile) paste0("hg_store_", profile, ".tar.gz")
hg_store_folder <- function(s) { l <- googledrive::drive_ls(googledrive::as_id(s$runs_folder)); k <- l$id[l$name == "pipeline_store"]
  if (length(k)) as.character(k[1]) else as.character(googledrive::drive_mkdir("pipeline_store", path = googledrive::as_id(s$runs_folder))$id) }
hg_store_restore <- function(s, paths, profile) {
  l <- googledrive::drive_ls(googledrive::as_id(hg_store_folder(s))); k <- which(l$name == hg_store_name(profile)); if (!length(k) || file.exists(file.path(paths$store, "meta", "meta"))) return(FALSE)
  t <- file.path(paths$inputs, hg_store_name(profile)); googledrive::drive_download(googledrive::as_id(l$id[k[1]]), t, overwrite = TRUE)
  utils::untar(t, exdir = dirname(paths$store)); unlink(t); TRUE
}
hg_store_save <- function(s, paths, profile) {
  t <- file.path(paths$inputs, hg_store_name(profile)); old <- setwd(dirname(paths$store)); on.exit(setwd(old)); utils::tar(t, basename(paths$store), compression = "gzip")
  googledrive::drive_upload(t, path = googledrive::as_id(hg_store_folder(s)), name = basename(t), overwrite = TRUE); unlink(t); invisible(TRUE)
}

# Run the pipeline: profile, optional subset of targets, publication of reports; stages are saved to Drive so an interrupted session resumes
# mode = "delta": release names a history release (Drive file name or local path), storms the new or revised storms, options an RDS of corrected
# historical candidate options; only affected storms are recomputed. Releases from full runs are uploaded to HazardGraph_rebuild_runs/history_releases.
hg_run <- function(profile = "tx_independent_2004_2024", targets = NULL, publish = FALSE, resume = TRUE, s = hg_run_settings(), paths = hg_run_paths(), drive = requireNamespace("googledrive", quietly = TRUE) && googledrive::drive_has_token(),
                   mode = "full", release = NULL, storms = character(), options = NULL, hurdat = NULL) {
  run_id <- format(Sys.time(), "pipeline_%Y%m%dT%H%M%SZ", tz = "UTC"); commit <- tryCatch(system2("git", c("-C", paths$root, "rev-parse", "HEAD"), stdout = TRUE), error = function(e) "")
  if (mode == "delta") { on.exit(Sys.setenv(HG_MODE = "full"), add = TRUE); paths$store <- paste0(paths$store, "_delta_", format(Sys.time(), "%H%M%S")); paths$reports <- file.path(paths$reports, "delta"); dir.create(paths$reports, recursive = TRUE, showWarnings = FALSE); rel <- if (file.exists(release %||% "")) release else hg_release_get(s, paths, release)
    Sys.setenv(HG_RELEASE_FILE = rel, HG_DELTA_STORMS = paste(storms, collapse = ","), HG_DELTA_OPTIONS = options %||% ""); resume <- FALSE; s$stages <- list(delta = "release", reporting = "report_manifest") }
  if (!is.null(hurdat)) Sys.setenv(HG_HURDAT = hurdat)
  Sys.setenv(HG_MODE = mode, HG_RELEASE_DIR = paths$release, HG_ROOT = paths$root, HG_PROFILE = profile, HG_SNAPSHOTS = paths$snap, HG_FIXTURES = paths$fixtures, HG_REPORTS = paths$reports, HG_RUN_ID = run_id, HG_COMMIT = commit[1],
             HG_PROJ_GRIDS = paths$grids, HG_PROJ_GRIDS_MANIFEST = file.path(paths$root, "manifests", "proj_grids.csv"), LC_ALL = "C.UTF-8")
  cfg <- hg_config(profile); hg_proj_network(FALSE); hg_proj_grids(paths$grids, utils::read.csv(file.path(paths$root, "manifests", "proj_grids.csv"), colClasses = "character"))   # grids pinned before any transformation
  ps <- hg_proj_state(); hg_log(paths, "Run ", run_id, " (", profile, ", commit ", substr(commit[1], 1, 7), "); PROJ ", ps$proj, ", grid service ", ps$network)
  if (resume && drive && hg_store_restore(s, paths, profile)) hg_log(paths, "Store restored from Drive")
  if (resume && drive) { last <- Sys.time(); options(hg.checkpoint = function() if (difftime(Sys.time(), last, units = "mins") > s$checkpoint_minutes) {
    tryCatch(hg_store_save(s, paths, profile), error = function(e) hg_log(paths, "Checkpoint upload failed: ", conditionMessage(e))); last <<- Sys.time() }); on.exit(options(hg.checkpoint = NULL), add = TRUE) }
  script <- file.path(paths$root, "_targets.R"); t0 <- Sys.time()
  stages <- if (is.null(targets)) s$stages else list(selected = targets)
  for (n in names(stages)) { t1 <- Sys.time()
    r <- tryCatch({ targets::tar_make(names = tidyselect::any_of(stages[[n]]), script = script, store = paths$store, callr_function = NULL, envir = globalenv(), reporter = if (utils::packageVersion("targets") >= "1.10.1.9010") "timestamp" else "summary"); "ok" }, error = function(e) conditionMessage(e))
    if (resume && drive) tryCatch(hg_store_save(s, paths, profile), error = function(e) hg_log(paths, "Store upload failed: ", conditionMessage(e)))
    hg_log(paths, "Stage ", n, ": ", r, " (", round(as.numeric(difftime(Sys.time(), t1, units = "mins")), 1), " min)"); if (r != "ok") stop("Stage ", n, " failed: ", r) }
  meta <- targets::tar_meta(store = paths$store, fields = c("name", "type", "parent", "seconds", "bytes", "error"), complete_only = FALSE)
  prog <- targets::tar_progress(store = paths$store); out <- targets::tar_outdated(script = script, store = paths$store, callr_function = NULL, envir = globalenv())
  utils::write.csv(as.data.frame(meta), file.path(paths$reports, "targets_meta.csv"), row.names = FALSE)
  writeLines(c("# Pipeline dependency graph", "", "Generated by `targets::tar_mermaid()` from `_targets.R`.", "", "```mermaid", targets::tar_mermaid(script = script, store = paths$store, targets_only = TRUE, callr_function = NULL, envir = globalenv()), "```"),
             file.path(paths$reports, "pipeline_graph.md"))
  v <- if (file.exists(file.path(paths$out, "packages.csv"))) utils::read.csv(file.path(paths$out, "packages.csv"), colClasses = "character") else NULL
  if (!is.null(v)) hg_lockfile(v[v$package %in% c(s$packages, "targets", "tarchetypes", "sf", "terra", "readr", "lpSolve", "googledrive", "amadeus", "stormwindmodel", "weathermetrics", "igraph", "data.table", "dplyr"), ], s, file.path(paths$reports, "renv.lock"))
  man <- list(run_id = run_id, profile = profile, commit = commit[1], r_version = as.character(getRversion()), proj = ps, started_utc = format(t0, tz = "UTC"), minutes = round(as.numeric(difftime(Sys.time(), t0, units = "mins")), 1),
              mode = mode, store = paths$store, release = list.files(paths$release, "^hg_release_.*\\.rds$", full.names = TRUE), targets = length(unique(meta$name[meta$type %in% c("stem", "pattern")])), branches = sum(meta$type == "branch"), built_this_run = sum(prog$progress %in% c("built", "completed")),
              skipped_this_run = sum(prog$progress == "skipped"), errored = sum(prog$progress == "errored"), outdated_after_run = length(out), seconds_total = sum(meta$seconds, na.rm = TRUE), store_bytes = sum(meta$bytes, na.rm = TRUE))
  writeLines(jsonlite::toJSON(man, auto_unbox = TRUE, pretty = TRUE), file.path(paths$reports, "run_manifest.json")); hg_log(paths, "Targets: ", man$targets, " (", man$branches, " branches), outdated after run: ", man$outdated_after_run)
  if (drive) for (f in list.files(paths$release, "^hg_release_.*\\.(rds|csv)$", full.names = TRUE)) hg_release_put(s, f)   # private: facility-level
  if (publish && drive) hg_publish(s, paths, run_id)
  invisible(man)
}

# Publish the reports directory (tables/, figures/, bibliography, QA, manifests) and the run files to HazardGraph_rebuild_runs/<run id>
hg_publish <- function(s, paths, run_id = Sys.getenv("HG_RUN_ID")) {
  d <- googledrive::drive_mkdir(run_id, path = googledrive::as_id(s$runs_folder)); subs <- list()
  for (f in list.files(paths$reports, recursive = TRUE, full.names = TRUE)) { sub <- dirname(sub(paste0("^", paths$reports, "/?"), "", f))
    mk <- function(x) if (x == ".") d else { if (is.null(subs[[x]])) subs[[x]] <<- googledrive::drive_mkdir(basename(x), path = mk(dirname(x))); subs[[x]] }; dest <- mk(sub)
    googledrive::drive_upload(f, path = dest, name = basename(f), overwrite = TRUE) }
  for (f in list.files(paths$out, full.names = TRUE)) googledrive::drive_upload(f, path = d, name = basename(f), overwrite = TRUE)
  hg_log(paths, "Published to HazardGraph_rebuild_runs/", run_id); invisible(d)
}

# Freeze every input that a run would otherwise download from a provider URL: copy it, check it, store it in HazardGraph_rebuild_runs/frozen_inputs
hg_freeze_inputs <- function(paths, s, only = NULL) {   # only: optional regular expression on target paths
  lg <- file.path(paths$root, "tests", "logic"); fs <- file.path(lg, c("fixtures_phase3a.csv", "fixtures_phase4.csv", "fixtures_phase6.csv"))
  pa <- do.call(rbind, lapply(fs[file.exists(fs)], function(f) utils::read.csv(f, colClasses = "character")))
  pa <- pa[pa$kind == "url" & !duplicated(pa$target), ]; fx <- utils::read.csv(file.path(lg, "fixtures.csv"), colClasses = "character"); fx <- fx[fx$source == "github", ]
  x <- rbind(data.frame(target = pa$target, url = pa$url, md5 = pa$md5), data.frame(target = fx$fixture_path, url = fx$url, md5 = fx$md5)); if (!is.null(only)) x <- x[grepl(only, x$target), ]
  l <- googledrive::drive_ls(googledrive::as_id(s$runs_folder)); k <- l$id[l$name == "frozen_inputs"]
  fid <- if (length(k)) googledrive::as_id(k[1]) else googledrive::as_id(googledrive::drive_mkdir("frozen_inputs", path = googledrive::as_id(s$runs_folder))$id)
  have <- googledrive::drive_ls(fid); x$drive_name <- gsub("/", "__", x$target); x$drive_file_id <- ""; x$sha256 <- ""; x$bytes <- NA_real_; x$check <- ""
  for (i in seq_len(nrow(x))) { f <- file.path(paths$inputs, x$drive_name[i])
    ok <- FALSE; for (a in 1:3) if (!inherits(try(utils::download.file(x$url[i], f, mode = "wb", quiet = TRUE), silent = TRUE), "try-error")) { ok <- TRUE; break }
    if (!ok) { x$check[i] <- "download_failed"; next }
    m <- unname(tools::md5sum(f)); x$check[i] <- if (x$md5[i] == "") "recorded_first_observation" else if (m == x$md5[i]) "md5_match" else "md5_mismatch"
    x$sha256[i] <- hg_sha256(f); x$bytes[i] <- file.size(f); if (x$md5[i] == "") x$md5[i] <- m
    j <- which(have$name == x$drive_name[i]); d <- if (length(j)) googledrive::drive_update(googledrive::as_id(have$id[j[1]]), media = f) else googledrive::drive_upload(f, path = fid, name = x$drive_name[i])
    x$drive_file_id[i] <- as.character(d$id); unlink(f) }
  x$frozen_utc <- format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"); utils::write.csv(x, file.path(paths$out, "frozen_inputs.csv"), row.names = FALSE); x
}

# History releases in HazardGraph_rebuild_runs/history_releases (private)
hg_release_folder <- function(s) { l <- googledrive::drive_ls(googledrive::as_id(s$runs_folder)); k <- l$id[l$name == "history_releases"]
  if (length(k)) googledrive::as_id(k[1]) else googledrive::as_id(googledrive::drive_mkdir("history_releases", path = googledrive::as_id(s$runs_folder))$id) }
hg_release_put <- function(s, f) { d <- hg_release_folder(s); if (!basename(f) %in% googledrive::drive_ls(d)$name) googledrive::drive_upload(f, path = d, name = basename(f)); invisible(f) }
hg_release_get <- function(s, paths, name) { l <- googledrive::drive_ls(hg_release_folder(s)); n <- if (grepl("\\.rds$", name)) name else paste0("hg_release_", name, ".rds")
  k <- which(l$name == n); if (!length(k)) stop("History release not found: ", n); p <- file.path(paths$release, n); dir.create(paths$release, showWarnings = FALSE)
  googledrive::drive_download(googledrive::as_id(l$id[k[1]]), p, overwrite = TRUE); p }

# Cross-state assembly (aggregate outputs only): latest full run per profile, delta checks recomputed from each saved store with the current code,
# cross-state headline and cohort tables, one package uploaded to the runs folder
hg_latest_runs <- function(s, profiles) {
  l <- googledrive::drive_ls(googledrive::as_id(s$runs_folder)); l <- l[grepl("^pipeline_", l$name), ]; l <- l[order(l$name, decreasing = TRUE), ]; out <- list()
  for (i in seq_len(nrow(l))) { f <- googledrive::drive_ls(googledrive::as_id(l$id[i])); k <- which(f$name == "run_manifest.json"); if (!length(k)) next
    t <- tempfile(fileext = ".json"); googledrive::drive_download(googledrive::as_id(f$id[k[1]]), t, overwrite = TRUE); m <- jsonlite::fromJSON(t)
    if (m$profile %in% profiles && is.null(out[[m$profile]]) && identical(m$mode %||% "full", "full")) out[[m$profile]] <- list(run_id = l$name[i], id = l$id[i], manifest = m)
    if (all(profiles %in% names(out))) break }
  if (length(miss <- setdiff(profiles, names(out)))) stop("No published full run for: ", paste(miss, collapse = ", ")); out[profiles]
}
hg_drive_get <- function(id, dir) {   # one run folder, recursively, without its delta subfolder
  dir.create(dir, recursive = TRUE, showWarnings = FALSE); f <- googledrive::drive_ls(googledrive::as_id(id))
  for (i in seq_len(nrow(f))) if (f$drive_resource[[i]]$mimeType == "application/vnd.google-apps.folder") { if (f$name[i] != "delta") hg_drive_get(f$id[i], file.path(dir, f$name[i])) } else
    googledrive::drive_download(googledrive::as_id(f$id[i]), file.path(dir, f$name[i]), overwrite = TRUE)
  invisible(dir)
}
hg_assemble <- function(profiles, s = hg_run_settings(), paths = hg_run_paths(), tri_freeze = "^zenodo/US_20(05|12|14|17|21)[.]zip$") {
  for (d in c(paths$out, paths$inputs)) dir.create(d, recursive = TRUE, showWarnings = FALSE)
  runs <- hg_latest_runs(s, profiles); pk <- file.path(paths$out, "phase6_package"); unlink(pk, recursive = TRUE); dir.create(pk, recursive = TRUE); rows <- list(); tests <- list(); coh <- list()
  for (p in profiles) { r <- runs[[p]]; cfg <- hg_config(p); lab <- cfg$profile$report_label; d <- file.path(pk, lab); hg_drive_get(r$id, d); hg_log(paths, "Fetched ", r$run_id, " (", p, ")")
    ps <- paths; ps$store <- file.path(paths$out, "stores", p, "hg_store"); dir.create(dirname(ps$store), recursive = TRUE, showWarnings = FALSE); hg_store_restore(s, ps, p)
    Sys.setenv(HG_PROFILE = p, HG_MODE = "full", HG_ROOT = paths$root); sys.source(file.path(paths$root, "_targets.R"), envir = globalenv())
    g <- function(n) targets::tar_read_raw(n, store = ps$store)
    dc <- hg_tg_delta_check(g("history"), g("history_candidates"), g("periods"), g("cohort"), g("env"), g("catalog"), g("environment"), g("cert_storm"), g("storm_ids"), g("P"))
    utils::write.csv(dc, file.path(d, "tables", paste0(lab, "_delta_check.csv")), row.names = FALSE)
    tp <- utils::read.csv(file.path(d, "test_pipeline.csv")); k <- grepl("corrected records", tp$check); tp$passed[k] <- all(dc$passed); tp$detail[k] <- if (all(dc$passed)) "recomputed from the saved store" else paste(dc$check[!dc$passed], collapse = "; ")
    utils::write.csv(tp, file.path(d, "test_pipeline.csv"), row.names = FALSE); tests[[p]] <- cbind(state = cfg$profile$state_abbr, run = r$run_id, commit = substr(r$manifest$commit, 1, 7), tp)
    h <- utils::read.csv(file.path(d, "tables", paste0(lab, "_headline_findings.csv"))); rows[[p]] <- cbind(state = cfg$profile$state_abbr, h[h$cohort == lab, ])   # the 12-storm regression rows stay in the state tables
    co <- g("cohort"); lim <- file.path(d, "tables", paste0(lab, "_limitations.csv")); lm <- if (file.exists(lim)) utils::read.csv(lim) else data.frame(target_storm = character(), message = character())
    ce <- g("cert")$certification; ce <- ce[ce$weighting == cfg$profile$scoring$certification$primary & ce$beta == 1, ]
    coh[[p]] <- data.frame(state = cfg$profile$state_abbr, run = r$run_id, storms = nrow(co), storm_days = sum(co$days), first = min(as.character(co$start_date)), last = max(as.character(co$end_date)),
                           facility_storm_rows = nrow(g("env")), certified_storms = length(unique(ce$target_storm)), storms_without_exact_turnover = length(unique(lm$target_storm[grepl("State pairs", lm$message)])),
                           storms_over_enumeration_cap = length(unique(lm$target_storm[grepl("state expansion", lm$message)])), delta_checks_pass = all(dc$passed)) }
  H <- do.call(rbind, rows); W <- stats::reshape(H[c("state", "headline", "finding", "formulation", "numerator", "denominator", "value")], idvar = c("headline", "finding", "formulation"), timevar = "state", direction = "wide")
  dir.create(file.path(pk, "cross_state"), showWarnings = FALSE)
  utils::write.csv(W, file.path(pk, "cross_state", "headline_findings_by_state.csv"), row.names = FALSE); utils::write.csv(do.call(rbind, coh), file.path(pk, "cross_state", "cohorts_by_state.csv"), row.names = FALSE)
  utils::write.csv(do.call(rbind, tests), file.path(pk, "cross_state", "tests_by_state.csv"), row.names = FALSE)
  if (!is.null(tri_freeze)) { fr <- hg_freeze_inputs(paths, s, tri_freeze); m <- utils::read.csv(file.path(paths$root, "manifests", "frozen_inputs.csv"), colClasses = "character"); fr[] <- lapply(fr, as.character)
    utils::write.csv(rbind(m[!m$target %in% fr$target, ], fr[names(m)]), file.path(pk, "frozen_inputs.csv"), row.names = FALSE) }
  t <- file.path(paths$out, format(Sys.time(), "phase6_package_%Y%m%dT%H%M%SZ.tar.gz", tz = "UTC")); old <- setwd(paths$out); on.exit(setwd(old)); utils::tar(t, "phase6_package", compression = "gzip")
  up <- googledrive::drive_upload(t, path = googledrive::as_id(s$runs_folder), name = basename(t)); hg_log(paths, "Package ", basename(t), " (", round(file.size(t) / 1e6, 1), " MB) uploaded: ", up$id)
  list(file = t, id = up$id, cohorts = do.call(rbind, coh), tests = do.call(rbind, tests))
}

# Locate the repository root and detect the execution environment
hg_root <- function(start = getwd()) {
  root <- Sys.getenv("HG_ROOT", "")
  if (nzchar(root)) return(normalizePath(root, mustWork = TRUE))
  dir <- normalizePath(start, mustWork = TRUE)
  repeat {
    if (file.exists(file.path(dir, "config", "study.yml"))) return(dir)
    if (file.exists(file.path(dir, "reproducible", "config", "study.yml"))) return(file.path(dir, "reproducible"))
    up <- dirname(dir)
    if (identical(up, dir)) stop("Cannot locate reproducible/config/study.yml; set HG_ROOT")
    dir <- up
  }
}

hg_is_colab <- function() nzchar(Sys.getenv("COLAB_RELEASE_TAG")) || dir.exists("/content/sample_data")

# Load the study configuration and merge universal settings with one profile
hg_config <- function(profile, root = hg_root()) {
  cfg <- yaml::read_yaml(file.path(root, "config", "study.yml"))
  if (!profile %in% names(cfg$profiles)) stop("Unknown profile: ", profile, "; available: ", paste(names(cfg$profiles), collapse = ", "))
  pr <- cfg$profiles[[profile]]; seen <- profile
  while (!is.null(pr$extends)) { b <- pr$extends; if (b %in% seen || !b %in% names(cfg$profiles)) stop("Profile ", profile, " extends an unknown or circular profile: ", b)   # a state profile inherits a base profile
    seen <- c(seen, b); pr$extends <- NULL; pr <- utils::modifyList(cfg$profiles[[b]], pr) }
  out <- list(name = profile, root = root, universal = cfg$universal, profile = pr)
  hg_validate_config(out)
}

hg_validate_config <- function(cfg) {
  u <- cfg$universal; p <- cfg$profile
  checks <- c(
    crs = all(c(u$crs$projected_epsg, u$crs$geographic_epsg) == as.integer(c(u$crs$projected_epsg, u$crs$geographic_epsg))),
    seed = length(u$random_seed) == 1 && u$random_seed == as.integer(u$random_seed),
    amadeus_commit = grepl("^[0-9a-f]{40}$", u$runtime$amadeus_commit),
    buffers = is.null(p$buffers_m) || (all(p$buffers_m > 0) && !is.unsorted(p$buffers_m, strictly = TRUE)),
    storms = is.null(p$storms) || all(grepl("^AL[0-9]{6}$", vapply(p$storms, `[[`, "", "id"))),
    storm_id = is.null(p$storm_id) || grepl("^AL[0-9]{6}$", p$storm_id),
    years = is.null(p$years) || (length(p$years) == 2 && p$years[1] <= p$years[2]),
    protected = length(u$storage$protected_drive_prefixes) > 0)
  if (!all(checks)) stop("Invalid configuration: ", paste(names(checks)[!checks], collapse = ", "))
  cfg
}

# Build consistent local paths outside the source repository and the research Drive folders
hg_paths <- function(cfg, base = Sys.getenv("HG_DATA", "")) {
  if (!nzchar(base)) base <- if (hg_is_colab()) cfg$universal$storage$data_root_colab else cfg$universal$storage$data_root_local
  base <- path.expand(base)
  if (startsWith(normalizePath(base, mustWork = FALSE), normalizePath(cfg$root, mustWork = FALSE))) stop("Data root must be outside the repository")
  p <- list(base = base, cache = file.path(base, "cache"), raw = file.path(base, "raw"), work = file.path(base, "work", cfg$name),
            outputs = file.path(base, "outputs", cfg$name), manifests = file.path(base, "manifests"), evidence = file.path(base, "evidence_private"))
  invisible(lapply(p, dir.create, recursive = TRUE, showWarnings = FALSE))
  p
}

# Report R, operating system, spatial library and command availability against configured expectations
hg_runtime_report <- function(cfg) {
  rt <- cfg$universal$runtime
  os <- if (file.exists("/etc/os-release")) readLines("/etc/os-release", warn = FALSE) else character()
  codename <- sub("^VERSION_CODENAME=", "", grep("^VERSION_CODENAME=", os, value = TRUE))
  gdal <- if (requireNamespace("sf", quietly = TRUE)) unname(sf::sf_extSoftVersion()["GDAL"]) else NA_character_
  cmds <- vapply(rt$system_commands, function(x) nzchar(Sys.which(x)), logical(1))
  r <- data.frame(
    check = c("r_version", "os_codename", "gdal_version", paste0("command_", names(cmds))),
    expected = c(rt$r_version, rt$os_codename, rt$gdal_version, rep("present", length(cmds))),
    observed = c(as.character(getRversion()), if (length(codename)) codename else NA, gdal, ifelse(cmds, "present", "missing")), stringsAsFactors = FALSE)
  r$status <- ifelse(!is.na(r$observed) & r$expected == r$observed, "PASS", "MISMATCH")
  r
}

# Verify packages without installing them
hg_check_packages <- function(cfg, groups = names(cfg$universal$runtime$packages), required = c("core", "spatial")) {
  pk <- cfg$universal$runtime$packages[groups]
  rows <- do.call(rbind, lapply(names(pk), function(g) {
    ok <- vapply(pk[[g]], requireNamespace, logical(1), quietly = TRUE)
    ver <- vapply(pk[[g]], function(x) if (requireNamespace(x, quietly = TRUE)) as.character(utils::packageVersion(x)) else NA_character_, "")
    data.frame(group = g, package = pk[[g]], installed = ok, version = ver, stringsAsFactors = FALSE)
  }))
  missing <- rows$package[!rows$installed & rows$group %in% required]
  if (length(missing)) stop("Required packages missing: ", paste(missing, collapse = ", "), ". Install them during environment setup, not in scientific functions.")
  rows
}

# Read the runtime archive manifest and decide whether the archive is compatible
hg_archive_check <- function(cfg, archive) {
  rt <- cfg$universal$runtime
  tmp <- tempfile(); dir.create(tmp); on.exit(unlink(tmp, recursive = TRUE))
  members <- utils::unzip(archive, list = TRUE)$Name
  if (!rt$archive_manifest_member %in% members) return(list(compatible = FALSE, reason = "manifest missing", manifest = NULL))
  utils::unzip(archive, files = rt$archive_manifest_member, exdir = tmp, junkpaths = TRUE)
  m <- readRDS(file.path(tmp, basename(rt$archive_manifest_member)))
  os <- sub("^VERSION_CODENAME=", "", grep("^VERSION_CODENAME=", m$os_release, value = TRUE))
  issues <- c(r_version = m$r_version != as.character(getRversion()), r_expected = m$r_version != rt$r_version,
              os = !identical(os, rt$os_codename), amadeus = !identical(m$amadeus_commit, rt$amadeus_commit),
              platform = m$platform != R.version$platform)
  list(compatible = !any(issues), reason = paste(names(issues)[issues], collapse = ";"), manifest = m,
       packages = data.frame(package = names(m$packages), version = unname(m$packages), stringsAsFactors = FALSE))
}

# Restore the saved library only after its manifest matches this runtime
hg_restore_archive <- function(cfg, archive, lib = path.expand(cfg$universal$runtime$archive_library)) {
  chk <- hg_archive_check(cfg, archive)
  if (!chk$compatible) stop("Runtime archive rejected: ", chk$reason)
  if (!"amadeus" %in% chk$packages$package) stop("Runtime archive manifest does not list amadeus")
  tmp <- tempfile(); on.exit(unlink(tmp, recursive = TRUE)); utils::unzip(archive, exdir = tmp)
  dir.create(lib, recursive = TRUE, showWarnings = FALSE)
  file.copy(list.files(file.path(tmp, dirname(cfg$universal$runtime$archive_manifest_member)), full.names = TRUE), lib, recursive = TRUE, overwrite = TRUE)
  inst <- vapply(chk$packages$package, function(p) tryCatch(as.character(utils::packageVersion(p, lib.loc = lib)), error = function(e) NA_character_), "")
  bad <- chk$packages$package[is.na(inst) | inst != chk$packages$version]
  if (length(bad)) stop("Restored library does not match its manifest: ", paste(utils::head(bad, 10), collapse = ", "))
  .libPaths(unique(c(lib, .libPaths())))
  message("Runtime archive restored and verified: ", nrow(chk$packages), " packages")
  invisible(chk)
}

# Authenticate Google Drive with a token cache outside the repository
hg_drive_auth <- function(cfg, email = NULL, cache = file.path(path.expand("~"), ".cache", "gargle")) {
  if (!requireNamespace("googledrive", quietly = TRUE)) stop("googledrive is required for Drive access")
  if (startsWith(normalizePath(cache, mustWork = FALSE), normalizePath(cfg$root, mustWork = FALSE))) stop("Token cache must be outside the repository")
  options(gargle_oauth_cache = cache)
  if (!googledrive::drive_has_token()) googledrive::drive_auth(email = email, cache = cache, use_oob = hg_is_colab())
  invisible(googledrive::drive_user())
}

# Fix the random-number generator for a named analysis stream
hg_seed <- function(cfg, stream = "default") {
  k <- cfg$universal$rng_kind
  RNGkind(kind = k[1], normal.kind = k[2], sample.kind = k[3])
  offset <- if (stream == "default") 0L else sum(utf8ToInt(stream))
  set.seed(cfg$universal$random_seed + offset)
  invisible(cfg$universal$random_seed + offset)
}

# Pinned transformation grids: verified local copies replace the PROJ grid service, so results do not depend on a live host.
# Call once at session start, before any coordinate transformation: GDAL keeps the transformation it first builds for a pair of CRS for the rest of the process.
# The path is set through GDAL, which sf and terra share; terra's own setter (to at least 1.8-5) writes past the end of its path array and is not called.
hg_proj_grids <- function(dir, manifest) {
  f <- file.path(dir, manifest$grid); miss <- !file.exists(f)
  if (any(miss)) stop("Pinned PROJ grids missing: ", paste(manifest$grid[miss], collapse = ", "))
  bad <- hg_sha256(f) != manifest$sha256
  if (any(bad)) stop("Pinned PROJ grids fail their checksum: ", paste(manifest$grid[bad], collapse = ", "))
  dir <- normalizePath(dir); was <- getOption("hg.proj_grids")
  if (!is.null(was) && !identical(was, dir)) stop("PROJ grids are already pinned from ", was, " in this session")
  sf::sf_proj_search_paths(unique(c(dir, sf::sf_proj_search_paths()))); options(hg.proj_grids = dir)
  invisible(f)
}

# PROJ library, database and grid state of the session, for the runtime record and the pinned-configuration test
hg_proj_state <- function() {
  db <- file.path(sf::sf_proj_search_paths(), "proj.db"); db <- db[file.exists(db)][1]
  list(proj = unname(sf::sf_extSoftVersion()["PROJ"]), proj_db = db, proj_db_sha256 = if (is.na(db)) NA_character_ else hg_sha256(db),
       network = sf::sf_proj_network(), grids = getOption("hg.proj_grids", ""), search_paths = sf::sf_proj_search_paths())
}

# PROJ grid downloads change coordinate transformations; the network state is fixed explicitly for sf and terra
hg_proj_network <- function(enable = FALSE) {
  sf::sf_proj_network(enable)
  f <- if (requireNamespace("terra", quietly = TRUE)) get0("_terra_PROJ_network", envir = asNamespace("terra")) else NULL
  if (!is.null(f)) .Call(f, enable, "")
  invisible(c(sf = sf::sf_proj_network(), terra_set = !is.null(f)))
}

# Initialise a run context; scientific functions receive this context and never install software
hg_init <- function(profile, root = hg_root(), auth = FALSE, groups = c("core", "spatial"), proj_grids = Sys.getenv("HG_PROJ_GRIDS")) {
  cfg <- hg_config(profile, root)
  ctx <- list(cfg = cfg, paths = hg_paths(cfg), runtime = hg_runtime_report(cfg),
              packages = hg_check_packages(cfg, groups, required = groups), started_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"))
  if (auth) ctx$drive_user <- hg_drive_auth(cfg)
  ctx$proj_network <- hg_proj_network(isTRUE(cfg$universal$runtime$proj_network))
  if (nzchar(proj_grids)) hg_proj_grids(proj_grids, utils::read.csv(file.path(root, cfg$universal$runtime$proj$grids_manifest), colClasses = "character"))
  ctx$proj <- hg_proj_state()
  hg_seed(cfg)
  message("Initialised profile ", profile, " (", sum(ctx$runtime$status != "PASS"), " runtime mismatches)")
  ctx
}

# Record the observed environment for lockfile generation and run reports
hg_environment_record <- function(ctx, path = file.path(ctx$paths$manifests, "environment.csv")) {
  ip <- utils::installed.packages()[, c("Package", "Version", "LibPath")]
  env <- data.frame(item = c("R", "platform", ip[, "Package"]), version = c(as.character(getRversion()), R.version$platform, ip[, "Version"]),
                    source = c("runtime", "runtime", ip[, "LibPath"]), recorded_utc = ctx$started_utc, stringsAsFactors = FALSE)
  utils::write.csv(env, path, row.names = FALSE)
  invisible(path)
}

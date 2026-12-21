# Source registry and frozen snapshot registry
hg_sources <- function(root = hg_root()) {
  s <- utils::read.csv(file.path(root, "config", "sources.csv"), colClasses = "character", check.names = FALSE)
  s$params <- lapply(s$adapter_params, jsonlite::fromJSON, simplifyVector = TRUE)
  s
}

hg_snapshots <- function(ctx, include_local = TRUE) {
  s <- utils::read.csv(file.path(ctx$cfg$root, "manifests", "source_snapshots.csv"), colClasses = "character", na.strings = "")
  local <- file.path(ctx$paths$manifests, "source_snapshots_local.csv")
  if (include_local && file.exists(local)) s <- rbind(s, utils::read.csv(local, colClasses = "character", na.strings = "")[names(s)])
  s
}

hg_snapshot <- function(ctx, source_id, file_pattern = NULL, snapshot_id = NULL) {
  s <- hg_snapshots(ctx)
  s <- s[s$source_id == source_id, , drop = FALSE]
  keep <- if (!is.null(snapshot_id)) s$snapshot_id == snapshot_id else s$status == "frozen_reference" & grepl(if (is.null(file_pattern)) "" else file_pattern, s$file_name)
  s <- s[keep, , drop = FALSE]
  if (nrow(s) != 1) stop(source_id, ": expected one registered snapshot, found ", nrow(s), if (!is.null(file_pattern)) paste0(" for pattern ", file_pattern))
  s
}

# Retry wrapper with failure reporting
hg_retry <- function(fun, times = 4, wait = 5, label = "request") {
  err <- NULL
  for (i in seq_len(times)) {
    out <- tryCatch(fun(), error = function(e) { err <<- conditionMessage(e); NULL })
    if (!is.null(out)) return(out)
    if (i < times) Sys.sleep(wait * i)
  }
  stop(label, " failed after ", times, " attempts: ", err)
}

hg_query_string <- function(query) {
  if (!length(query)) return("")
  q <- unlist(lapply(names(query), function(k) paste0(utils::URLencode(k, reserved = TRUE), "=", utils::URLencode(as.character(query[[k]]), reserved = TRUE))))
  paste0("?", paste(q, collapse = "&"))
}

# Generic HTTP download into a temporary file, then atomic rename
hg_fetch_http <- function(url, dest, query = list(), times = 4, min_bytes = 1) {
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  full <- paste0(url, hg_query_string(query))
  tmp <- tempfile(tmpdir = dirname(dest))
  hg_retry(function() {
    curl::curl_download(full, tmp, quiet = TRUE, handle = curl::new_handle(timeout = 900, followlocation = TRUE))
    if (file.size(tmp) < min_bytes) stop("empty response")
    TRUE
  }, times, label = full)
  if (!file.rename(tmp, dest)) stop("Cannot store ", dest)
  attr(dest, "url") <- full
  dest
}

hg_fetch_json <- function(url, query = list(), times = 4) {
  tmp <- tempfile(fileext = ".json"); on.exit(unlink(tmp))
  hg_fetch_http(url, tmp, query, times)
  j <- jsonlite::fromJSON(tmp, simplifyVector = FALSE)
  if (!is.null(j$error)) stop("Service error: ", jsonlite::toJSON(j$error, auto_unbox = TRUE))
  j
}

# ArcGIS REST adapter: object IDs first, then batched feature requests
hg_fetch_arcgis <- function(layer_url, dest, where = "1=1", out_fields = "*", out_sr = 4326, batch = 500, format = c("geojson", "json_csv")) {
  format <- match.arg(format)
  ids <- sort(unlist(hg_fetch_json(paste0(layer_url, "/query"), list(where = where, returnIdsOnly = "true", f = "json"))$objectIds))
  if (!length(ids)) stop("ArcGIS query returned no object IDs: ", layer_url)
  parts <- lapply(split(ids, ceiling(seq_along(ids) / batch)), function(b) {
    q <- list(objectIds = paste(b, collapse = ","), outFields = out_fields, returnGeometry = "true", outSR = out_sr, f = if (format == "geojson") "geojson" else "json")
    if (format == "geojson") {
      tmp <- tempfile(fileext = ".geojson"); on.exit(unlink(tmp))
      hg_fetch_http(paste0(layer_url, "/query"), tmp, q)
      sf::st_read(tmp, quiet = TRUE, stringsAsFactors = FALSE)
    } else {
      j <- hg_fetch_json(paste0(layer_url, "/query"), q)
      a <- do.call(rbind, lapply(j$features, function(f) as.data.frame(lapply(f$attributes, function(v) if (is.null(v)) NA else v), stringsAsFactors = FALSE)))
      a$longitude <- vapply(j$features, function(f) if (is.null(f$geometry$x)) NA_real_ else f$geometry$x, 1)
      a$latitude <- vapply(j$features, function(f) if (is.null(f$geometry$y)) NA_real_ else f$geometry$y, 1)
      a
    }
  })
  x <- do.call(rbind, parts)
  if (nrow(x) != length(ids)) stop("ArcGIS returned ", nrow(x), " features for ", length(ids), " object IDs")
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  if (format == "geojson") sf::st_write(x, dest, quiet = TRUE, delete_dsn = TRUE) else utils::write.csv(x, dest, row.names = FALSE, na = "")
  attr(dest, "url") <- layer_url
  attr(dest, "query") <- paste0("where=", where, "; outSR=", out_sr, "; objectIds=", length(ids))
  dest
}

# Socrata adapter with stable ordering and row-count verification
hg_fetch_socrata <- function(url, dest, select = "*, :id as soda_row_id", where = NULL, page_size = 10000) {
  q0 <- c(list("$select" = "count(*) as total"), if (!is.null(where)) list("$where" = where))
  tmp <- tempfile(fileext = ".csv"); on.exit(unlink(tmp))
  total <- as.integer(utils::read.csv(hg_fetch_http(url, tmp, q0))$total)
  pages <- lapply(seq(0, max(total - 1, 0), by = page_size), function(o) {
    hg_fetch_http(url, tmp, c(list("$select" = select, "$limit" = page_size, "$offset" = o, "$order" = ":id"), if (!is.null(where)) list("$where" = where)))
    utils::read.csv(tmp, colClasses = "character", check.names = FALSE, na.strings = "")
  })
  x <- do.call(rbind, pages)
  if (nrow(x) != total) stop("Socrata returned ", nrow(x), " rows; expected ", total)
  utils::write.csv(x, dest, row.names = FALSE, na = "")
  attr(dest, "url") <- url
  attr(dest, "query") <- paste0("select=", select, "; where=", if (is.null(where)) "" else where, "; rows=", total)
  dest
}

# Index adapter: resolve dated file links published on a landing page
hg_resolve_links <- function(index_url, href_pattern = NULL, label_pattern = NULL) {
  page <- xml2::read_html(index_url)
  a <- xml2::xml_find_all(page, ".//a")
  x <- unique(data.frame(label = trimws(xml2::xml_text(a)), url = xml2::url_absolute(xml2::xml_attr(a, "href"), index_url), stringsAsFactors = FALSE))
  if (!is.null(href_pattern)) x <- x[grepl(href_pattern, x$url), , drop = FALSE]
  if (!is.null(label_pattern)) x <- x[grepl(label_pattern, x$label), , drop = FALSE]
  x
}

# Git adapter: retrieve a file exactly as stored at a pinned commit
hg_fetch_git <- function(repository, commit, path, dest) {
  if (!grepl("^[0-9a-f]{40}$", commit)) stop("Git sources must be pinned to a full commit hash")
  hg_fetch_http(paste0("https://raw.githubusercontent.com/", repository, "/", commit, "/", path), dest)
}

# Read-only restoration from Google Drive by file ID
hg_drive_restore <- function(file_id, dest) {
  if (!requireNamespace("googledrive", quietly = TRUE) || !googledrive::drive_has_token()) stop("Drive restore needs an authenticated googledrive session (hg_drive_auth)")
  dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE)
  tmp <- tempfile(tmpdir = dirname(dest))
  googledrive::drive_download(googledrive::as_id(file_id), path = tmp, overwrite = TRUE)
  if (!file.rename(tmp, dest)) stop("Cannot store ", dest)
  dest
}

# Publication to a separate Drive destination; original research folders are refused
hg_drive_publish <- function(ctx, path, drive_folder_path) {
  prot <- ctx$cfg$universal$storage$protected_drive_prefixes
  if (is.null(drive_folder_path) || any(startsWith(drive_folder_path, prot)) || !nzchar(drive_folder_path)) stop("Refusing to publish into a protected or unspecified Drive folder")
  folder <- googledrive::drive_get(drive_folder_path)
  if (nrow(folder) != 1) stop("Publication folder must already exist exactly once: ", drive_folder_path)
  googledrive::drive_upload(path, path = folder, name = basename(path), overwrite = FALSE)
}

# Archive and workbook helpers
hg_extract <- function(archive, pattern, exdir = tempfile(), n = 1) {
  m <- utils::unzip(archive, list = TRUE)
  hit <- m$Name[grepl(pattern, m$Name, ignore.case = TRUE)]
  if (!is.na(n) && length(hit) != n) stop(basename(archive), ": expected ", n, " member(s) matching ", pattern, ", found ", length(hit))
  utils::unzip(archive, files = hit, exdir = exdir)
}

hg_workbook <- function(path, required) {
  s <- readxl::excel_sheets(path)
  miss <- setdiff(required, s)
  if (length(miss)) stop(basename(path), " is missing sheets: ", paste(miss, collapse = ", "))
  s
}

# Schema signature of a retrieved file: archive members, workbook sheets or field names
hg_schema_signature <- function(f) {
  ext <- tolower(tools::file_ext(f))
  switch(ext,
    zip = paste0("members:", paste(utils::unzip(f, list = TRUE)$Name, collapse = "|")),
    xlsx = paste0("sheets:", paste(readxl::excel_sheets(f), collapse = "|")),
    csv = , txt = paste0("fields:", paste(names(readr::read_csv(f, n_max = 0, col_types = readr::cols(.default = "c"), progress = FALSE)), collapse = "|")),
    geojson = , json = , gpkg = { g <- sf::st_read(f, quiet = TRUE); paste0("fields:", paste(setdiff(names(g), attr(g, "sf_column")), collapse = "|")) },
    paste0("format:", ext))
}

# Acquisition record in the acquisition_record contract
hg_acquisition_record <- function(source_id, request_id, file, url = NA, query = NA, status = "ok", upstream_checksum = NA, upstream_version = NA) {
  data.frame(source_id = source_id, request_id = request_id, url = url, query = query, retrieved_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
             http_status = NA_integer_, file = file, bytes = if (file.exists(file)) file.size(file) else NA, sha256 = if (file.exists(file)) hg_sha256(file) else NA,
             upstream_checksum = upstream_checksum, upstream_version = upstream_version, status = status, stringsAsFactors = FALSE)
}

# Frozen reproduction: restore the registered snapshot and verify its checksum; live data is never substituted
hg_acquire_frozen <- function(ctx, source_id, file_pattern = NULL, snapshot_id = NULL, local_dir = NULL, drive = TRUE) {
  s <- hg_snapshot(ctx, source_id, file_pattern, snapshot_id)
  dest <- file.path(ctx$paths$cache, source_id, s$file_name)
  if (!file.exists(dest) && !is.null(local_dir) && file.exists(file.path(local_dir, s$file_name))) {
    dir.create(dirname(dest), recursive = TRUE, showWarnings = FALSE); file.copy(file.path(local_dir, s$file_name), dest)
  }
  if (!file.exists(dest)) {
    immutable <- !is.na(s$query) && grepl("^https?://", s$query) && (!is.na(s$sha256) || !is.na(s$md5))
    if (drive && !is.na(s$drive_file_id)) hg_drive_restore(s$drive_file_id, dest)
    else if (immutable) hg_fetch_http(s$query, dest)
    else stop(source_id, ": snapshot ", s$file_name, " is not available locally and Drive restore is disabled")
  }
  hg_verify(dest, sha256 = if (!is.na(s$sha256)) s$sha256, md5 = if (!is.na(s$md5)) s$md5, bytes = as.numeric(s$bytes))
  verified <- !is.na(s$sha256) || !is.na(s$md5)
  if (!verified) warning(source_id, ": ", s$file_name, " restored without a registered checksum (", s$verification, ")")
  rec <- hg_acquisition_record(source_id, s$snapshot_id, dest, s$drive_path, s$query, if (verified) "frozen_verified" else "frozen_unverified", ifelse(is.na(s$md5), NA, paste0("md5:", s$md5)), s$verification)
  attr(dest, "record") <- rec
  dest
}

# Source refresh: retrieve new data intentionally and register it as a new candidate snapshot
hg_acquire_refresh <- function(ctx, source_id, ..., values = list()) {
  src <- hg_sources(ctx$cfg$root)
  r <- src[src$source_id == source_id, ]
  if (nrow(r) != 1) stop("Unknown source ", source_id)
  p <- r$params[[1]]
  fill <- function(x) { for (k in names(values)) x <- gsub(paste0("{", k, "}"), values[[k]], x, fixed = TRUE); x }
  stamp <- format(Sys.time(), "%Y%m%dT%H%M%SZ", tz = "UTC")
  dir <- file.path(ctx$paths$cache, source_id, paste0("refresh_", stamp))
  dest <- switch(r$adapter,
    http = hg_fetch_http(fill(p$url), file.path(dir, basename(sub("\\?.*$", "", fill(p$url)))), if (is.null(p$query)) list() else lapply(p$query, fill)),
    arcgis = hg_fetch_arcgis(p$url, file.path(dir, paste0(source_id, if (p$format == "geojson") ".geojson" else ".csv")), fill(p$where), format = p$format),
    socrata = hg_fetch_socrata(p$url, file.path(dir, paste0(source_id, ".csv")), select = if (is.null(p$select)) "*, :id as soda_row_id" else p$select, page_size = p$page_size, ...),
    git = lapply(p$paths, function(f) hg_fetch_git(p$repository, p$commit, f, file.path(dir, basename(f)))),
    index = { l <- hg_resolve_links(p$url, p$pattern, p$label_pattern); hg_fetch_http(fill(l$url[1]), file.path(dir, basename(l$url[1]))) },
    amadeus = {
      d <- suppressWarnings(utils::packageDescription("amadeus")); sha <- if (is.list(d)) d$RemoteSha
      if (!identical(sha, ctx$cfg$universal$runtime$amadeus_commit)) stop("Installed amadeus (", sha %||% "unknown", ") is not the pinned commit")
      do.call(getExportedValue("amadeus", p[["function"]]), c(utils::modifyList(p[setdiff(names(p), "function")], values),
              list(directory_to_save = dir, acknowledgement = TRUE, hash = FALSE)))
      list.files(dir, pattern = "\\.(csv|zip|txt)$", recursive = TRUE, full.names = TRUE)
    },
    stop(source_id, ": adapter '", r$adapter, "' has no automated refresh (", r$provenance_status, ")"))
  files <- unlist(dest)
  rec <- do.call(rbind, lapply(files, function(f) hg_acquisition_record(source_id, paste0(source_id, ":", stamp, ":", basename(f)), f, attr(f, "url") %||% r$endpoint_or_location, attr(f, "query") %||% NA, "refreshed_candidate")))
  reg <- data.frame(source_id = source_id, snapshot_id = rec$request_id, file_name = basename(files), bytes = rec$bytes, sha256 = rec$sha256, md5 = hg_md5(files),
                    drive_path = NA, drive_file_id = NA, drive_modified_utc = NA, query = rec$query, verification = "sha256_computed_at_refresh", status = "candidate",
                    note = paste0("refresh ", stamp, " | ", vapply(files, hg_schema_signature, "")))
  local <- file.path(ctx$paths$manifests, "source_snapshots_local.csv")
  utils::write.table(reg, local, sep = ",", row.names = FALSE, col.names = !file.exists(local), append = file.exists(local), qmethod = "double")
  message(source_id, ": refreshed ", length(files), " file(s); registered as candidate snapshots")
  attr(files, "record") <- rec
  files
}

hg_acquire <- function(ctx, source_id, mode = c("frozen", "refresh"), ...) {
  switch(match.arg(mode), frozen = hg_acquire_frozen(ctx, source_id, ...), refresh = hg_acquire_refresh(ctx, source_id, ...))
}

# Availability and provenance status for every registered source
hg_source_status <- function(ctx) {
  src <- hg_sources(ctx$cfg$root); snap <- hg_snapshots(ctx, include_local = FALSE)
  do.call(rbind, lapply(seq_len(nrow(src)), function(i) {
    s <- snap[snap$source_id == src$source_id[i] & snap$status == "frozen_reference", , drop = FALSE]
    data.frame(source_id = src$source_id[i], dataset = src$dataset[i], adapter = src$adapter[i], provenance_status = src$provenance_status[i],
               frozen_snapshots = nrow(s), checksummed = sum(!is.na(s$sha256) | !is.na(s$md5)),
               authoritative_snapshots = sum(snap$source_id == src$source_id[i] & snap$status %in% c("authoritative_snapshot", "mirror_snapshot") & !is.na(snap$sha256)),
               frozen_reproduction = if (!nrow(s)) "unavailable: no registered snapshot" else if (all(!is.na(s$sha256) | !is.na(s$md5))) "available" else "partial: checksum pending",
               refresh = if (src$adapter[i] %in% c("http", "arcgis", "socrata", "git", "index")) "automated" else src$adapter[i], stringsAsFactors = FALSE)
  }))
}

# Reconcile observed snapshot checksums with recorded expectations; a byte or hash difference is a different source, never a silent replacement
hg_snapshot_reconcile <- function(observed, expected, key = "file", aliases = character()) {
  for (d in list(observed, expected)) if (!all(c(key, "bytes", "sha256") %in% names(d))) stop("Snapshot tables need ", key, ", bytes and sha256")
  observed$expected_key <- ifelse(observed[[key]] %in% names(aliases), aliases[observed[[key]]], observed[[key]])
  e <- expected; names(e)[names(e) == key] <- "expected_key"
  x <- merge(observed, e, by = "expected_key", all.x = TRUE, suffixes = c("_observed", "_expected"))
  x$status <- ifelse(is.na(x$sha256_expected) | x$sha256_expected == "", "observed_not_registered",
                ifelse(tolower(x$sha256_observed) == tolower(x$sha256_expected) & as.numeric(x$bytes_observed) == as.numeric(x$bytes_expected), "exact_match", "different_bytes"))
  if ("assembled_from" %in% names(x)) {
    parts <- unlist(strsplit(x$assembled_from[x$status == "exact_match" & hg_present(x$assembled_from)], ";"))
    x$status[x$status == "observed_not_registered" & x[[key]] %in% parts] <- "part_of_verified_assembly"
    built <- x$status == "observed_not_registered" & hg_present(x$assembled_from) & vapply(strsplit(ifelse(is.na(x$assembled_from), "", x$assembled_from), ";"), function(p) length(p) > 0 && all(x$status[x[[key]] %in% p] == "exact_match") && all(p %in% x[[key]]), logical(1))
    x$status[built] <- "assembled_from_verified_parts"
  }
  message("Snapshot reconciliation: ", paste(names(table(x$status)), table(x$status), sep = " ", collapse = "; "))
  x
}

# Lineage between the research copies and the authoritative snapshots of each source: exact reproduction, pending hash, or replacement
hg_source_lineage <- function(legacy, current) {
  h <- function(v) ifelse(is.na(v), "", tolower(v))
  out <- lapply(seq_len(nrow(legacy)), function(i) {
    l <- legacy[i, ]; cur <- current[current$source_id == l$source_id, , drop = FALSE]
    j <- which((h(cur$sha256) != "" & h(cur$sha256) == h(l$sha256)) | (h(cur$md5) != "" & h(cur$md5) == h(l$md5)))
    b <- which(as.character(cur$bytes) == as.character(l$bytes))
    rel <- if (length(j)) "exact_reproduction" else if (length(b) && h(l$sha256) == "" && h(l$md5) == "") "same_bytes_hash_pending" else if (length(b)) "same_bytes_different_content" else if (nrow(cur) && h(l$sha256) == "" && h(l$md5) == "") "replacement_legacy_hash_unrecorded" else if (nrow(cur)) "replacement" else "no_authoritative_snapshot"
    k <- c(j, b)[1]
    data.frame(source_id = l$source_id, legacy_file = l$file_name, legacy_bytes = l$bytes, legacy_sha256 = h(l$sha256), relation = rel,
               current_file = if (!is.na(k)) cur$file[k] else paste(basename(cur$file), collapse = ";"), current_bytes = if (!is.na(k)) cur$bytes[k] else "",
               current_sha256 = if (!is.na(k)) h(cur$sha256[k]) else "", stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, out); used <- x$current_file[!grepl("^replacement", x$relation)]
  new <- current[!current$file %in% used & !current$source_id %in% legacy$source_id, , drop = FALSE]
  if (nrow(new)) x <- rbind(x, data.frame(source_id = new$source_id, legacy_file = "", legacy_bytes = "", legacy_sha256 = "", relation = "new_source_snapshot",
                                          current_file = new$file, current_bytes = new$bytes, current_sha256 = h(new$sha256)))
  message("Source lineage: ", paste(names(table(x$relation)), table(x$relation), sep = " ", collapse = "; "))
  x[order(x$source_id, x$relation), ]
}

# One bibliography from the source-provider records and the method references; keys stay unique and every entry keeps its role
hg_bibliography <- function(provider, methods) {
  a <- data.frame(key = provider$citation_key, author = provider$author, title = provider$title, year = NA_character_, url = provider$url, accessed = provider$accessed,
                  source_id = provider$source_id, role = provider$citation_role, note = provider$notes, origin = "provider record", stringsAsFactors = FALSE)
  b <- data.frame(key = methods$key, author = methods$author, title = methods$title, year = as.character(methods$year), url = methods$url, accessed = NA_character_,
                  source_id = NA_character_, role = "method or documentation reference", note = methods$purpose, origin = "method reference", stringsAsFactors = FALSE)
  x <- rbind(a, b)
  if (anyDuplicated(x$key)) stop("Duplicate bibliography keys: ", paste(unique(x$key[duplicated(x$key)]), collapse = ", "))
  x[order(x$key), ]
}

hg_bibtex <- function(x) {
  esc <- function(v) gsub("([{}])", "\\\\\\1", v)
  f <- function(k, v, wrap = FALSE) if (is.na(v) || v == "") NULL else sprintf("  %s = {%s}", k, if (wrap) paste0("{", esc(v), "}") else esc(v))
  unlist(lapply(seq_len(nrow(x)), function(i) c(sprintf("@misc{%s,", x$key[i]),
    paste(c(f("author", x$author[i], TRUE), f("title", x$title[i], TRUE), f("year", x$year[i]), f("url", x$url[i]), f("urldate", x$accessed[i]), f("note", x$note[i])), collapse = ",\n"), "}", "")))
}

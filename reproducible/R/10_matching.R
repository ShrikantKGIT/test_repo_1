# Normalisation for matching keys: reuses the 02 normalisers but keeps missing input missing, as the original rules did
hg_match_norm <- function(x, kind = c("text", "address", "company")) {
  y <- switch(match.arg(kind), text = hg_norm_text(x), address = hg_norm_address(x, "v5"), company = hg_norm_company(x, "v5"))
  y[is.na(x)] <- NA_character_
  y
}

hg_present <- function(x) !is.na(x) & nzchar(trimws(x))

hg_lead_number <- function(x) ifelse(!is.na(x) & grepl("^[0-9]+\\b", x), sub("^([0-9]+).*", "\\1", x), NA_character_)

# Registry creation dates as read by the original matching code (two-digit years follow R's %y convention, not the 04 pivot)
hg_registry_date <- function(x, format = "%d-%b-%y") {
  old <- Sys.getlocale("LC_TIME"); on.exit(Sys.setlocale("LC_TIME", old)); Sys.setlocale("LC_TIME", "C")
  as.Date(x, format)
}

# Candidate-count status shared by all matching rules
hg_match_status <- function(n) ifelse(is.na(n) | n == 0, "Unmatched", ifelse(n == 1, "Unique", "Ambiguous"))

# Incident-to-registry candidate generation, rules B1-B6 (national matching version 5); every admissible candidate is kept
hg_match_registry <- function(incidents, registry, rules, fields = c("REGISTRY_ID", "PRIMARY_NAME", "LOCATION_ADDRESS", "CITY_NAME", "POSTAL_CODE", "LATITUDE83", "LONGITUDE83", "CREATE_DATE", "NAICS_CODES", "PGM_SYS_ACRNMS")) {
  if (length(setdiff(fields, names(registry)))) stop("Registry lacks: ", paste(setdiff(fields, names(registry)), collapse = ", "))
  if (anyNA(incidents$incident_id) || anyDuplicated(incidents$incident_id)) stop("Incident identifiers must be unique and present")
  f <- registry; d <- incidents
  fa <- hg_match_norm(f$LOCATION_ADDRESS, "address"); pa <- hg_match_norm(d$LOCATION_ADDRESS, "address")
  fc <- hg_match_norm(f$PRIMARY_NAME, "company"); pc <- hg_match_norm(d$RESPONSIBLE_COMPANY, "company")
  city <- hg_match_norm(f$CITY_NAME); dc <- hg_match_norm(d$LOCATION_NEAREST_CITY)
  i1 <- split(seq_len(nrow(f)), paste(city, hg_match_norm(f$LOCATION_ADDRESS), sep = "|")); pk1 <- paste(dc, hg_match_norm(d$LOCATION_ADDRESS), sep = "|")
  i2 <- split(seq_len(nrow(f)), paste(city, fa, sep = "|")); pk2 <- paste(dc, pa, sep = "|")
  ok <- hg_present(f$CITY_NAME) & !is.na(hg_lead_number(fa)); i5 <- split(which(ok), paste(city, hg_lead_number(fa), sep = "|")[ok]); p5 <- paste(dc, hg_lead_number(pa), sep = "|")
  ok <- hg_present(fc); i6 <- split(which(ok), city[ok])
  registered <- hg_registry_date(f$CREATE_DATE, rules$registry_date_format %||% "%d-%b-%y")
  get <- function(l, k) { v <- l[[k]]; if (is.null(v)) integer() else v }
  d$matches1 <- d$matches2 <- d$fuzzy_matches <- d$name_matches <- 0L; d$company_matches <- d$historical_matches <- NA_integer_
  ev <- vector("list", nrow(d))
  for (i in seq_len(nrow(d))) {
    j1 <- j2 <- j3 <- j4 <- j5 <- j6 <- integer(); s3 <- s5 <- numeric()
    if (hg_present(d$LOCATION_ADDRESS[i]) && hg_present(d$LOCATION_NEAREST_CITY[i])) { j1 <- get(i1, pk1[i]); j2 <- get(i2, pk2[i]) }
    d$matches1[i] <- length(j1); d$matches2[i] <- length(j2)
    if (length(j2) > 1 && hg_present(pc[i])) { j <- j2[hg_present(fc[j2])]; if (length(j)) { s <- hg_similarity(pc[i], fc[j]); j3 <- j[s >= rules$company_similarity_b3]; s3 <- s[s >= rules$company_similarity_b3] }; d$company_matches[i] <- length(j3) }
    if (length(j2)) { j4 <- j2[which(registered[j2] <= d$incident_date[i])]; d$historical_matches[i] <- length(j4) }
    if (!length(j2) && hg_present(dc[i]) && !is.na(hg_lead_number(pa[i]))) { j <- get(i5, p5[i]); if (length(j)) { s <- hg_similarity(pa[i], fa[j]); j5 <- j[s >= rules$address_similarity_b5]; s5 <- s[s >= rules$address_similarity_b5] } }
    d$fuzzy_matches[i] <- length(j5)
    if (!length(j2) && !length(j5) && hg_present(dc[i]) && hg_present(pc[i]) && nchar(pc[i]) >= rules$company_substring_min_chars) {
      j <- get(i6, dc[i]); if (length(j)) j6 <- j[grepl(paste0(" ", pc[i], " "), paste0(" ", fc[j], " "), fixed = TRUE)] }
    d$name_matches[i] <- length(j6)
    js <- unique(c(j1, j2, j5, j6))
    if (length(js)) {
      e <- f[js, fields, drop = FALSE]; e$incident_id <- d$incident_id[i]; e$workbook_year <- d$workbook_year[i]
      e$B1 <- js %in% j1; e$B2 <- js %in% j2; e$B3 <- js %in% j3; e$B4 <- js %in% j4; e$B5 <- js %in% j5; e$B6 <- js %in% j6
      e$company_similarity <- s3[match(js, j3)]; e$address_similarity <- s5[match(js, j5)]; e$registered_before_incident <- registered[js] <= d$incident_date[i]
      ev[[i]] <- e
    }
  }
  d$n_candidates <- d$matches2 + d$fuzzy_matches + d$name_matches
  d$status <- hg_match_status(d$n_candidates)
  ev <- do.call(rbind, ev[!vapply(ev, is.null, logical(1))]); if (!is.null(ev)) rownames(ev) <- NULL
  message("Registry matching: ", nrow(d), " incidents, ", sum(d$n_candidates > 0), " with candidates")
  list(incidents = d, evidence = ev)
}

# Geographic candidates: up to k nearest facilities within a radius of the reported incident coordinates (script 47 rule)
hg_match_spatial <- function(incidents, facilities, radius_m = 1000, k = 3, crs = 5070, id = "incident_id", fid = "tri_facility_id", bounds = list(lat = c(33, 37), lon = c(-85, -75))) {
  ok <- is.finite(incidents$latitude) & is.finite(incidents$longitude) & incidents$latitude >= bounds$lat[1] & incidents$latitude <= bounds$lat[2] & incidents$longitude >= bounds$lon[1] & incidents$longitude <= bounds$lon[2]
  if (anyDuplicated(facilities[[fid]]) || any(!is.finite(facilities$latitude) | !is.finite(facilities$longitude))) stop("Facilities need unique identifiers and finite coordinates")
  out <- data.frame(); if (!any(ok)) return(out)
  inc <- incidents[ok, , drop = FALSE]; a <- hg_transform(hg_points(inc), crs); b <- hg_transform(hg_points(facilities), crs)
  near <- sf::st_is_within_distance(a, b, dist = radius_m)
  for (i in which(lengths(near) > 0)) {
    j <- near[[i]]; d <- as.numeric(sf::st_distance(a[i, ], b[j, ])); o <- order(d)[seq_len(min(k, length(j)))]
    out <- rbind(out, data.frame(id = inc[[id]][i], facility = facilities[[fid]][j[o]], distance_m = round(d[o], 1), match_status = "UNVERIFIED_CANDIDATE", evidence_status = "programmatic_candidate", stringsAsFactors = FALSE))
  }
  if (nrow(out)) names(out)[1:2] <- c(id, fid)
  attr(out, "invalid_coordinates") <- sum(!ok)
  out
}

# Pilot candidate search (one state-year): company agreement or a same-number address within an edit distance, inside the incident city
hg_match_pilot <- function(inc, calls, registry, max_edit = 2, min_company_chars = 4) {
  out <- list(); rc <- hg_norm_text(registry$CITY_NAME)
  for (i in seq_len(nrow(inc))) {
    z <- inc[i, ]
    co <- hg_norm_company(unique(calls$RESPONSIBLE_COMPANY[calls$SEQNOS %in% c(z$SEQNOS, z$incident_id)]), "pilot"); co <- co[nchar(co) >= min_company_chars]
    a <- unique(hg_norm_address(c(z$LOCATION_ADDRESS, z$LOCATION_STREET1), "pilot")); a <- a[grepl("^[0-9]+ ", a)]
    city <- hg_norm_text(z$LOCATION_NEAREST_CITY); ix <- which(rc == city & nzchar(city) & registry$STATE_CODE %in% z$LOCATION_STATE)
    if (!length(ix)) next
    g <- registry[ix, , drop = FALSE]; ga <- hg_norm_address(g$LOCATION_ADDRESS, "pilot"); gn <- hg_norm_company(g$PRIMARY_NAME, "pilot")
    company <- rep(FALSE, nrow(g)); for (k in co) company <- company | grepl(k, gn, fixed = TRUE)
    dist <- rep(Inf, nrow(g)); for (k in a) { d <- as.numeric(utils::adist(k, ga)); d[sub(" .*", "", ga) != sub(" .*", "", k)] <- Inf; dist <- pmin(dist, d) }
    keep <- company | dist <= max_edit; if (!any(keep)) next
    g <- g[keep, , drop = FALSE]; g$incident_id <- z$incident_id; g$company_agreement <- company[keep]; g$address_edit_distance <- dist[keep]
    created <- hg_registry_date(g$CREATE_DATE)
    g$registry_predates_year <- !is.na(created) & created < as.Date(paste0(substr(z$validation_year, 1, 4), "-01-01"))
    g$candidate_status <- ifelse(g$company_agreement & g$address_edit_distance <= max_edit & g$registry_predates_year, "STRONG_CANDIDATE", "REVIEW")
    g$same_address_group <- paste(hg_norm_text(g$CITY_NAME), hg_norm_address(g$LOCATION_ADDRESS, "pilot"), sep = "|")
    out[[length(out) + 1]] <- g
  }
  if (!length(out)) return(data.frame(incident_id = character(), REGISTRY_ID = character(), candidate_status = character()))
  x <- do.call(rbind, out); rownames(x) <- NULL; x$evidence_status <- "programmatic_candidate"
  x
}

# Registry reconciliation for reviewed cases: token search, weighted ranking and strong-candidate status (candidates only, never identity confirmation)
hg_registry_tokens <- function(cases, registry, min_chars = 4, top = 20) {
  nn <- paste0(" ", hg_norm_text(registry$PRIMARY_NAME), " ")
  out <- lapply(seq_len(nrow(cases)), function(i) {
    tk <- strsplit(hg_norm_text(cases$verified_facility_name[i]), " ")[[1]]; tk <- tk[nchar(tk) >= min_chars]; if (!length(tk)) return(NULL)
    sc <- Reduce(`+`, lapply(tk, function(t) as.integer(grepl(paste0(" ", t, " "), nn, fixed = TRUE)))); j <- utils::head(order(-sc), top); j <- j[sc[j] > 0]
    if (length(j)) data.frame(registry[j, c("REGISTRY_ID", "PRIMARY_NAME", "LOCATION_ADDRESS", "CITY_NAME", "CREATE_DATE")], review_id = cases$review_id[i], token_score = sc[j], stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# Weighted ranking of registry candidates (name, city, address) keeping the top candidates per case
hg_registry_rank <- function(candidates, cases, weights = c(name = 0.5, city = 0.2, address = 0.3), top = 3, p = 0) {
  x <- merge(candidates, cases[c("review_id", "verified_facility_name", "LOCATION_NEAREST_CITY", "LOCATION_ADDRESS")], by = "review_id", suffixes = c("_frs", "_nrc"), sort = FALSE)
  x$name_sim <- hg_jaro(hg_norm_text(x$PRIMARY_NAME), hg_norm_text(x$verified_facility_name), p)
  x$city_match <- hg_norm_text(x$CITY_NAME) == hg_norm_text(x$LOCATION_NEAREST_CITY) & hg_norm_text(x$CITY_NAME) != ""
  x$addr_sim <- ifelse(hg_norm_text(x$LOCATION_ADDRESS_nrc) == "", 0, hg_jaro(hg_norm_text(x$LOCATION_ADDRESS_frs), hg_norm_text(x$LOCATION_ADDRESS_nrc), p))
  x$score <- weights[["name"]] * x$name_sim + weights[["city"]] * x$city_match + weights[["address"]] * x$addr_sim
  x <- x[order(x$review_id, -x$score, method = "radix"), ]
  x <- do.call(rbind, lapply(split(x, factor(x$review_id, levels = unique(x$review_id))), utils::head, top)); rownames(x) <- NULL
  x
}

# Strong candidate: name similarity at the floor with an exact address; several strong candidates stay ambiguous
hg_registry_reconcile <- function(ranked, name_floor = 0.80) {
  ranked$rank <- as.integer(stats::ave(seq_len(nrow(ranked)), ranked$review_id, FUN = seq_along))
  ranked$exact_address <- ranked$addr_sim == 1; ranked$strong_candidate <- ranked$name_sim >= name_floor & ranked$exact_address
  ranked$n_strong <- as.integer(stats::ave(as.integer(ranked$strong_candidate), ranked$review_id, FUN = sum))
  ranked$status <- ifelse(ranked$strong_candidate & ranked$n_strong == 1, "Strong candidate", ifelse(ranked$strong_candidate & ranked$n_strong > 1, "Ambiguous", "Unconfirmed"))
  ranked$evidence_status <- "programmatic_candidate"
  ranked
}

# Rule summary in the original reporting form (B3 resolves ambiguous B2 when exactly one company agrees)
hg_match_summary <- function(p) {
  st <- function(n) c(unique = sum(n == 1, na.rm = TRUE), ambiguous = sum(n > 1, na.rm = TRUE), unmatched = sum(n == 0, na.rm = TRUE))
  b3 <- p$matches2; b3[which(p$company_matches == 1)] <- 1L; b4 <- p$historical_matches; b4[is.na(b4)] <- 0L
  m <- rbind(B1 = st(p$matches1), B2 = st(p$matches2), B3 = st(b3), B4 = st(b4), B2_B5 = st(p$matches2 + p$fuzzy_matches), B2_B5_B6 = st(p$matches2 + p$fuzzy_matches + p$name_matches))
  s <- data.frame(method = rownames(m), m, row.names = NULL); s$recovered <- s$unique + s$ambiguous
  s
}

# Jaro similarity (stringdist method jw, prefix weight p) with candidate blocking; B7 company within city, B8 address within leading number
hg_jaro <- function(a, b, p = 0) stringdist::stringsim(a, b, method = "jw", p = p)

hg_match_b7 <- function(cases, registry, floor = 0.85, p = 0, id = "review_id") {
  city <- hg_norm_text(registry$CITY_NAME); nm <- hg_norm_text(registry$PRIMARY_NAME)
  out <- lapply(seq_len(nrow(cases)), function(i) {
    cc <- hg_norm_text(cases$LOCATION_NEAREST_CITY[i]); co <- hg_norm_text(cases$RESPONSIBLE_COMPANY[i]); if (cc == "" || co == "") return(NULL)
    j <- which(city == cc); s <- hg_jaro(co, nm[j], p); k <- which(s >= floor)
    if (length(k)) data.frame(id = cases[[id]][i], REGISTRY_ID = registry$REGISTRY_ID[j[k]], PRIMARY_NAME = registry$PRIMARY_NAME[j[k]], similarity = s[k], rule = "B7", stringsAsFactors = FALSE)
  })
  out <- do.call(rbind, out); if (!is.null(out)) names(out)[1] <- id
  out
}

hg_match_b8 <- function(incidents, registry, floor = 0.85, p = 0, block = c("first_token", "number_prefix")) {
  a <- hg_norm_text(registry$LOCATION_ADDRESS); block <- match.arg(block)
  idx <- split(seq_along(a), sub(" .*", "", a))
  out <- lapply(seq_len(nrow(incidents)), function(i) {
    q <- hg_norm_text(incidents$LOCATION_ADDRESS[i]); if (!grepl("^[0-9]+ ", q)) return(NULL)
    n <- sub(" .*", "", q); j <- if (block == "first_token") idx[[n]] else which(startsWith(a, paste0(n, " ")))
    if (!length(j)) return(NULL)
    s <- hg_jaro(q, a[j], p); k <- which(s >= floor)
    if (length(k)) data.frame(incident_id = incidents$incident_id[i], REGISTRY_ID = registry$REGISTRY_ID[j[k]], similarity = s[k], stringsAsFactors = FALSE)
  })
  do.call(rbind, out)
}

# Threshold experiment: candidates are stored at the floor; each threshold is a view, none is described as optimised
hg_threshold_sweep <- function(candidates, grid, base_recovered, total) {
  do.call(rbind, lapply(grid, function(t) {
    n <- table(candidates$incident_id[candidates$similarity >= t])
    data.frame(threshold = t, recovered = length(n), unique = sum(n == 1), ambiguous = sum(n > 1), coverage_pct = round(100 * (base_recovered + length(n)) / total, 2))
  }))
}

# Final candidate counts combining B1-B6 with the configured B8 threshold
hg_match_final <- function(m, b8, threshold) {
  sel <- b8[b8$similarity >= threshold, , drop = FALSE]
  n <- table(sel$incident_id); m$b8_n <- as.integer(ifelse(m$incident_id %in% names(n), n[m$incident_id], 0L))
  m$final_n <- m$n_candidates + m$b8_n; m$final_status <- hg_match_status(m$final_n)
  m$b8_threshold <- threshold; m$b8_threshold_status <- "provisional; selected against provisional review labels (EV01)"
  m
}

# Identity reconciliation: candidates sharing a normalised site key may be one site under several registry identifiers; flagged, never merged
hg_identity_groups <- function(evidence) {
  evidence$site_key <- paste(hg_match_norm(evidence$CITY_NAME), hg_match_norm(evidence$LOCATION_ADDRESS, "address"), sep = "|")
  s <- stats::aggregate(cbind(candidates = REGISTRY_ID, sites = site_key) ~ incident_id, evidence, function(z) length(unique(z)))
  s$identity <- ifelse(s$candidates == 1, "single_candidate", ifelse(s$sites == 1, "one_site_multiple_registry_ids", "conflicting_sites"))
  s
}

# Evidence states: algorithmic results, review overlays and outcomes are kept in separate columns; reviews never raise a state without documented evidence
hg_match_evidence_state <- function(m, review = NULL, states) {
  m$match_state <- ifelse(m$final_n == 0, "unresolved", ifelse(m$final_n == 1, "algorithmic_candidate", "ambiguous"))
  m$review_state <- NA_character_; m$review_outcome <- NA_character_
  if (!is.null(review)) {
    r <- review[match(m$incident_id, review$incident_id), ]; has <- !is.na(r$review_id)
    human <- has & !is.na(r$human_review) & !tolower(trimws(r$human_review)) %in% c("", "pending")
    documented <- human & hg_present(r$verified_registry_id) & hg_present(r$evidence_url)
    m$review_state[has] <- ifelse(documented[has], "source_verified", ifelse(human[has], "human_reviewed", "provisional_llm_review"))
    m$review_outcome[has] <- ifelse(r$review_status[has] %in% "Nonindustrial", "rejected", ifelse(r$review_status[has] %in% c("Verified", "Probable"), "proposed_identity", "unresolved"))
    m$review_status_original <- r$review_status
  }
  bad <- setdiff(stats::na.omit(c(m$match_state, m$review_state)), states)
  if (length(bad)) stop("Evidence states outside the configured vocabulary: ", paste(bad, collapse = ", "))
  m
}

# Only documented human or source verification counts as confirmed; provisional labels never do
hg_match_confirmed <- function(m) m$review_state %in% c("human_reviewed", "source_verified") & m$review_outcome %in% "proposed_identity"

# Stratified benchmark sample (original design: per state, strata in fixed order, then a random permutation)
hg_benchmark_sample <- function(m, allocation, seed, strata = c("Unique", "Ambiguous", "Unmatched"), kind = c("Mersenne-Twister", "Inversion", "Rejection"), prefix = "HG%03d") {
  old <- if (exists(".Random.seed", envir = globalenv())) get(".Random.seed", envir = globalenv()) else NULL
  on.exit(if (is.null(old)) rm(".Random.seed", envir = globalenv()) else assign(".Random.seed", old, envir = globalenv()))
  RNGkind(kind[1], kind[2], kind[3]); set.seed(seed)
  sel <- integer(); design <- list()
  for (st in names(allocation)) for (s in strata) {
    j <- which(m$LOCATION_STATE == st & m$status == s); n <- allocation[[st]][[s]]
    if (length(j) < n) stop("Stratum ", st, "/", s, " has ", length(j), " records; ", n, " requested")
    sel <- c(sel, sample(j, n)); design[[length(design) + 1]] <- data.frame(state = st, stratum = s, population = length(j), sampled = n)
  }
  b <- m[sample(sel), , drop = FALSE]; b$review_id <- sprintf(prefix, seq_len(nrow(b))); rownames(b) <- NULL
  d <- do.call(rbind, design); d$inclusion_probability <- d$sampled / d$population
  list(benchmark = b, design = d, seed = seed, rng_kind = kind)
}

# Reference set: original selection rule applied with exclusions recorded, not removed
hg_benchmark_reference <- function(review, exclusions = character()) {
  r <- hg_review_records(review, "benchmark")
  r$excluded <- r$review_id %in% exclusions
  r$exclusion_reason <- ifelse(r$excluded, ifelse(hg_present(r$review_notes), r$review_notes, "reason not recorded"), NA_character_)
  r$exclusion_status <- ifelse(r$excluded, paste0("original exclusion; ", r$evidence_status), NA_character_)
  r$reference_member <- r$original_review_status %in% "Verified" & !r$excluded
  r
}

# Storm association by explicit name: storm term followed by the storm name, as whole words
hg_storm_named <- function(text, name, pattern = "\\b(HURRICANE|TROPICAL STORM|STORM)\\s+{name}\\b") {
  ok <- !is.na(text) & !is.na(name)
  out <- logical(length(text))
  out[ok] <- mapply(function(t, n) grepl(gsub("{name}", toupper(n), pattern, fixed = TRUE), toupper(t), perl = TRUE), text[ok], name[ok])
  out
}

# Pilot association (one report year): explicit names from the full catalogue plus a temporal window; repeated names stay ambiguous
hg_storm_association <- function(inc, catalog, names_all, report_year, lag_days = 90, windows = c(0, 7, 14, 30, 45, 60, 90), focus = "AL092022", pattern = "\\b(HURRICANE|TROPICAL STORM|STORM)\\s+{name}\\b", date_formats = "%m/%d/%Y") {
  inc$incident_date <- as.Date(inc$INCIDENT_DATE_TIME, date_formats[1])
  desc <- toupper(inc$DESCRIPTION_OF_INCIDENT); desc[is.na(desc)] <- ""
  inc$outside_contiguous_us <- !inc$LOCATION_STATE %in% c(setdiff(datasets::state.abb, c("AK", "HI")), "DC")
  inc$incident_year_differs <- !is.na(inc$incident_date) & format(inc$incident_date, "%Y") != as.character(report_year)
  named <- unique(names_all[!is.na(names_all) & grepl("^[A-Z][A-Z ]+$", names_all) & !names_all %in% c("UNNAMED", "NOT NAMED")])
  inc$named_storms <- NA_character_; pairs <- list()
  for (i in seq_len(nrow(inc))) {
    hits <- named[vapply(named, function(n) grepl(gsub("{name}", n, pattern, fixed = TRUE), desc[i], perl = TRUE), logical(1))]
    days <- as.integer(inc$incident_date[i] - catalog$end_date)
    temporal <- !is.na(days) & inc$incident_date[i] >= catalog$start_date & days <= lag_days
    namehit <- catalog$name %in% hits; j <- which(temporal | namehit)
    if (length(j)) pairs[[length(pairs) + 1]] <- data.frame(incident_id = inc$incident_id[i], storm_id = catalog$storm_id[j], name = catalog$name[j], days_after_end = days[j], explicit_name = namehit[j],
      temporal_45 = temporal[j] & days[j] <= 45, pre_storm = !is.na(days[j]) & inc$incident_date[i] < catalog$start_date[j], within_300km = catalog$min_distance_km[j] <= 300,
      outside_contiguous_us = inc$outside_contiguous_us[i], status = "CANDIDATE_REVIEW", stringsAsFactors = FALSE)
    inc$named_storms[i] <- paste(hits, collapse = ";")
  }
  pairs <- do.call(rbind, pairs)
  sy <- catalog[catalog$min_distance_km <= 300 & catalog$year == report_year, ]
  temporal <- do.call(rbind, lapply(windows, function(w) data.frame(window_days = w, storm_id = sy$storm_id, name = sy$name,
    count = vapply(seq_len(nrow(sy)), function(i) sum(inc$incident_date >= sy$start_date[i] & inc$incident_date <= sy$end_date[i] + w, na.rm = TRUE), integer(1)))))
  fs <- catalog[catalog$storm_id == focus, ]; men <- grepl(paste0("\\b", fs$name, "\\b"), desc)
  coverage <- if (nrow(fs) == 1) do.call(rbind, lapply(windows, function(w) data.frame(window_days = w, matched = sum(inc$incident_date[men] >= fs$start_date & inc$incident_date[men] <= fs$end_date + w, na.rm = TRUE), denominator = sum(men))))
  if (!is.null(coverage)) coverage$percent <- 100 * coverage$matched / coverage$denominator
  list(incident_review = inc, association_candidates = pairs, temporal_sensitivity = temporal, focus_named_coverage = coverage)
}

# National attribution: explicit name in the post-storm window, facility-track distance, then state-level track proximity
hg_storm_attribution <- function(national, study, tracks, state_exposure, facility_coords, rules, period = c("2004-01-01", "2025-12-31")) {
  d <- national; d$incident_date <- as.Date(d$incident_date)
  d <- d[!is.na(d$incident_date) & d$incident_date >= as.Date(period[1]) & d$incident_date <= as.Date(period[2]), ]
  st <- study; st$start_date <- as.Date(st$start_date); st$end_date <- as.Date(st$end_date)
  tw <- do.call(rbind, lapply(seq_len(nrow(st)), function(k) { x <- d[d$incident_date >= st$start_date[k] & d$incident_date <= st$end_date[k] + rules$explicit_name_lag_days, c("incident_id", "incident_date", "LOCATION_STATE", "DESCRIPTION_OF_INCIDENT")]
    if (nrow(x)) cbind(x, storm_id = st$storm_id[k], name = st$name[k], days_after_end = as.integer(x$incident_date - st$end_date[k]), stringsAsFactors = FALSE) }))
  if (is.null(tw)) stop("No incidents fall inside any storm window for the period ", paste(period, collapse = " to "))
  tw$explicit_name <- hg_storm_named(tw$DESCRIPTION_OF_INCIDENT, tw$name, rules$name_pattern)
  named <- tw[tw$explicit_name, ]
  sp <- merge(tw[c("incident_id", "storm_id", "incident_date", "explicit_name")], facility_coords, by = "incident_id")
  sp <- merge(sp, data.frame(storm_id = tracks$storm_id, track_date = as.Date(tracks$date), tlat = as.numeric(tracks$latitude), tlon = as.numeric(tracks$longitude)), by = "storm_id")
  sp <- sp[sp$track_date <= sp$incident_date, ]
  sp$km <- geosphere::distHaversine(cbind(sp$lon, sp$lat), cbind(sp$tlon, sp$tlat)) / 1000
  spatial <- stats::aggregate(km ~ incident_id + storm_id + explicit_name, sp, min); names(spatial)[4] <- "min_km"
  a <- unique(rbind(data.frame(incident_id = named$incident_id, storm_id = named$storm_id, method = rep("ExplicitName", nrow(named))),
    with(spatial[spatial$min_km <= rules$spatial_km & !spatial$incident_id %in% named$incident_id, ], data.frame(incident_id = incident_id, storm_id = storm_id, method = rep(paste0("Spatial", rules$spatial_km), length(incident_id))))))
  se <- unique(data.frame(storm_id = state_exposure$storm_id, track_date = as.Date(state_exposure$track_date), LOCATION_STATE = state_exposure$LOCATION_STATE))
  sm <- merge(tw[!tw$incident_id %in% a$incident_id, c("incident_id", "storm_id", "incident_date", "LOCATION_STATE")], se, by = c("storm_id", "LOCATION_STATE"))
  sm <- sm[sm$track_date <= sm$incident_date & sm$incident_date - sm$track_date <= rules$explicit_name_lag_days, ]
  sm <- unique(sm[c("incident_id", "storm_id")]); sm$method <- rep(paste0("StateProximity", rules$state_proximity_km), nrow(sm))
  f <- rbind(a, sm); f <- f[!duplicated(f[c("incident_id", "storm_id")]), ]
  f$n_storms <- as.integer(stats::ave(seq_len(nrow(f)), f$incident_id, FUN = function(z) length(unique(f$storm_id[z]))))
  f$evidence <- ifelse(f$method == "ExplicitName", "Textual", ifelse(grepl("^Spatial", f$method), "Facility-track distance", "State-track proximity"))
  f$attribution_status <- ifelse(f$n_storms > 1, "ambiguous", "algorithmic_candidate")
  sens <- do.call(rbind, lapply(rules$distance_thresholds_km, function(t) { x <- spatial[spatial$min_km <= t, ]; n <- table(x$incident_id)
    data.frame(threshold_km = t, associations = nrow(x), incidents = length(n), unique = sum(n == 1), ambiguous = sum(n > 1), named_agreement = length(unique(x$incident_id[x$explicit_name]))) }))
  nn <- length(unique(spatial$incident_id[spatial$explicit_name]))
  sens$named_retention_pct <- round(100 * sens$named_agreement / nn, 2); sens$ambiguity_pct <- round(100 * sens$ambiguous / sens$incidents, 2)
  message("Storm attribution: ", length(unique(f$incident_id)), " incidents, ", sum(!duplicated(f$incident_id) & f$n_storms > 1), " ambiguous")
  list(temporal = tw, named = named, spatial = spatial, attribution = f, distance_sensitivity = sens)
}

# Facility coordinates for spatial attribution: only incidents with exactly one candidate facility
hg_attribution_coords <- function(evidence, final, b8 = NULL, b8_coords = NULL, bounds = list(lat = c(24, 50), lon = c(-125, -66))) {
  u <- final$incident_id[final$final_status == "Unique"]
  e <- evidence[evidence$incident_id %in% u & (evidence$B2 %in% TRUE | evidence$B5 %in% TRUE | evidence$B6 %in% TRUE), ]
  e <- e[!duplicated(e[c("incident_id", "REGISTRY_ID")]), ]; e <- e[e$incident_id %in% names(which(table(e$incident_id) == 1)), ]
  x <- data.frame(incident_id = e$incident_id, REGISTRY_ID = e$REGISTRY_ID, lat = as.numeric(e$LATITUDE83), lon = as.numeric(e$LONGITUDE83), basis = "B2_B5_B6")
  if (!is.null(b8_coords)) x <- rbind(x, data.frame(b8_coords[c("incident_id", "REGISTRY_ID", "lat", "lon")], basis = "B8"))
  x <- x[!is.na(x$lat) & x$lat >= bounds$lat[1] & x$lat <= bounds$lat[2] & !is.na(x$lon) & x$lon >= bounds$lon[1] & x$lon <= bounds$lon[2], ]
  x[!duplicated(x$incident_id), ]
}

# TCEQ air events explicitly naming a storm within its post-storm window
hg_tceq_storm_candidates <- function(air, storms, lag_days, pattern = "\\b(HURRICANE|TROPICAL STORM|STORM)\\s+{name}\\b") {
  air$incident_date <- as.Date(sub(" .*", "", air$event_start), "%m/%d/%Y"); air$rn <- toupper(trimws(air$rn))
  out <- do.call(rbind, lapply(seq_len(nrow(storms)), function(i) {
    s <- storms[i, ]; k <- !is.na(air$incident_date) & air$incident_date >= as.Date(s$start_date) & air$incident_date <= as.Date(s$end_date) + lag_days &
      grepl(gsub("{name}", s$name, pattern, fixed = TRUE), air$cause, ignore.case = TRUE)
    x <- air[which(k), , drop = FALSE]; if (nrow(x)) { x$storm_id <- s$storm_id; x$storm_name <- s$name }; x
  }))
  out <- out[!duplicated(out[c("incident_id", "rn", "storm_id")]), ]; rownames(out) <- NULL
  out$evidence_status <- "programmatic_candidate"
  out
}

# Generic crosswalk between two identifier sets; cardinality is recorded and nothing is forced to one-to-one
hg_crosswalk <- function(links, from, to) {
  l <- unique(links[c(from, to)]); l <- l[hg_present(l[[from]]) & hg_present(l[[to]]), ]
  nf <- as.vector(table(l[[from]])[l[[from]]]); nt <- as.vector(table(l[[to]])[l[[to]]])
  l$link_type <- ifelse(nf == 1 & nt == 1, "one_to_one", ifelse(nf > 1 & nt == 1, "one_to_many", ifelse(nf == 1, "many_to_one", "many_to_many")))
  l
}

# Link status for each source identifier (original TCEQ external audit categories)
hg_link_status <- function(ids, crosswalk, from, to, universe = NULL) {
  n <- table(crosswalk[[from]]); k <- as.integer(ifelse(ids %in% names(n), n[ids], 0L))
  one <- crosswalk[crosswalk[[from]] %in% names(n)[n == 1], ]; target <- one[[to]][match(ids, one[[from]])]
  data.frame(id = ids, matches = k, target = target, status = ifelse(k == 0, "Unmatched", ifelse(k > 1, "Ambiguous", ifelse(!is.null(universe) & !target %in% universe, "Outside snapshot", "Unique"))), stringsAsFactors = FALSE)
}

# Facility-storm exposure check for external outcome pairs (chord form of the great-circle distance, 2R = 12742 km)
hg_pair_exposure <- function(pairs, tracks, max_km, earth_diameter_km = 12742) {
  x <- merge(pairs, data.frame(storm_id = tracks$storm_id, tlat = as.numeric(tracks$latitude), tlon = as.numeric(tracks$longitude)), by = "storm_id")
  a <- sin((x$tlat - x$lat) * pi / 360)^2 + cos(x$lat * pi / 180) * cos(x$tlat * pi / 180) * sin((x$tlon - x$lon) * pi / 360)^2
  x$km <- earth_diameter_km * asin(sqrt(pmin(1, a))); x <- x[is.finite(x$km), ]
  m <- stats::aggregate(km ~ REGISTRY_ID + storm_id, x, min); names(m)[3] <- "min_km"
  out <- merge(pairs, m, by = c("REGISTRY_ID", "storm_id"), all.x = TRUE); out$exposed <- !is.na(out$min_km) & out$min_km <= max_km
  out
}

# Positive external outcomes: reported mass of a named contaminant in a FINAL report for an exposed facility-storm pair
hg_tceq_positive <- function(review, exposure, contaminants, units, exclude, report_type = "FINAL") {
  r <- merge(review, unique(exposure[exposure$exposed %in% TRUE, c("REGISTRY_ID", "storm_id")]), by = c("REGISTRY_ID", "storm_id"))
  e <- merge(r, contaminants[c("incident_id", "event_start", "report_type", "contaminant", "est_quantity", "units")], by = c("incident_id", "event_start", "report_type"))
  e$qty <- suppressWarnings(as.numeric(gsub(",", "", e$est_quantity)))
  e$positive_mass <- !is.na(e$qty) & e$qty > 0 & toupper(trimws(e$units)) %in% units & hg_present(e$contaminant) & !grepl(exclude, e$contaminant, ignore.case = TRUE)
  p <- unique(e[e$positive_mass & toupper(e$report_type) == report_type, c("REGISTRY_ID", "storm_id")]); rownames(p) <- NULL
  p$evidence_status <- rep("programmatic_candidate", nrow(p)); p$release_verification <- rep("not_independently_verified", nrow(p))
  list(evidence = e, positive = p)
}

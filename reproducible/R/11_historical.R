# 11_historical: chronological incident evidence, exposure denominators and historical contributions

# Storm periods from best-track fixes: first and last fix dates
hg_storm_periods <- function(tracks) {
  d <- as.Date(tracks$date); i <- split(seq_along(d), tracks$storm_id)
  data.frame(storm_id = names(i), storm_start = as.Date(vapply(i, function(k) min(d[k]), 0), origin = "1970-01-01"),
             storm_end = as.Date(vapply(i, function(k) max(d[k]), 0), origin = "1970-01-01"), stringsAsFactors = FALSE, row.names = NULL)
}

# Historical evidence: candidate facilities (B2, B5, B6 and B8 at the given threshold) of incidents in scope, crossed with every storm attribution
hg_history_evidence <- function(evidence, b8, threshold, incidents, attribution) {
  e <- hg_match_candidates(evidence, b8, threshold); e <- unique(e[e$incident_id %in% incidents$incident_id, c("incident_id", "REGISTRY_ID")])
  o <- merge(e, unique(attribution[c("incident_id", "storm_id", "method")]), by = "incident_id")
  o$incident_date <- as.Date(incidents$incident_date[match(o$incident_id, incidents$incident_id)])
  if (anyNA(o$incident_date)) stop("Incident dates missing for ", sum(is.na(o$incident_date)), " options")
  o <- unique(o[order(o$incident_id, o$REGISTRY_ID, o$storm_id), ]); rownames(o) <- NULL
  attr(o, "edges") <- c(edges = nrow(e), incidents = length(unique(e$incident_id)), threshold = threshold)
  o
}

# Rolling chronological eligibility: an incident enters a target only when its date and the end of every storm it may be attributed to precede the target's first fix
hg_history_options <- function(options, periods, targets, population = NULL) {
  o <- merge(options, periods, by = "storm_id")
  if (nrow(o) != nrow(options) || anyNA(o$storm_end)) stop("Attributed storms missing from the storm periods")
  o <- o[c("incident_id", "REGISTRY_ID", "storm_id", "method", "incident_date", "storm_start", "storm_end")]
  latest <- tapply(pmax(o$incident_date, o$storm_end), o$incident_id, max)
  res <- lapply(targets, function(sid) {
    cutoff <- periods$storm_start[match(sid, periods$storm_id)]; if (is.na(cutoff)) stop("Target storm without a period: ", sid)
    h <- o[o$incident_id %in% names(latest)[latest < cutoff], , drop = FALSE]
    if (any(h$storm_id == sid) || any(h$incident_date >= cutoff) || any(h$storm_end >= cutoff)) stop("Temporal leakage for target ", sid)
    h$target_storm <- rep(sid, nrow(h))
    h$in_target_population <- if (is.null(population)) rep(NA, nrow(h)) else h$REGISTRY_ID %in% population$REGISTRY_ID[population$target_storm == sid]
    n <- table(h$incident_id)
    list(h = h, a = data.frame(target_storm = sid, cutoff = cutoff, historical_incidents = length(n), ambiguous_incidents = sum(n > 1), historical_facilities = length(unique(h$REGISTRY_ID)),
      assignment_options = nrow(h), relevant_incidents = length(unique(h$incident_id[h$in_target_population %in% TRUE])), relevant_facilities = length(unique(h$REGISTRY_ID[h$in_target_population %in% TRUE])),
      latest_incident = if (nrow(h)) max(h$incident_date) else as.Date(NA), latest_storm_end = if (nrow(h)) max(h$storm_end) else as.Date(NA)))
  })
  x <- do.call(rbind, lapply(res, `[[`, "h")); rownames(x) <- NULL
  list(options = x, audit = do.call(rbind, lapply(res, `[[`, "a")))
}

# Storm exposures: facilities registered by the storm (registry year, or registry date on or before the first fix) within a radius of any fix
hg_exposures <- function(grid, tracks, storms, radius_km, periods = NULL, rule = c("year", "date")) {
  rule <- match.arg(rule)
  x <- lapply(storms, function(sid) {
    t <- tracks[tracks$storm_id == sid, ]; if (!nrow(t)) stop("No track for exposure storm ", sid)
    g <- if (rule == "year") grid[!is.na(grid$registry_year) & grid$registry_year <= as.integer(substr(sid, 5, 8)), ] else grid[!is.na(grid$registry_date) & grid$registry_date <= periods$storm_start[match(sid, periods$storm_id)], ]
    if (!nrow(g)) return(NULL)
    km <- hg_track_min_km(as.numeric(t$latitude), as.numeric(t$longitude), g$lat, g$lon)
    data.frame(REGISTRY_ID = g$REGISTRY_ID[km <= radius_km], storm_id = rep(sid, sum(km <= radius_km)), min_km = km[km <= radius_km], stringsAsFactors = FALSE)
  })
  x <- do.call(rbind, x); if (anyDuplicated(x[c("REGISTRY_ID", "storm_id")])) stop("Duplicate facility-storm exposures"); rownames(x) <- NULL
  x
}

# Fixed target-specific denominators: D counts a facility's exposures to storms that ended before the target's first fix
hg_denominators <- function(exposure, targets, periods) {
  if (anyDuplicated(targets[c("REGISTRY_ID", "target_storm")])) stop("Duplicate target facilities")
  ends <- periods$storm_end[match(exposure$storm_id, periods$storm_id)]
  x <- do.call(rbind, lapply(split(targets, targets$target_storm), function(t) {
    cutoff <- periods$storm_start[match(t$target_storm[1], periods$storm_id)]
    n <- table(exposure$REGISTRY_ID[ends < cutoff])
    data.frame(REGISTRY_ID = t$REGISTRY_ID, target_storm = t$target_storm, D = as.integer(ifelse(t$REGISTRY_ID %in% names(n), n[t$REGISTRY_ID], 0L)), stringsAsFactors = FALSE)
  }))
  rownames(x) <- NULL; x
}

# Weight of one contributing option under a weighting; rational weights are returned as exact numerator and denominator
hg_weight <- function(D, weighting = c("original", "unweighted", "inverse_exposure", "inverse_square_root")) {
  w <- match.arg(weighting); one <- rep(1, length(D))
  switch(w, original = list(num = one, den = 1 + D, value = 1 / (1 + D), exact = TRUE), unweighted = list(num = one, den = one, value = one, exact = TRUE),
         inverse_exposure = list(num = one, den = D, value = 1 / D, exact = TRUE), inverse_square_root = list(num = one, den = rep(NA_real_, length(D)), value = 1 / sqrt(D), exact = FALSE))
}

# Contributions: every option kept; an option contributes when its facility is in the target population and was exposed to the attributed storm
hg_contributions <- function(options, exposure, denominators, weighting = "original") {
  o <- options; key <- function(a, b) paste(a, b, sep = "|")
  o$eligible_exposure <- key(o$REGISTRY_ID, o$storm_id) %in% key(exposure$REGISTRY_ID, exposure$storm_id)
  o$D <- denominators$D[match(key(o$REGISTRY_ID, o$target_storm), key(denominators$REGISTRY_ID, denominators$target_storm))]
  o$contributes <- !is.na(o$D) & o$eligible_exposure
  if (any(o$contributes & o$D < 1)) stop("A contributing option has no prior exposure in its denominator")
  w <- hg_weight(o$D, weighting)
  o$weighting <- rep(weighting, nrow(o)); o$contribution_num <- ifelse(o$contributes, w$num, 0); o$contribution_den <- ifelse(o$contributes, w$den, 1)
  o$contribution <- ifelse(o$contributes, w$value, 0)
  o$options_k <- as.integer(stats::ave(seq_len(nrow(o)), o$target_storm, o$incident_id, FUN = length))
  o
}

# Per-target audit of denominators and contributions
hg_history_audit <- function(denominators, contributions) {
  a <- do.call(rbind, lapply(split(denominators, denominators$target_storm), function(d) data.frame(target_storm = d$target_storm[1], facilities = nrow(d), prior_exposed = sum(d$D > 0),
    median_exposures = stats::median(d$D), max_exposures = max(d$D))))
  c <- contributions; b <- do.call(rbind, lapply(split(c, c$target_storm), function(x) data.frame(target_storm = x$target_storm[1], assignment_options = nrow(x),
    contributing_options = sum(x$contributes), contributing_incidents = length(unique(x$incident_id[x$contributes])), contributing_facilities = length(unique(x$REGISTRY_ID[x$contributes])))))
  a <- merge(a, if (is.null(b)) data.frame(target_storm = character(), assignment_options = integer(), contributing_options = integer(), contributing_incidents = integer(), contributing_facilities = integer()) else b, by = "target_storm", all.x = TRUE)
  a[is.na(a)] <- 0; a
}

# Historical evidence for a set of target storms: chronological options, exposures, denominators and contributions
hg_history <- function(options, periods, targets, population, grid, tracks, exposure_storms, radius_km, weighting = "original", rule = "year") {
  h <- hg_history_options(options, periods, targets, population)
  ex <- hg_exposures(grid, tracks, exposure_storms, radius_km, periods, rule)
  den <- hg_denominators(ex, population, periods)
  con <- hg_contributions(h$options, ex, den, weighting)
  list(options = h$options, rolling_audit = h$audit, exposure = ex, denominators = den, contributions = con, audit = hg_history_audit(den, con))
}

# Candidate historical evidence rebuilt from provider records: registry rules B1-B6 against the FRS inventory, B8 for incidents without a candidate,
# and storm attribution; every link is an algorithmic candidate and the B8 threshold is provisional
hg_history_candidates <- function(incidents, frs, match_rules, threshold, study, tracks, state_exposure, attribution_rules, period, b8_floor = 0.85) {
  i <- data.frame(incident_id = incidents$incident_id, workbook_year = incidents$workbook_year, LOCATION_NEAREST_CITY = incidents$LOCATION_NEAREST_CITY, LOCATION_ADDRESS = incidents$LOCATION_ADDRESS,
                  RESPONSIBLE_COMPANY = incidents$responsible_company, incident_date = as.Date(incidents$incident_date), stringsAsFactors = FALSE)
  for (k in setdiff(c("REGISTRY_ID", "PRIMARY_NAME", "LOCATION_ADDRESS", "CITY_NAME", "POSTAL_CODE", "LATITUDE83", "LONGITUDE83", "CREATE_DATE", "NAICS_CODES", "PGM_SYS_ACRNMS"), names(frs))) frs[[k]] <- NA_character_
  r <- hg_match_registry(i, frs, match_rules)
  b8 <- hg_match_b8(i[i$incident_id %in% r$incidents$incident_id[r$incidents$n_candidates == 0], ], frs, b8_floor)
  fin <- hg_match_final(r$incidents, if (is.null(b8)) data.frame(incident_id = character(), REGISTRY_ID = character(), similarity = numeric()) else b8, threshold)
  bu <- if (is.null(b8)) NULL else b8[b8$similarity >= threshold & b8$incident_id %in% fin$incident_id[fin$final_status == "Unique" & fin$n_candidates == 0], ]
  bc <- if (is.null(bu) || !nrow(bu)) NULL else data.frame(incident_id = bu$incident_id, REGISTRY_ID = bu$REGISTRY_ID, lat = as.numeric(frs$LATITUDE83[match(bu$REGISTRY_ID, frs$REGISTRY_ID)]),
                                                         lon = as.numeric(frs$LONGITUDE83[match(bu$REGISTRY_ID, frs$REGISTRY_ID)]))
  at <- hg_storm_attribution(incidents, study, tracks, state_exposure, hg_attribution_coords(r$evidence, fin, b8_coords = bc), attribution_rules, period)
  o <- hg_history_evidence(r$evidence, b8, threshold, incidents, at$attribution)
  o$link_state <- "algorithmic_candidate"; o$b8_threshold_state <- "provisional"
  list(options = o, matching = fin, evidence = r$evidence, b8 = b8, attribution = at$attribution)
}

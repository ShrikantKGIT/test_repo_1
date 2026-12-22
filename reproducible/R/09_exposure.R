# Corridor screening: planar distance to the storm track line (a geographic screen, not a measured exposure)
hg_track_distance <- function(points, track, crs, corridor_miles = NULL) {
  line <- hg_transform(attr(track, "line"), crs)
  d <- as.numeric(sf::st_distance(hg_transform(points, crs), line))[seq_len(nrow(points))]
  out <- data.frame(distance_m = d, distance_miles = d / 1609.344)
  if (!is.null(corridor_miles)) out$within_corridor <- out$distance_miles <= corridor_miles
  out
}

# Reported wind-radius exposure at every best-track fix: great-circle distance, storm-relative quadrant and quadrant radii
hg_radius_exposure <- function(track, facilities, id, thresholds = c(34, 50, 64), earth_nm = 3440.065, prefix = "storm_", time_basis = c("fix", "date_truncated")) {
  r <- pi / 180; lat2 <- facilities$latitude * r; lon2 <- facilities$longitude * r
  if (match.arg(time_basis) == "date_truncated") track$datetime_utc <- as.POSIXct(as.Date(track$datetime_utc), tz = "UTC")
  if (any(!is.finite(lat2) | !is.finite(lon2))) stop("Facilities need finite coordinates")
  obs <- lapply(seq_len(nrow(track)), function(j) {
    lat1 <- track$latitude[j] * r; dl <- lon2 - track$longitude[j] * r
    a <- pmin(1, pmax(0, sin((lat2 - lat1) / 2)^2 + cos(lat1) * cos(lat2) * sin(dl / 2)^2))
    dnm <- earth_nm * 2 * atan2(sqrt(a), sqrt(1 - a))
    brg <- (atan2(sin(dl) * cos(lat2), cos(lat1) * sin(lat2) - sin(lat1) * cos(lat2) * cos(dl)) / r + 360) %% 360
    q <- ifelse(brg < 90, "ne", ifelse(brg < 180, "se", ifelse(brg < 270, "sw", "nw")))
    o <- data.frame(id = facilities[[id]], observation_index = j, datetime_utc = track$datetime_utc[j], distance_nm = dnm, distance_miles = dnm * 1.150779448, bearing_deg = brg, quadrant = toupper(q), stringsAsFactors = FALSE)
    for (k in thresholds) { rad <- vapply(q, function(z) track[[paste0("r", k, "_", z)]][j], numeric(1)); o[[paste0("radius_", k, "kt_nm")]] <- unname(rad); o[[paste0("inside_", k, "kt")]] <- ifelse(is.na(rad), NA, dnm <= rad) }
    o
  })
  obs <- do.call(rbind, obs); names(obs)[1] <- id
  any_inside <- function(x) if (any(x %in% TRUE)) TRUE else if (any(!is.na(x))) FALSE else NA
  hours <- function(t, x) {
    if (length(t) < 2) return(c(NA_real_, NA_real_))
    dt <- as.numeric(difftime(t[-1], t[-length(t)], units = "hours")); ok <- is.finite(dt) & dt >= 0; known <- ok & !is.na(x[-length(x)]) & !is.na(x[-1])
    c(if (sum(dt[known]) > 0) sum(dt[known] * (as.numeric(x[-length(x)][known]) + as.numeric(x[-1][known])) / 2) else NA_real_, if (sum(dt[ok]) > 0) 100 * sum(dt[known]) / sum(dt[ok]) else NA_real_)
  }
  summ <- do.call(rbind, lapply(split(obs, factor(obs[[id]], levels = unique(facilities[[id]]))), function(d) {
    d <- d[order(d$datetime_utc), ]
    e <- vapply(thresholds, function(k) any_inside(d[[paste0("inside_", k, "kt")]]), logical(1))
    top <- if (any(e %in% TRUE)) max(thresholds[e %in% TRUE]) else if (identical(e[1], FALSE)) 0L else NA_integer_
    out <- data.frame(id = d[[id]][1], min_center_distance_nm = min(d$distance_nm), min_center_distance_miles = min(d$distance_miles), stringsAsFactors = FALSE)
    for (k in seq_along(thresholds)) out[[paste0("inside_", thresholds[k], "kt")]] <- e[k]
    out$max_wind_threshold_kt <- as.integer(top)
    for (k in thresholds) { h <- hours(d$datetime_utc, d[[paste0("inside_", k, "kt")]]); out[[paste0("hours_", k, "kt_est")]] <- h[1]; out[[paste0(k, "kt_temporal_coverage_pct")]] <- h[2] }
    out
  }))
  cat <- c(`64` = "hurricane_force_64kt", `50` = "strong_tropical_storm_50kt", `34` = "tropical_storm_34kt", `0` = "outside_reported_wind_radii")
  summ$max_wind_category <- ifelse(is.na(summ$max_wind_threshold_kt), "insufficient_34kt_radius_data", cat[as.character(summ$max_wind_threshold_kt)])
  names(summ)[-1] <- paste0(prefix, names(summ)[-1]); names(summ)[1] <- id
  nest <- sum(obs$inside_64kt %in% TRUE & obs$inside_50kt %in% FALSE) + sum(obs$inside_50kt %in% TRUE & obs$inside_34kt %in% FALSE)
  qa <- rbind(hg_qa("radius_exposure", "facility_observation_rows", nrow(obs), nrow(facilities) * nrow(track)), hg_qa("radius_exposure", "radius_nesting_violations", nest, 0))
  hg_qa_stop(qa)
  message("Wind-radius exposure: ", nrow(facilities), " facilities x ", nrow(track), " fixes")
  list(observations = obs, facilities = summ, qa = qa)
}

# Screening classes combining corridor distance and reported radii; labels state that these are screens
hg_screening_levels <- function(x, prefix, corridor_miles) {
  w <- x[[paste0(prefix, "inside_34kt")]]; within <- x$within_corridor
  x[[paste0(prefix, "reported_wind_exposure")]] <- w
  x[[paste0(prefix, "screening_only")]] <- within & !w
  x[[paste0(prefix, "hazard_level")]] <- ifelse(x[[paste0(prefix, "inside_64kt")]], "64kt_hurricane_force", ifelse(x[[paste0(prefix, "inside_50kt")]], "50kt_strong_tropical_storm",
    ifelse(w, "34kt_tropical_storm", ifelse(within, paste0(corridor_miles, "mi_screening_only"), paste0("outside_", corridor_miles, "mi_screening")))))
  x[[paste0(prefix, "distance_decay_", corridor_miles, "mi")]] <- pmax(0, 1 - x$distance_miles / corridor_miles)
  x
}

# Facility chemical-release magnitude from TRI records in pounds; unknown units are not converted
hg_tri_release <- function(chemicals, ids, conversion = c(POUND = 1, POUNDS = 1, LB = 1, LBS = 1, GRAM = 0.00220462262185, GRAMS = 0.00220462262185, G = 0.00220462262185, KILOGRAM = 2.20462262185, KILOGRAMS = 2.20462262185, KG = 2.20462262185)) {
  u <- toupper(trimws(chemicals$unit_of_measure)); cf <- unname(conversion[u])
  fields <- c(total_air = "total_air", water = "water", land = "land", underground = "underground", onsite_release = "onsite_release", offsite_release = "offsite_release",
              transfer = "transfer_total", recycling_transfer = "recycling_transfer", treatment_transfer = "treatment_transfer", recovery_transfer = "recovery_transfer", production_waste = "production_waste")
  for (k in fields) chemicals[[paste0(k, "_lb")]] <- as.numeric(chemicals[[k]]) * cf
  s <- function(v) if (all(is.na(v))) NA_real_ else sum(v, na.rm = TRUE)
  flag <- function(v) sum(toupper(trimws(v)) %in% c("YES", "Y", "TRUE", "1"))
  by <- split(chemicals, factor(chemicals$tri_facility_id, levels = ids))
  out <- do.call(rbind, lapply(ids, function(i) { d <- by[[i]]; ch <- trimws(d$tri_chem_id); ch <- ch[!is.na(ch) & ch != ""]
    r <- data.frame(tri_facility_id = i, chemical_records = nrow(d), unique_chemicals = length(unique(ch)), carcinogen_chemicals = flag(d$carcinogen), pbt_chemicals = flag(d$pbt), pfas_chemicals = flag(d$pfas))
    for (k in names(fields)) r[[paste0("total_", if (k %in% c("total_air", "water", "land", "underground")) paste0(sub("^total_", "", k), "_release") else k, "_lb")]] <- s(d[[paste0(fields[[k]], "_lb")]])
    r }))
  attr(out, "unknown_unit_records") <- sum(is.na(cf) & !is.na(chemicals$tri_chem_id))
  out
}

# Minimum great-circle distance from facilities to best-track fixes via nearest neighbours on the unit sphere
hg_track_min_km <- function(track_lat, track_lon, lat, lon, earth_km = 6371) {
  xyz <- function(a, b) { a <- a * pi / 180; b <- b * pi / 180; cbind(cos(a) * cos(b), cos(a) * sin(b), sin(a)) }
  nn <- RANN::nn2(xyz(track_lat, track_lon), xyz(lat, lon), k = 1)
  2 * earth_km * asin(pmin(1, nn$nn.dists[, 1] / 2))
}

# Wind model verification: the installed stormwindmodel must be the pinned version and commit; nothing is installed here
hg_wind_model_check <- function(cfg) {
  w <- cfg$universal$runtime$wind_model
  d <- suppressWarnings(utils::packageDescription("stormwindmodel"))
  if (!is.list(d)) stop("stormwindmodel is not installed; install the pinned commit during environment setup")
  sha <- d$RemoteSha %||% NA_character_
  ok <- c(version = identical(d$Version, w$version), commit = is.na(sha) || identical(sha, w$commit))
  if (!all(ok)) stop("stormwindmodel ", d$Version, " (", sha, ") differs from pinned ", w$version, " (", w$commit, ")")
  if (is.na(sha)) warning("stormwindmodel commit not recorded by the installer; version matches ", w$version)
  invisible(data.frame(package = "stormwindmodel", version = d$Version, commit = sha, weathermetrics = as.character(utils::packageVersion("weathermetrics"))))
}

# Track input for the wind model: one fix per time, winds in knots, times as YYYYMMDDHHMM
hg_model_track <- function(track) {
  x <- unique(data.frame(date = paste0(format(as.Date(track$date), "%Y%m%d"), sprintf("%04d", as.integer(gsub(":", "", track$time)))), latitude = as.numeric(track$latitude),
                         longitude = as.numeric(track$longitude), wind = as.numeric(track$wind_kt), stringsAsFactors = FALSE))
  x <- x[order(x$date), ]; rownames(x) <- NULL
  if (anyNA(x) || anyDuplicated(x$date) || any(nchar(x$date) != 12)) stop("Model track has missing values or duplicate times")
  x
}

# Retrospective wind-field reconstruction (stormwindmodel); outputs are modelled conditions, not observations
hg_wind_field <- function(track, grid, settings = list(), batch = 2000, land_sea = c("model_landmask", "all_land")) {
  if (!all(c("gridid", "glat", "glon") %in% names(grid))) stop("Grid needs gridid, glat and glon")
  if (anyDuplicated(grid$gridid)) stop("Duplicate grid identifiers")
  if (is.null(grid$glandsea)) grid$glandsea <- if (match.arg(land_sea) == "all_land") TRUE else mapply(stormwindmodel::check_over_land, grid$glat, grid$glon)
  args <- settings[intersect(names(settings), c("tint", "gust_duration_cut", "sust_duration_cut", "max_dist"))]
  w <- do.call(rbind, lapply(split(grid, ceiling(seq_len(nrow(grid)) / batch)), function(g) as.data.frame(do.call(stormwindmodel::get_grid_winds, c(list(hurr_track = track, grid_df = g[c("gridid", "glat", "glon", "glandsea")]), args)))))
  if (nrow(w) != nrow(grid) || anyDuplicated(w$gridid)) stop("Wind model output does not match the grid")
  w <- merge(w, grid, by = "gridid", sort = FALSE); w <- w[match(grid$gridid, w$gridid), ]; rownames(w) <- NULL
  w$wind_basis <- "modelled retrospective reconstruction"
  message("Wind field: ", nrow(w), " grid points")
  w
}

# Wind QC: modelled maxima above the best-track peak, separated by land and water points
hg_wind_qc <- function(w, track, knots_to_ms = 0.514444) {
  peak <- max(track$wind) * knots_to_ms
  w$above_track_peak <- w$vmax_sust > peak
  list(data = w, summary = data.frame(track_peak_ms = peak, points = nrow(w), above_peak_land = sum(w$above_track_peak & w$glandsea), above_peak_water = sum(w$above_track_peak & !w$glandsea),
                                      max_sust = max(w$vmax_sust), max_gust = max(w$vmax_gust)))
}

# Modelled winds against observed peaks; errors are model minus observation
hg_wind_validation <- function(model, obs, by = c("gridid" = "station")) {
  v <- merge(model, obs, by.x = names(by), by.y = by)
  v$sust_error <- v$vmax_sust - v$obs_sust; v$gust_error <- v$vmax_gust - v$obs_gust
  list(data = v, summary = data.frame(points = nrow(v), sust_mae = mean(abs(v$sust_error), na.rm = TRUE), gust_mae = mean(abs(v$gust_error), na.rm = TRUE),
                                      sust_spearman = suppressWarnings(stats::cor(v$obs_sust, v$vmax_sust, method = "spearman", use = "complete.obs"))))
}

# Facility grid for one storm: registered by the storm year, valid coordinates and within the track distance limit
hg_storm_grid <- function(frs, track, storm_year, max_km, bounds = list(lat = c(24, 50), lon = c(-125, -66)), pivot = 26L, id = "REGISTRY_ID", storm_start = NULL) {
  y <- hg_frs_year(frs$CREATE_DATE, pivot)
  g <- data.frame(gridid = frs[[id]], glat = as.numeric(frs$LATITUDE83), glon = as.numeric(frs$LONGITUDE83), registry_year = y$registry_year, registry_year_rule = y$registry_year_rule,
                  registry_date = hg_frs_date(frs$CREATE_DATE, pivot), stringsAsFactors = FALSE)
  g <- g[!is.na(g$glat) & !is.na(g$glon) & g$glat >= bounds$lat[1] & g$glat <= bounds$lat[2] & g$glon >= bounds$lon[1] & g$glon <= bounds$lon[2] & !is.na(g$registry_year), ]
  g <- g[!duplicated(g$gridid), ]
  g <- if (is.null(storm_start)) hg_facility_eligibility(g, storm_year) else transform(g, eligible = !is.na(registry_date) & registry_date <= as.Date(storm_start))   # date rule: CREATE_DATE on or before the storm start
  g <- g[g$eligible, setdiff(names(g), c("eligible", "eligibility_reason"))]
  g$min_km <- hg_track_min_km(track$latitude, track$longitude, g$glat, g$glon)
  g <- g[g$min_km <= max_km, ]; rownames(g) <- NULL
  message("Storm grid: ", nrow(g), " facilities registered by ", storm_year, " within ", max_km, " km")
  g
}

# One storm's facility environment from provider inputs: eligible facilities, modelled wind, PRISM rainfall, population within a radius and TRI reporter status
hg_storm_environment <- function(storm, track, frs, rain_files, blocks, tri_ids, tri_year, census_year, settings, max_km = 200, radius_m = 1000, crs = 5070, point_crs = 4269, land_sea = "model_landmask") {
  g <- hg_storm_grid(frs, track, as.integer(format(as.Date(storm$start_date), "%Y")), max_km, storm_start = storm$start_date)
  if (!nrow(g)) { d <- hg_environment(storm$storm_id, data.frame(gridid = character(), glat = numeric(), glon = numeric(), min_km = numeric(), vmax_sust = numeric(), vmax_gust = numeric(), glandsea = logical()),
      data.frame(id = character(), total_rain_mm = numeric(), max_daily_rain_mm = numeric(), complete = logical()), data.frame(id = character(), population_1km = numeric()), tri_ids, tri_year, census_year)
    d$registry_date <- as.Date(character()); return(hg_environment_qc(d, max(as.numeric(track$wind_kt), na.rm = TRUE) * 0.514444, storm$start_date, max_km)) }   # no eligible facility within reach
  w <- hg_wind_field(hg_model_track(track), g, settings, land_sea = land_sea)
  p <- sf::st_as_sf(data.frame(id = g$gridid, lon = g$glon, lat = g$glat), coords = c("lon", "lat"), crs = point_crs)
  pop <- data.frame(id = g$gridid, population_1km = hg_population_within(p, blocks, radius_m, crs))
  d <- hg_environment(storm$storm_id, w, hg_rainfall(p, rain_files, g$gridid), pop, tri_ids, tri_year, census_year)
  d$registry_date <- g$registry_date[match(d$REGISTRY_ID, g$gridid)]
  hg_environment_qc(d, max(as.numeric(track$wind_kt), na.rm = TRUE) * 0.514444, storm$start_date, max_km)
}

# Facility-storm environmental table from independently computed components
hg_environment <- function(storm_id, wind, rain, population, tri_ids, tri_year, census_year) {
  for (z in list(wind$gridid, rain$id, population$id)) if (anyDuplicated(z)) stop("Duplicate facility identifiers in an environmental component")
  if (!setequal(wind$gridid, rain$id) || !setequal(wind$gridid, population$id)) stop("Environmental components cover different facilities")
  d <- data.frame(REGISTRY_ID = wind$gridid, storm_id = rep(storm_id, length(wind$gridid)), glat = wind$glat, glon = wind$glon, min_km = wind$min_km, vmax_sust = wind$vmax_sust, vmax_gust = wind$vmax_gust, glandsea = wind$glandsea, stringsAsFactors = FALSE)
  m <- match(d$REGISTRY_ID, rain$id); d$total_rain_mm <- rain$total_rain_mm[m]; d$max_daily_rain_mm <- rain$max_daily_rain_mm[m]; d$rain_complete <- rain$complete[m]
  d$census_year <- rep(as.integer(census_year), nrow(d)); d$population_1km <- population$population_1km[match(d$REGISTRY_ID, population$id)]
  d$tri_year <- rep(tri_year, nrow(d)); d$tri_reporter_matched <- d$REGISTRY_ID %in% tri_ids
  d
}

# Physical, completeness and temporal checks; facilities failing any check are not score-ready and keep their reason
hg_environment_qc <- function(d, track_peak_ms, storm_start, max_km) {
  sy <- as.integer(format(as.Date(storm_start), "%Y"))
  d$bad_distance <- !is.finite(d$min_km) | d$min_km < 0 | d$min_km > max_km + 1e-6
  d$bad_wind <- !is.finite(d$vmax_sust) | d$vmax_sust < 0
  d$bad_rain <- d$rain_complete & (!is.finite(d$total_rain_mm) | !is.finite(d$max_daily_rain_mm) | d$total_rain_mm < 0 | d$max_daily_rain_mm < 0 | d$max_daily_rain_mm > d$total_rain_mm + 0.001)
  d$bad_population <- !is.finite(d$population_1km) | d$population_1km < 0
  d$bad_year <- d$tri_year >= sy | d$census_year >= sy
  d$wind_above_track <- d$vmax_sust > track_peak_ms
  d$score_ready <- !d$bad_distance & !d$bad_wind & !d$bad_rain & !d$bad_population & !d$bad_year & d$rain_complete %in% TRUE
  d$not_ready_reason <- ifelse(d$score_ready, NA, ifelse(!d$rain_complete %in% TRUE, "rainfall_incomplete", "failed_physical_or_temporal_check"))
  s <- data.frame(facilities = nrow(d), score_ready = sum(d$score_ready), tri_matched = sum(d$tri_reporter_matched), bad_distance = sum(d$bad_distance), bad_wind = sum(d$bad_wind),
                  bad_rain = sum(d$bad_rain, na.rm = TRUE), bad_population = sum(d$bad_population), bad_year = sum(d$bad_year),
                  above_track_land = sum(d$wind_above_track & d$glandsea), above_track_water = sum(d$wind_above_track & !d$glandsea))
  message("Environment QC: ", s$score_ready, " of ", s$facilities, " facility-storm rows score-ready")
  list(data = d, summary = s)
}

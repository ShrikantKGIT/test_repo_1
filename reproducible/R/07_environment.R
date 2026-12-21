# County boundaries with the boundary product identified from its schema; the product is never substituted silently
hg_counties <- function(path, state_fips, crs, layer = NULL, expected = NULL, required_product = NULL) {
  x <- if (grepl("\\.zip$", path, ignore.case = TRUE)) sf::st_read(paste0("/vsizip/", path), quiet = TRUE) else hg_read(path, layer = layer)
  names(x)[names(x) != attr(x, "sf_column")] <- toupper(names(x)[names(x) != attr(x, "sf_column")])
  if (!all(c("STATEFP", "GEOID", "NAME") %in% names(x))) stop("County layer lacks STATEFP, GEOID or NAME")
  product <- if (any(c("AFFGEOID", "STUSPS", "STATE_NAME") %in% names(x))) "cartographic_boundary" else if (any(c("MTFCC", "FUNCSTAT", "CLASSFP") %in% names(x))) "tiger_line" else "unidentified"
  x <- x[x$STATEFP %in% state_fips, c("STATEFP", "GEOID", "NAME")]
  if (!is.null(expected) && nrow(x) != expected) stop("Expected ", expected, " counties, found ", nrow(x))
  if (anyDuplicated(x$GEOID)) stop("Duplicate county GEOIDs")
  if (!is.null(required_product) && product != required_product) warning("County boundary product is ", product, "; the configured method requires ", required_product)
  x <- hg_transform(sf::st_make_valid(x), crs)
  attr(x, "boundary_product") <- product
  message("Counties loaded: ", nrow(x), " (", product, ")")
  x
}

# Records whose county assignment depends on the boundary product
hg_boundary_compare <- function(points, a, b, crs, id) {
  ja <- hg_county_join(points, a, crs, boundary_recovery = FALSE); jb <- hg_county_join(points, b, crs, boundary_recovery = FALSE)
  d <- which(!mapply(identical, ja$county_geoids, jb$county_geoids))
  data.frame(id = points[[id]][d], county_geoids_a = ja$county_geoids[d], county_geoids_b = jb$county_geoids[d],
             product_a = attr(a, "boundary_product") %||% NA, product_b = attr(b, "boundary_product") %||% NA, stringsAsFactors = FALSE)
}

# Data vintages available before an event; later information is never used for a historical assessment
hg_vintage <- function(event_date, vintages = NULL, rule = c("latest_before_year", "report_year_lag"), cutover = "07-01") {
  d <- as.Date(event_date); y <- as.integer(format(d, "%Y"))
  switch(match.arg(rule),
    latest_before_year = vapply(y, function(k) { v <- as.integer(vintages[vintages < k]); if (length(v)) max(v) else NA_integer_ }, integer(1)),
    report_year_lag = y - ifelse(format(d, "%m-%d") >= cutover, 1L, 2L))
}

# Census block population points for one vintage; state totals are checked against the published total
hg_census_blocks <- function(path, vintage, state_total = NULL, sf1_positions = NULL, crs = 5070, point_crs = 4269) {
  if (vintage == 2000) {
    p <- sf1_positions
    src <- hg_extract(path, "geo")
    x <- readLines(src, encoding = "latin1", warn = FALSE)
    cut <- function(v, k) substr(v, p[[k]][1], p[[k]][2])
    total <- as.numeric(cut(x[cut(x, "sumlev") == "040" & cut(x, "geocomp") == "00"], "pop100"))
    x <- x[cut(x, "sumlev") == "101" & cut(x, "geocomp") == "00"]
    co <- function(v) { v <- as.numeric(v); ifelse(abs(v) > 180, v / 1e6, v) }
    b <- data.frame(GEOID = paste0(cut(x, "state"), cut(x, "county"), cut(x, "tract"), cut(x, "block")), population = as.numeric(cut(x, "pop100")),
                    lat = co(cut(x, "intptlat")), lon = co(cut(x, "intptlon")), stringsAsFactors = FALSE)
    pts <- sf::st_as_sf(b, coords = c("lon", "lat"), crs = point_crs); method <- "SF1 internal point"
  } else if (vintage == 2010) {
    b <- sf::st_read(paste0("/vsizip/", path), quiet = TRUE)
    if (!all(c("POP10", "BLOCKID10") %in% names(b))) stop("2010 block file lacks POP10 or BLOCKID10")
    total <- sum(b$POP10); b <- sf::st_transform(b, crs)
    pts <- sf::st_sf(GEOID = b$BLOCKID10, population = b$POP10, geometry = sf::st_point_on_surface(sf::st_geometry(b))); method <- "point on block surface"
  } else {
    db <- foreign::read.dbf(hg_extract(path, "\\.dbf$"), as.is = TRUE)
    if (!all(c("POP20", "GEOID20", "INTPTLAT20", "INTPTLON20") %in% names(db))) stop("2020 block file lacks population or internal point fields")
    b <- data.frame(GEOID = db$GEOID20, population = db$POP20, lat = as.numeric(db$INTPTLAT20), lon = as.numeric(db$INTPTLON20), stringsAsFactors = FALSE); total <- sum(b$population)
    pts <- sf::st_as_sf(b, coords = c("lon", "lat"), crs = 4269); method <- "TIGER internal point"
  }
  if (anyDuplicated(pts$GEOID) || anyNA(pts$population)) stop("Census blocks have duplicate identifiers or missing population")
  if (!is.null(state_total) && (length(total) != 1 || total != state_total || sum(pts$population) != state_total)) stop("Census ", vintage, " population does not match the published state total")
  pts <- hg_transform(pts[pts$population > 0, ], crs)
  attr(pts, "vintage") <- vintage; attr(pts, "point_method") <- method
  message("Census ", vintage, " blocks: ", nrow(pts), " populated blocks (", method, ")")
  pts
}

# Population of blocks whose representative point lies within a radius (buffer polygon reproduces the original method)
hg_population_within <- function(points, blocks, radius_m, crs, method = c("buffer_polygon", "distance")) {
  p <- hg_transform(points, crs)
  hit <- if (match.arg(method) == "buffer_polygon") sf::st_intersects(sf::st_buffer(p, radius_m), blocks) else sf::st_is_within_distance(p, blocks, radius_m)
  vapply(hit, function(i) sum(blocks$population[i]), numeric(1))
}

# CDL broad classes from configuration: scalars are single codes, pairs are inclusive code ranges
hg_cdl_classes <- function(spec) lapply(spec, function(v) unlist(lapply(v, function(z) if (length(z) == 2) seq(z[[1]], z[[2]]) else z)))

# Land-cover composition within facility buffers (CDL); unclassified area lowers coverage instead of being treated as a class
hg_cdl_composition <- function(facilities, raster, buffers, classes, id = "tri_facility_id") {
  r <- if (inherits(raster, "SpatRaster")) raster else terra::rast(raster)
  pts <- terra::project(terra::vect(as.data.frame(sf::st_drop_geometry(facilities)), geom = c("longitude", "latitude"), crs = "EPSG:4326"), terra::crs(r))
  grp <- function(code) { g <- rep("other_or_unknown", length(code)); for (k in names(classes)) g[code %in% classes[[k]]] <- k; g }
  levels <- c(names(classes), "other_or_unknown"); cell <- abs(prod(terra::res(r)))
  out <- list(); cls <- list()
  for (radius in buffers) {
    e <- terra::extract(r, terra::buffer(pts, width = radius), exact = TRUE)
    w <- if ("fraction" %in% names(e)) e$fraction else 1
    e <- data.frame(ID = e$ID, code = suppressWarnings(as.integer(e[[setdiff(names(e), c("ID", "fraction", "weight", "cell"))[1]]])), w = w)
    e <- e[!is.na(e$code), ]; e$group <- grp(e$code)
    for (i in seq_along(pts)) {
      v <- e[e$ID == i, ]; tot <- sum(v$w)
      sh <- stats::setNames(rep(0, length(levels)), levels); dom_code <- NA_integer_; dom_group <- NA_character_
      if (nrow(v) && tot > 0) {
        cs <- stats::aggregate(w ~ code + group, v, sum); gs <- stats::aggregate(w ~ group, v, sum)
        sh[gs$group] <- gs$w / tot; dom_code <- cs$code[which.max(cs$w)]; dom_group <- gs$group[which.max(gs$w)]
        cls[[length(cls) + 1L]] <- data.frame(id = facilities[[id]][i], buffer_m = radius, cdl_code = cs$code, broad_class = cs$group, pixel_weight = cs$w, share = cs$w / tot)
      }
      out[[length(out) + 1L]] <- data.frame(id = facilities[[id]][i], buffer_m = radius, cdl_coverage_percent = round(min(100, 100 * tot * cell / (pi * radius^2)), 4),
                                            dominant_cdl_code = dom_code, dominant_broad_class = dom_group, t(sh), check.names = FALSE)
    }
  }
  f <- do.call(rbind, out); names(f)[names(f) == "id"] <- id
  names(f)[names(f) %in% levels] <- paste0(sub("other_or_unknown", "other_unknown", names(f)[names(f) %in% levels]), "_share")
  f$broad_share_sum <- rowSums(f[grep("_share$", names(f))])
  if (all(c("cropland_share", "pasture_hay_share") %in% names(f))) f$agriculture_share <- f$cropland_share + f$pasture_hay_share
  if (any(f$cdl_coverage_percent < 99)) warning(sum(f$cdl_coverage_percent < 99), " facility buffers have less than 99 percent CDL coverage")
  message("CDL composition: ", nrow(f), " facility buffers")
  list(features = f, classes = do.call(rbind, cls))
}

# PRISM daily precipitation through the prism package; files are acquisition outputs, not scientific inputs to edit
hg_prism_files <- function(dates, dir, resolution = "4km") {
  prism::prism_set_dl_dir(dir)
  prism::get_prism_dailys(type = "ppt", dates = as.Date(dates), resolution = resolution, keepZip = TRUE)
  pd <- prism::prism_archive_subset("ppt", "daily", dates = as.character(dates), resolution = resolution)
  if (!setequal(prism::pd_get_date(pd), as.character(dates))) stop("PRISM archive lacks requested dates")
  prism::pd_to_file(pd)
}

# PRISM daily grids from archived provider files (one zip per day); the grid inside each zip is read in place
hg_prism_snapshot <- function(dates, dir, pattern = "prism_%s.zip") {
  f <- file.path(dir, sprintf(pattern, format(as.Date(dates), "%Y%m%d")))
  if (any(miss <- !file.exists(f))) stop("PRISM archive lacks ", sum(miss), " date(s): ", paste(format(as.Date(dates)[miss]), collapse = ", "))
  vapply(f, function(z) { b <- grep("\\.bil$", utils::unzip(z, list = TRUE)$Name, value = TRUE); if (length(b) != 1) stop(basename(z), ": expected one .bil grid"); paste0("/vsizip/", z, "/", b) }, "", USE.NAMES = FALSE)
}

# Storm-period rainfall at facilities: total and maximum daily values; incomplete days stay missing
hg_rainfall <- function(points, files, ids) {
  r <- terra::rast(files)
  v <- as.matrix(terra::extract(r, terra::project(terra::vect(sf::st_transform(points, 4326)), terra::crs(r)))[, -1, drop = FALSE])
  complete <- stats::complete.cases(v)
  data.frame(id = ids, total_rain_mm = rowSums(v), max_daily_rain_mm = apply(v, 1, max), complete = complete, days = ncol(v), stringsAsFactors = FALSE)
}

# FEMA effective flood-zone designation at facilities (susceptibility, not observed storm flooding)
hg_flood_zones <- function(points, zones, ids, effective_note = "effective NFHL at acquisition date") {
  names(zones)[names(zones) != attr(zones, "sf_column")] <- toupper(names(zones)[names(zones) != attr(zones, "sf_column")])
  if (!all(c("FLD_ZONE", "SFHA_TF") %in% names(zones))) stop("Flood layer lacks FLD_ZONE or SFHA_TF")
  p <- sf::st_transform(points, sf::st_crs(zones)); p$id <- ids
  j <- unique(sf::st_drop_geometry(sf::st_join(p["id"], sf::st_make_valid(zones[c("FLD_ZONE", "SFHA_TF")]), left = TRUE)))
  j$flood_measure <- "regulatory susceptibility"; j$temporal_basis <- effective_note
  j
}

# Raster crop to a projected region plus margin, keeping the source resolution
hg_raster_crop <- function(raster, region, margin_m = 0) {
  r <- if (inherits(raster, "SpatRaster")) raster else terra::rast(raster)
  terra::crop(r, terra::vect(sf::st_buffer(sf::st_transform(sf::st_union(region), terra::crs(r)), margin_m)), snap = "out")
}

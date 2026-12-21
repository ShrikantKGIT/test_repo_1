# TRI basic data: numbered EPA fields mapped to facility and chemical tables
hg_tri_tables <- function(raw_file, year, state, bounds = list(lat = c(24, 50), lon = c(-125, -66)), positive_longitude = "negate_and_flag") {
  tri <- as.data.frame(readr::read_csv(raw_file, col_types = readr::cols(.default = "c"), name_repair = "minimal", progress = FALSE))
  names(tri) <- sub("^\ufeff", "", names(tri))
  num <- suppressWarnings(as.integer(sub("^\\s*([0-9]+)\\..*$", "\\1", names(tri))))
  f <- function(n, required = TRUE) {
    i <- which(num == n)
    if (length(i) != 1) { if (required) stop("TRI field ", n, " not found"); return(rep(NA_character_, nrow(tri))) }
    v <- tri[[i]]; v[!nzchar(trimws(v))] <- NA; v
  }
  q <- function(n) suppressWarnings(as.numeric(gsub("[^0-9eE+.-]", "", gsub(",", "", f(n, FALSE)))))
  any_sum <- function(...) { v <- cbind(...); out <- rowSums(v, na.rm = TRUE); out[rowSums(!is.na(v)) == 0] <- NA; out }
  if (any(!is.na(f(1)) & as.integer(f(1)) != year)) stop("TRI source contains other reporting years")
  st <- unique(toupper(trimws(stats::na.omit(f(8)))))
  if (length(st) && any(st != toupper(state))) stop("TRI source contains other states")
  co <- hg_coords(f(12), f(13), bounds, positive_longitude)
  id <- trimws(f(2))
  base <- data.frame(tri_facility_id = id, frs_registry_id = hg_id(f(3, FALSE)), facility_name = f(4), street_address = f(5), city = f(6), county = f(7),
                     state = f(8), zip = f(9), latitude = co$latitude, longitude = co$longitude, parent_company = f(15, FALSE),
                     source_file = basename(raw_file), valid_coordinates = co$valid_coordinates, longitude_sign_corrected = co$longitude_sign_corrected, stringsAsFactors = FALSE)
  if (all(is.na(id))) stop("TRI facility IDs are missing")
  facilities <- base[!duplicated(base$tri_facility_id), ]
  air <- any_sum(q(51), q(52)); water <- q(53); underground <- any_sum(q(55), q(56)); land <- any_sum(q(58), q(59), q(60), q(62), q(63), q(64))
  onsite <- q(65); calc <- any_sum(air, water, underground, land); onsite[is.na(onsite)] <- calc[is.na(onsite)]
  offsite <- q(88)
  path <- cbind(air = air, water = water, land = land, offsite = offsite)
  dominant <- apply(path, 1, function(x) if (all(is.na(x))) NA_character_ else names(x)[which.max(replace(x, is.na(x), -Inf))])
  chemicals <- data.frame(reporting_year = year, doc_ctrl_num = f(36, FALSE), tri_facility_id = id, chemical_name = f(37, FALSE), tri_chem_id = f(39, FALSE),
    cas_number = f(40, FALSE), classification = f(43, FALSE), carcinogen = f(46, FALSE), pbt = f(47, FALSE), pfas = f(48, FALSE), form_type = f(49, FALSE),
    unit_of_measure = f(50, FALSE), industry_sector = f(23, FALSE), sic_code = f(24, FALSE), naics_code = f(30, FALSE), fugitive_air = q(51), stack_air = q(52),
    total_air = air, water = water, underground = underground, land = land, onsite_release = onsite, offsite_release = offsite, transfer_total = q(106),
    recycling_transfer = q(94), treatment_transfer = q(104), recovery_transfer = q(97), production_waste = q(119), dominant_pathway = dominant, stringsAsFactors = FALSE)
  if (all(is.na(chemicals$tri_chem_id))) stop("TRI chemical IDs are empty")
  qa <- rbind(hg_qa("tri", "raw_rows", nrow(tri)), hg_qa("tri", "facilities", nrow(facilities)), hg_qa("tri", "chemical_records", nrow(chemicals)),
              hg_qa("tri", "invalid_coordinates", sum(!facilities$valid_coordinates)), hg_qa("tri", "longitude_sign_corrected", sum(facilities$longitude_sign_corrected)),
              hg_qa("tri", "missing_frs_id", sum(is.na(facilities$frs_registry_id))))
  message("TRI tables built: ", nrow(facilities), " facilities, ", nrow(chemicals), " chemical records")
  list(facilities = facilities, chemicals = chemicals, qa = qa)
}

# County assignment for point facilities; mode and boundary recovery reproduce the original variants
hg_facility_counties <- function(fac, counties, crs, target = NULL, boundary_recovery = FALSE, valid = "valid_coordinates") {
  ok <- fac[[valid]] %in% TRUE
  pts <- hg_county_join(hg_points(fac[ok, , drop = FALSE]), counties, crs, target, boundary_recovery)
  keep <- c("county_geoid", "census_county", "state_fips", "county_geoids", "county_count", if (!is.null(target)) "intersects_target")
  for (k in keep) { fac[[k]] <- NA; fac[[k]][ok] <- sf::st_drop_geometry(pts)[[k]] }
  fac$county_fips <- substr(fac$county_geoid, 3, 5)
  fac
}

# Declarative specifications for inventory layers; rules reproduce scripts 20-36
hg_layer_specs <- function() list(
  SRC08 = list(stem = "afo", geometry = "csv_point", id = c(prefix = "NCDEQ_AFO_", field = "ObjectId"), join = "within",
    fields = c(source_object_id = "ObjectId", permit_id = "PERMITNUMBER", facility_name = NA, animal_type_raw = NA, permit_type_raw = "PERMIT_TYPE", permit_status_raw = "PERMIT_STATUS",
               reported_county = "COUNTY", owner = "OWNER", allow_count = "ALLOW_COUNT", total_live_weight = "TOTAL_LIVE_WEIGHT"), numeric = c("allow_count", "total_live_weight"),
    corrected_fields = c(facility_name = "FACILITY", animal_type_raw = "DESC_"), derive = function(x) hg_afo_classify(x)),
  SRC09 = list(stem = "superfund", geometry = "polygon", id = c(prefix = "", field = "EPA_ID"), join = "intersects", area = TRUE,
    fields = c(epa_id = "EPA_ID", site_name = "Site_Name", reported_address = "Address", reported_city = "City", reported_county = "County", reported_state = "State",
               reported_zip = "Zip_Code", epa_region = "Region", npl_status_raw = "NPL_Status", facility_url = "FACILITY_URL"),
    status = list(field = "npl_status_raw", target = "npl_status_group", regex = c(deleted = "DELET", proposed = "PROPOS", final = "FINAL|CURRENT"))),
  SRC10 = list(stem = "brownfields", geometry = "polygon", id = c(prefix = "BF_", field = "BF_Number", fallback = "BFID_", fallback_field = "BF_ID"), join = "intersects", area = TRUE, dissolve = TRUE,
    fields = c(bf_number = "BF_Number", bf_id = "BF_ID", bf_name = "BF_Name", reported_address = "Address", reported_city = "City", reported_county = "County", reported_acreage = "BF_Acreage",
               status_raw = "Status", contaminant_of_concern = "COC", contamination_source = "Source", restricted_media = "Restricted_Media", allowed_use = "Allowed_Use", instrument_status = "Instrument_Status", documents_link = "Rec_Docs_Link"),
    status = list(field = "status_raw", target = "status_group", exact = c(recorded = "RECORDED", active_eligible = "ACTIVE ELIGIBLE", pending = "PENDING", inactive_eligible = "INACTIVE ELIGIBLE",
               no_further_interest = "NO FURTHER INTEREST", complete = "COMPLETE", rfr_pc_complete = "RFR PC COMPLETE", ineligible = "INELIGIBLE"))),
  SRC11 = list(stem = "wastewater", geometry = "point", id = c(prefix = "NPDES_", field = "PERMITNUMBER", oid = "ObjectId"), join = "intersects",
    fields = c(npdes_permit_number = "PERMITNUMBER", facility_name = "FACILITY", permit_type = "PERMIT_TYPE", permit_status = "PERMIT_STATUS", original_issued_date = "ORIGINAL_ISSUED_DT",
               permit_effective_date = "PERMIT_EFFECTIVE_DATE", permit_expiration_date = "PERMIT_EXPIRATION_DT", facility_status = "FACILITY_STATUS", owner = "OWNER", owner_type = "OWNER_TYPE",
               reported_county = "COUNTY", region = "REGION", asbuilt_flow_gpd = "ASBUILTFLOWQTYGPD", source_url = "URL"),
    numeric = "asbuilt_flow_gpd",
    flags = list(facility_active = list(field = "FACILITY_ACTIVE", true = "1", na_false = FALSE), major = list(field = "MAJOR", true = "1", na_false = TRUE)),
    derive = function(x) { x$asbuilt_flow_mgd <- x$asbuilt_flow_gpd / 1e6; x }),
  SRC12 = list(stem = "rmp", geometry = "point", id = c(prefix = "FRS_", field = "REG_ID", oid = "OBJECTID_1"), join = "intersects",
    fields = c(frs_registry_id = "REG_ID", facility_name = "FAC_NAME", address = "LOC_ADD", city = "LOC_CITY", state = "LOC_STATE", zip = "LOC_ZIP", reported_state_county_fips = "STCOFIPS"),
    flags = list(rmp = list(field = "RMP", true = "1"), tri = list(field = "TRI", true = "1"), air_major = list(field = "AIR_MAJOR", true = "1"), rcra_tsd = list(field = "RCRA_TSD", true = "1"),
                 rcra_lqg = list(field = "RCRA_LQG", true = "1"), npdes_major = list(field = "NPDES_MAJ", true = "1"), cer_npl = list(field = "CER_NPL", true = "1"), brownfield = list(field = "BROWNFIELD", true = "1"))),
  SRC13 = list(stem = "substations", geometry = "point", id = c(prefix = "HIFLD_", field = "ID", oid = "source_object_id"), join = "intersects",
    fields = c(hifld_id = "ID", facility_name = "NAME", city = "CITY", state = "STATE", zip = "ZIP", substation_type = "TYPE", status = "STATUS", reported_county = "COUNTY", reported_county_fips = "COUNTYFIPS",
               max_voltage_kv = "MAX_VOLT", min_voltage_kv = "MIN_VOLT", line_count = "LINES", max_voltage_inferred = "MAX_INFER", min_voltage_inferred = "MIN_INFER", source = "SOURCE", source_date = "SOURCEDATE",
               validation_method = "VAL_METHOD", validation_date = "VAL_DATE"), numeric = c("max_voltage_kv", "min_voltage_kv", "line_count"), sentinel = -999999),
  SRC14 = list(stem = "hospitals", geometry = "point", id = c(prefix = "HIFLD_", field = "ID", oid = "source_object_id"), join = "intersects",
    fields = c(hifld_id = "ID", hospital_name = "NAME", alternate_name = "ALT_NAME", address = "ADDRESS", city = "CITY", state = "STATE", zip = "ZIP", telephone = "TELEPHONE", hospital_type = "TYPE",
               status = "STATUS", population = "POPULATION", beds = "BEDS", total_staff = "TTL_STAFF", trauma = "TRAUMA", helipad = "HELIPAD", owner = "OWNER", reported_county = "COUNTY",
               reported_county_fips = "COUNTYFIPS", state_fips_reported = "ST_FIPS", naics_code = "NAICS_CODE", naics_description = "NAICS_DESC", source = "SOURCE", source_date = "SOURCEDATE",
               validation_method = "VAL_METHOD", validation_date = "VAL_DATE", website = "WEBSITE"), numeric = c("population", "beds", "total_staff"), sentinel = "negative",
    na_tokens = c("", "NOT AVAILABLE", "N/A", "NA", "NULL"), derive = function(x) { x$trauma_designated <- !is.na(x$trauma); x },
    flags = list(hospital_open_flag = list(field = "STATUS", true = "OPEN", false_other = TRUE), helipad_flag = list(field = "HELIPAD", true = c("Y", "YES"), false = c("N", "NO"))))
)

# Animal-group and permit-program classification of AFO permits (script 20 rules)
hg_afo_classify <- function(x) {
  txt <- toupper(paste(x$animal_type_raw, x$permit_type_raw, x$facility_name))
  m <- sapply(c(swine = "SWINE|HOG|PIG", cattle = "CATTLE|DAIRY|BOVINE|COW", poultry = "POULTRY|CHICKEN|TURKEY", horse = "HORSE|EQUINE", sheep_goat = "SHEEP|OVINE|GOAT|CAPRINE"), grepl, x = txt)
  m <- matrix(m, nrow = nrow(x), dimnames = list(NULL, c("swine", "cattle", "poultry", "horse", "sheep_goat"))); hits <- rowSums(m)
  x$animal_group <- ifelse(hits > 1, "mixed_animals", ifelse(hits == 1, colnames(m)[max.col(m, ties.method = "first")], "other_or_unknown"))
  ps <- toupper(paste(x$permit_type_raw, x$permit_status_raw))
  x$npdes_flag <- grepl("NPDES", ps); x$state_permit_flag <- grepl("STATE", ps); x$digester_flag <- grepl("DIGESTER|BIOGAS", ps); x$individual_permit_flag <- grepl("INDIVIDUAL", ps)
  x$permit_program <- ifelse(x$npdes_flag, "npdes", ifelse(x$state_permit_flag, "state", "other_or_unknown"))
  x
}

# Generic inventory standardisation: identifiers, fields, statuses, flags, geometry checks and county assignment
hg_hazard_layer <- function(file, source_id, counties, crs, target = NULL, snapshot = sub(".*_([0-9]{8})\\..*$", "\\1", basename(file)),
                            variant = c("original", "corrected"), bounds = NULL, spec = hg_layer_specs()[[source_id]]) {
  if (is.null(spec)) stop("No inventory specification for ", source_id)
  variant <- match.arg(variant)
  if (variant == "corrected") spec$fields[names(spec$corrected_fields)] <- spec$corrected_fields
  if (!grepl("^[0-9]{8}$", snapshot)) stop("Snapshot date not resolvable from ", basename(file))
  raw <- if (spec$geometry == "csv_point") hg_read(file) else sf::st_read(file, quiet = TRUE, stringsAsFactors = FALSE)
  qa <- hg_qa(spec$stem, "raw_records", nrow(raw))
  if (spec$geometry == "csv_point") {
    if (is.null(bounds)) stop(spec$stem, ": coordinate bounds must be supplied from the study profile")
    co <- hg_coords(raw$latitude, raw$longitude, bounds)
    qa <- rbind(qa, hg_qa(spec$stem, "invalid_coordinates_removed", sum(!co$valid_coordinates)))
    raw <- hg_points(cbind(raw[setdiff(names(raw), c("latitude", "longitude"))], co[c("latitude", "longitude")])[co$valid_coordinates, , drop = FALSE])
  } else {
    g <- hg_geom_validate(raw, if (spec$geometry == "point") c("POINT", "MULTIPOINT") else c("POLYGON", "MULTIPOLYGON"))
    raw <- g$x; qa <- rbind(qa, hg_qa(spec$stem, g$qa$check, g$qa$value))
  }
  na <- spec$na_tokens %||% ""
  val <- function(f) if (!is.na(f) && f %in% names(raw)) hg_chr(hg_text(sf::st_drop_geometry(raw)[[f]]), na = na) else rep(NA_character_, nrow(raw))
  x <- as.data.frame(lapply(spec$fields, val), stringsAsFactors = FALSE)
  for (n in spec$numeric) { v <- hg_num(x[[n]]); bad <- if (identical(spec$sentinel, "negative")) v < 0 else v %in% spec$sentinel; qa <- rbind(qa, hg_qa(spec$stem, paste0(n, "_sentinels_removed"), sum(bad, na.rm = TRUE))); v[bad %in% TRUE] <- NA; x[[n]] <- v }
  for (n in names(spec$flags)) {
    fl <- spec$flags[[n]]; v <- toupper(val(fl$field))
    x[[n]] <- if (isTRUE(fl$na_false)) v %in% fl$true else ifelse(is.na(v), NA, ifelse(v %in% fl$true, TRUE, if (is.null(fl$false) || isTRUE(fl$false_other)) FALSE else ifelse(v %in% fl$false, FALSE, NA)))
  }
  if (!is.null(spec$status)) {
    s <- toupper(ifelse(is.na(x[[spec$status$field]]), "", x[[spec$status$field]])); grp <- rep("other_or_unknown", length(s))
    rules <- if (!is.null(spec$status$regex)) spec$status$regex else spec$status$exact
    for (k in rev(names(rules))) grp[if (!is.null(spec$status$regex)) grepl(rules[[k]], s) else s == rules[[k]]] <- k
    x[[spec$status$target]] <- grp
  }
  idv <- function(k) if (k %in% names(spec$id)) spec$id[[k]] else NULL
  oid <- val(idv("oid") %||% idv("field"))
  key <- ifelse(!is.na(val(idv("field"))), paste0(idv("prefix"), val(idv("field"))),
                if (!is.null(idv("fallback_field"))) ifelse(!is.na(val(idv("fallback_field"))), paste0(idv("fallback"), val(idv("fallback_field"))), paste0("OID_", oid)) else paste0("OID_", oid))
  dup <- duplicated(key) | duplicated(key, fromLast = TRUE)
  if (!isTRUE(spec$dissolve)) key[dup] <- paste0(key[dup], "_OID_", oid[dup])
  x <- sf::st_sf(x, geometry = sf::st_geometry(raw))
  if (isTRUE(spec$dissolve)) {
    proj <- hg_transform(x, crs); grp <- split(seq_len(nrow(proj)), key)
    first <- vapply(grp, `[`, 1L, 1L)
    x <- sf::st_sf(sf::st_drop_geometry(x)[first, , drop = FALSE], source_polygon_count = lengths(grp),
                   geometry = sf::st_transform(sf::st_sfc(lapply(grp, function(i) sf::st_union(sf::st_geometry(proj)[i])[[1]]), crs = crs), sf::st_crs(raw)))
    key <- names(grp); qa <- rbind(qa, hg_qa(spec$stem, "dissolved_projects", length(grp)))
  }
  if (is.function(spec$derive)) x <- spec$derive(x)
  x <- sf::st_sf(data.frame(site_id = key, source_id = source_id, snapshot_access_date = snapshot, sf::st_drop_geometry(x), stringsAsFactors = FALSE, check.names = FALSE), geometry = sf::st_geometry(x))
  if (spec$geometry != "polygon") { xy <- sf::st_coordinates(sf::st_transform(sf::st_centroid(x), 4326)); x$longitude <- xy[, 1]; x$latitude <- xy[, 2] }
  x <- hg_county_join(x, counties, crs, target, boundary_recovery = FALSE)
  if (isTRUE(spec$area)) x$boundary_area_km2 <- as.numeric(sf::st_area(hg_transform(x, crs))) / 1e6
  cn <- function(v) gsub("[^A-Z0-9]", "", gsub("\\bCOUNTY\\b|\\bCO\\.?\\b", "", toupper(ifelse(is.na(v), "", v))))
  rc <- cn(x$reported_county %||% rep(NA_character_, nrow(x)))
  x$county_discrepancy <- !is.na(x$census_counties) & nzchar(rc) & vapply(seq_len(nrow(x)), function(i) !rc[i] %in% cn(strsplit(x$census_counties[i] %||% "", ";")[[1]]), logical(1))
  inside <- if (spec$join == "within") !is.na(x$county_geoid) else x$county_count > 0
  qa <- rbind(qa, hg_qa(spec$stem, "records", sum(inside)), hg_qa(spec$stem, "duplicate_site_ids", sum(duplicated(x$site_id)), 0),
              hg_qa(spec$stem, "outside_region_records", sum(!inside)), hg_qa(spec$stem, "multiple_county_records", sum(x$county_count > 1)),
              hg_qa(spec$stem, "reported_county_discrepancies", sum(x$county_discrepancy[inside], na.rm = TRUE)))
  hg_qa_stop(qa)
  message(spec$stem, " inventory standardised: ", sum(inside), " records inside the region from snapshot ", snapshot, " (", variant, " field rules)")
  list(data = x[inside, ], outside = x[!inside, ], qa = qa)
}

# Resource classification of USGS MRDS deposit records
hg_mrds_classify <- function(x) {
  for (f in c("dep_type", "site_type", "dev_status")) if (is.null(x[[f]])) x[[f]] <- NA_character_
  txt <- apply(x[, c("commod1", "commod2", "commod3")], 1, function(v) { v <- toupper(trimws(v)); v <- v[!is.na(v) & v != ""]; paste(unique(v), collapse = " | ") })
  g <- sapply(c(precious = "GOLD|SILVER|PLATINUM|PALLADIUM", base = "COPPER|LEAD|ZINC|NICKEL|COBALT|TIN", ferrous = "IRON|MANGANESE|CHROMIUM|CHROMITE",
                aggregate = "STONE|CRUSHED|SAND AND GRAVEL|GRANITE|LIMESTONE|DOLOMITE|MARBLE|DIMENSION STONE",
                industrial = "MICA|FELDSPAR|KAOLIN|CLAY|QUARTZ|TALC|BARITE|GRAPHITE|PHOSPHATE|GYPSUM|SILICA"), grepl, x = txt, ignore.case = TRUE)
  g <- matrix(g, ncol = 5, dimnames = list(NULL, c("precious", "base", "ferrous", "aggregate", "industrial")))
  metal <- rowSums(g[, 1:3, drop = FALSE]); nonmetal <- rowSums(g[, 4:5, drop = FALSE])
  cat <- rep("other_or_unknown", nrow(x))
  cat[g[, "precious"] & metal == 1 & nonmetal == 0] <- "precious_metal"; cat[g[, "base"] & metal == 1 & nonmetal == 0] <- "base_metal"
  cat[g[, "ferrous"] & metal == 1 & nonmetal == 0] <- "ferrous_metal"; cat[g[, "aggregate"] & metal == 0 & nonmetal == 1] <- "construction_aggregate"
  cat[g[, "industrial"] & metal == 0 & nonmetal == 1] <- "industrial_mineral"; cat[metal > 1 & nonmetal == 0] <- "mixed_metal"
  cat[metal + nonmetal > 1 & nonmetal > 0] <- "mixed_resource"
  cbind(x, commodity_text = txt, resource_category = cat, precious_metal_flag = g[, "precious"], base_metal_flag = g[, "base"], ferrous_metal_flag = g[, "ferrous"],
        construction_aggregate_flag = g[, "aggregate"], industrial_mineral_flag = g[, "industrial"])
}

hg_mrds <- function(archive, counties, crs, state_fips, state_abbr, target = NULL) {
  x <- hg_read(hg_extract(archive, "mrds\\.csv$|^mrds[^/]*\\.csv$"))
  req <- c("dep_id", "site_name", "latitude", "longitude", "state", "county", "commod1", "commod2", "commod3")
  if (length(setdiff(req, names(x)))) stop("MRDS fields missing: ", paste(setdiff(req, names(x)), collapse = ", "))
  co <- hg_coords(x$latitude, x$longitude)
  x$latitude <- co$latitude; x$longitude <- co$longitude; x$valid_coordinates <- co$valid_coordinates
  bb <- sf::st_bbox(hg_transform(counties, 4326))
  near <- x$valid_coordinates & x$longitude >= bb["xmin"] & x$longitude <= bb["xmax"] & x$latitude >= bb["ymin"] & x$latitude <= bb["ymax"]
  y <- hg_facility_counties(x[near, , drop = FALSE], counties, crs, target, boundary_recovery = TRUE)
  inside <- x$dep_id %in% y$dep_id[y$state_fips %in% state_fips]
  # Source-reported versus spatial state membership (script 40 reconciliation)
  norm <- function(v) { v <- gsub("[^A-Z0-9]", "", toupper(trimws(v))); v[is.na(v) | v == ""] <- NA; v }
  src_state <- norm(x$state); avail <- !is.na(src_state)
  reported <- avail & src_state %in% norm(c(state_abbr, state.name[match(toupper(state_abbr), state.abb)], state_fips))
  ok <- x$valid_coordinates
  rec <- data.frame(stage = c("raw_records", "valid_coordinates", "failed_coordinate_qa", "source_state_available", "source_reports_state", "spatially_inside_state",
                              "spatially_outside_state", "source_state_not_spatial", "spatial_not_source_state", "spatial_without_source_state", "target_county_records"),
                    records = c(nrow(x), sum(ok), sum(!ok), sum(avail), sum(reported), sum(inside), sum(ok & !inside), sum(ok & reported & !inside),
                                sum(ok & avail & !reported & inside), sum(inside & !avail), if (is.null(target)) NA else sum(y$intersects_target[y$state_fips %in% state_fips] %in% TRUE)))
  y <- hg_mrds_classify(y[y$state_fips %in% state_fips, , drop = FALSE])
  if (anyDuplicated(y$dep_id)) stop("Duplicate MRDS dep_id values")
  message("MRDS records classified: ", nrow(y), "; source-state disagreements recorded")
  list(data = y, reconciliation = rec)
}

# Registry creation date with the same two-digit-year pivot as hg_frs_year; creation is not evidence of operation
hg_frs_date <- function(create_date, pivot = 26L) {
  d <- toupper(trimws(create_date)); y <- hg_frs_year(d, pivot)$registry_year
  old <- Sys.getlocale("LC_TIME"); on.exit(Sys.setlocale("LC_TIME", old)); Sys.setlocale("LC_TIME", "C")
  md <- ifelse(grepl("^[0-9]{4}-[0-9]{2}-[0-9]{2}", d), substr(d, 6, 10), format(as.Date(paste0(substr(d, 1, 6), "-2000"), "%d-%b-%Y"), "%m-%d"))
  as.Date(ifelse(is.na(y) | is.na(md), NA, paste0(y, "-", md)))
}

# EPA FRS registry inventory with explicit creation-year handling
hg_frs_year <- function(create_date, pivot = 26L) {
  d <- toupper(trimws(create_date))
  four <- grepl("^[0-9]{2}-[A-Z]{3}-[0-9]{4}$", d) | grepl("^[0-9]{4}-", d)
  yy <- suppressWarnings(as.integer(sub("^[0-9]{2}-[A-Z]{3}-([0-9]{2})$", "\\1", d)))
  y <- ifelse(four, suppressWarnings(as.integer(sub("^.*?([0-9]{4}).*$", "\\1", d, perl = TRUE))), ifelse(!is.na(yy), ifelse(yy <= pivot, 2000L + yy, 1900L + yy), NA_integer_))
  data.frame(registry_year = as.integer(y), registry_year_rule = ifelse(four, "four_digit", ifelse(is.na(yy), "unparsed", paste0("two_digit_pivot_", pivot))))
}

hg_frs_inventory <- function(path, states, fields = c("REGISTRY_ID", "PRIMARY_NAME", "LOCATION_ADDRESS", "CITY_NAME", "COUNTY_NAME", "STATE_CODE", "POSTAL_CODE",
                             "LATITUDE83", "LONGITUDE83", "CREATE_DATE", "NAICS_CODES", "PGM_SYS_ACRNMS", "INTEREST_TYPES"), pivot = 26L, chunk = 1e5) {
  csv <- if (grepl("\\.zip$", path, ignore.case = TRUE)) hg_extract(path, "NATIONAL_SINGLE\\.CSV$") else path
  parts <- list()
  readr::read_csv_chunked(csv, readr::SideEffectChunkCallback$new(function(x, pos) {
    z <- x[x$STATE_CODE %in% states, intersect(fields, names(x)), drop = FALSE]
    if (nrow(z)) parts[[length(parts) + 1L]] <<- z
  }), chunk_size = chunk, col_types = readr::cols(.default = "c"), progress = FALSE)
  if (!length(parts)) stop("No FRS records for ", paste(states, collapse = ", "))
  f <- as.data.frame(do.call(rbind, parts))
  miss <- setdiff(fields, names(f)); if (length(miss)) warning("FRS fields absent: ", paste(miss, collapse = ", "))
  f$REGISTRY_ID <- hg_id(f$REGISTRY_ID)
  f <- cbind(f, hg_frs_year(f$CREATE_DATE, pivot), hg_coords(f$LATITUDE83, f$LONGITUDE83)[c("valid_coordinates")])
  qa <- do.call(rbind, lapply(split(f, f$STATE_CODE), function(d) rbind(hg_qa("frs", paste0(d$STATE_CODE[1], "_records"), nrow(d)),
         hg_qa("frs", paste0(d$STATE_CODE[1], "_duplicate_ids"), sum(duplicated(d$REGISTRY_ID))), hg_qa("frs", paste0(d$STATE_CODE[1], "_two_digit_years"), sum(grepl("two_digit", d$registry_year_rule))))))
  message("FRS inventory: ", nrow(f), " records for ", paste(states, collapse = ", "))
  list(data = f, qa = qa)
}

hg_program_flags <- function(frs, programs = c(tri = "TRIS", rmp = "RMP")) {
  acr <- toupper(ifelse(is.na(frs$PGM_SYS_ACRNMS), "", frs$PGM_SYS_ACRNMS))
  for (k in names(programs)) frs[[paste0(k, "_program")]] <- grepl(paste0("(^|[^A-Z])", programs[[k]], "([^A-Z]|$)"), acr)
  frs
}

# Historical eligibility: a facility is eligible only when its registry year is known and not after the analysis year
hg_facility_eligibility <- function(fac, year, year_col = "registry_year") {
  y <- fac[[year_col]]
  fac$eligible <- !is.na(y) & y <= year
  fac$eligibility_reason <- ifelse(is.na(y), "registry_year_unknown", ifelse(y <= year, "registered_by_year", "registered_after_year"))
  fac
}

# Historical TRI reporters from US_1A files with time-respecting identifier recovery
hg_tri_history_records <- function(archive, year, state) {
  src <- hg_extract(archive, "US_1A_[0-9]{4}\\.txt$")
  lines <- readLines(src, encoding = "latin1", warn = FALSE)
  fields <- strsplit(paste0(lines, "\tEND"), "\t", fixed = TRUE)
  hdr <- utils::head(fields[[1]], -1)
  h <- gsub("[^A-Z0-9]", "", toupper(sub("^[0-9]+\\.\\s*", "", hdr)))
  sc <- which(h == "FACILITYSTATE"); fc <- which(h == "FRSFACILITYID"); tc <- which(h %in% c("TRIFD", "TRIFID", "TRIFACILITYID"))
  if (length(sc) != 1 || length(fc) != 1 || length(tc) != 1) stop("US_1A header lacks state, FRS or TRIFID field")
  x <- fields[-1]; w <- lengths(x) - 1L
  valid <- w == length(hdr) | (w == length(hdr) + 1L & vapply(x, function(a) utils::tail(a, 2)[1] == "", logical(1)))
  st <- vapply(x, function(a) trimws(a[sc]), "")
  if (any(!valid & (is.na(st) | st %in% c("", state)))) stop("Malformed US_1A rows may belong to state ", state)
  sel <- x[which(valid & st == state)]
  out <- data.frame(tri_year = year, trifid = vapply(sel, function(a) trimws(a[tc]), ""), REGISTRY_ID = vapply(sel, function(a) trimws(a[fc]), ""), stringsAsFactors = FALSE)
  ok <- grepl("^[0-9]{12}$", out$REGISTRY_ID)
  attr(out, "audit") <- data.frame(tri_year = year, source_rows = length(x), malformed_rows = sum(!valid), state_rows = nrow(out),
                                   state_facilities = length(unique(out$REGISTRY_ID[ok])), invalid_ids = sum(!ok), md5 = hg_md5(archive))
  message("US_1A ", year, " records extracted for ", state, ": ", nrow(out))
  out
}

hg_tri_history <- function(records, years) {
  r <- records
  r$valid_id <- grepl("^[0-9]{12}$", r$REGISTRY_ID)
  r$valid_trifid <- !is.na(r$trifid) & nzchar(r$trifid) & !toupper(r$trifid) %in% c("NA", "NULL", "N/A")
  out <- lapply(years, function(y) {
    cw <- unique(r[r$tri_year <= y & r$valid_id & r$valid_trifid, c("trifid", "REGISTRY_ID")])
    cw <- cw[!cw$trifid %in% cw$trifid[duplicated(cw$trifid)], ]
    d <- r[r$tri_year == y, ]
    rec <- cw$REGISTRY_ID[match(d$trifid, cw$trifid)]
    d$final_id <- ifelse(d$valid_id, d$REGISTRY_ID, ifelse(d$valid_trifid & !is.na(rec), rec, NA))
    d$id_source <- ifelse(d$valid_id, "reported", ifelse(is.na(d$final_id), "unresolved", "recovered_from_prior_or_same_year_trifid"))
    h <- unique(d[!is.na(d$final_id), c("final_id", "id_source")])
    h <- h[order(h$final_id, h$id_source != "reported"), ]; h <- h[!duplicated(h$final_id), ]
    a <- data.frame(tri_year = y, original_facilities = length(unique(d$REGISTRY_ID[d$valid_id])), missing_records = sum(!d$valid_id),
                    recovered_records = sum(!d$valid_id & !is.na(d$final_id)), unresolved_records = sum(is.na(d$final_id)),
                    unresolved_trifids = length(unique(d$trifid[is.na(d$final_id) & d$valid_trifid])), final_facilities = nrow(h))
    a$additional_facilities <- a$final_facilities - a$original_facilities
    list(data = data.frame(REGISTRY_ID = h$final_id, tri_year = y, tri_reporter = TRUE, id_source = h$id_source, stringsAsFactors = FALSE), audit = a)
  })
  message("Historical TRI reporters reconstructed for ", length(years), " years")
  list(data = do.call(rbind, lapply(out, `[[`, "data")), audit = do.call(rbind, lapply(out, `[[`, "audit")))
}

# Regulatory identifier crosswalk between TCEQ regulated entities and EPA program identifiers
hg_regulatory_crosswalk <- function(x, rn = "rn_num_txt", epa = "epa_id_num", rn_pattern = "^RN[0-9]{9}$", epa_pattern = "^[A-Z]{2}[A-Z0-9]{10}$") {
  d <- data.frame(rn = hg_id(x[[rn]]), epa_id = hg_id(x[[epa]]), stringsAsFactors = FALSE)
  d$valid <- grepl(rn_pattern, d$rn) & grepl(epa_pattern, d$epa_id)
  d <- unique(d)
  d$rn_links <- stats::ave(seq_len(nrow(d)), d$rn, FUN = length); d$epa_links <- stats::ave(seq_len(nrow(d)), d$epa_id, FUN = length)
  d$link_type <- ifelse(!d$valid, "invalid", ifelse(d$rn_links == 1 & d$epa_links == 1, "one_to_one", "many"))
  d
}

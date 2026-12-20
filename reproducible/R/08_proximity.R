# Declarative proximity specifications; layer fields come from the 04_facilities standardisers
hg_proximity_specs <- function() list(
  mrds = list(prefix = "mrds", site_id = "dep_id", count = "mrds_site_count",
    categories = list(field = "resource_category", levels = c(mrds_precious_metal_count = "precious_metal", mrds_base_metal_count = "base_metal", mrds_ferrous_metal_count = "ferrous_metal",
      mrds_construction_aggregate_count = "construction_aggregate", mrds_industrial_mineral_count = "industrial_mineral", mrds_mixed_metal_count = "mixed_metal",
      mrds_mixed_resource_count = "mixed_resource", mrds_other_unknown_count = "other_or_unknown")),
    nearest = c(nearest_mrds_dep_id = "dep_id", nearest_mrds_site_name = "site_name", nearest_mrds_resource_category = "resource_category")),
  afo = list(prefix = "afo", site_id = "site_id", count = "afo_site_count",
    categories = list(field = "animal_group", levels = c(afo_swine_count = "swine", afo_cattle_count = "cattle", afo_poultry_count = "poultry", afo_horse_count = "horse",
      afo_sheep_goat_count = "sheep_goat", afo_mixed_animals_count = "mixed_animals", afo_other_unknown_count = "other_or_unknown")),
    flags = c(afo_npdes_count = "npdes_flag", afo_digester_count = "digester_flag"),
    nearest = c(nearest_afo_record_id = "site_id", nearest_afo_facility_name = "facility_name", nearest_afo_animal_group = "animal_group",
      nearest_afo_permit_program = "permit_program", nearest_afo_npdes = "npdes_flag", nearest_afo_digester = "digester_flag")),
  superfund = list(prefix = "superfund", site_id = "site_id", count = "superfund_site_count", polygon = c(inside = "inside_superfund_boundary", inside_count = "inside_superfund_site_count", boundary = "nearest_superfund_boundary_distance_m"),
    categories = list(field = "npl_status_group", levels = c(superfund_final_count = "final", superfund_proposed_count = "proposed", superfund_deleted_count = "deleted", superfund_other_unknown_count = "other_or_unknown")),
    nearest = c(nearest_superfund_epa_id = "epa_id", nearest_superfund_site_name = "site_name", nearest_superfund_npl_status = "npl_status_group")),
  brownfields = list(prefix = "brownfield", site_id = "site_id", count = "brownfield_project_count", snapshot = "brownfields_snapshot_access_date", polygon = c(inside = "inside_brownfield_boundary", inside_count = "inside_brownfield_project_count", boundary = "nearest_brownfield_boundary_distance_m"),
    categories = list(field = "status_group", levels = c(brownfield_recorded_count = "recorded", brownfield_active_eligible_count = "active_eligible", brownfield_pending_count = "pending",
      brownfield_inactive_eligible_count = "inactive_eligible", brownfield_complete_count = "complete", brownfield_rfr_pc_complete_count = "rfr_pc_complete",
      brownfield_no_further_interest_count = "no_further_interest", brownfield_ineligible_count = "ineligible", brownfield_other_unknown_count = "other_or_unknown")),
    nearest = c(nearest_brownfield_project_id = "site_id", nearest_brownfield_name = "bf_name", nearest_brownfield_status = "status_group")),
  wastewater = list(prefix = "wastewater", site_id = "site_id", count = "wastewater_site_count",
    subsets = list(major = list(field = "major", count = "wastewater_major_count", nearest_distance = "nearest_major_wastewater_distance_m",
      numeric = list(wastewater_major_asbuilt_flow_mgd = list(field = "asbuilt_flow_mgd", fn = "sum")))),
    complement = c(wastewater_minor_count = "wastewater_major_count"),
    numeric = list(wastewater_flow_available_count = list(field = "asbuilt_flow_mgd", fn = "available"), wastewater_total_asbuilt_flow_mgd = list(field = "asbuilt_flow_mgd", fn = "sum"),
      wastewater_max_asbuilt_flow_mgd = list(field = "asbuilt_flow_mgd", fn = "max")),
    nearest = c(nearest_wastewater_site_id = "site_id", nearest_wastewater_permit_number = "npdes_permit_number", nearest_wastewater_name = "facility_name",
      nearest_wastewater_major = "major", nearest_wastewater_asbuilt_flow_mgd = "asbuilt_flow_mgd")),
  rmp = list(prefix = "rmp", site_id = "site_id", count = "rmp_site_count", require_true = "rmp", flags = c(rmp_tri_count = "tri", rmp_rcra_lqg_count = "rcra_lqg", rmp_rcra_tsd_count = "rcra_tsd"),
    colocation = list(threshold_m = 10, registry = "frs_registry_id", count = "colocated_rmp_count", any = "colocated_rmp_any", by_registry = "tri_is_rmp_by_registry", threshold_out = "rmp_colocation_threshold_m"),
    subsets = list(external = list(rule = "not_colocated", count = "external_rmp_site_count", any = "external_rmp_any_within_buffer", nearest_distance = "nearest_external_rmp_distance_m",
      flags = c(external_rmp_tri_count = "tri", external_rmp_rcra_lqg_count = "rcra_lqg", external_rmp_rcra_tsd_count = "rcra_tsd"),
      nearest = c(nearest_external_rmp_site_id = "site_id", nearest_external_rmp_name = "facility_name"))),
    nearest = c(nearest_rmp_site_id = "site_id", nearest_rmp_registry_id = "frs_registry_id", nearest_rmp_name = "facility_name", nearest_rmp_tri = "tri", nearest_rmp_rcra_lqg = "rcra_lqg", nearest_rmp_rcra_tsd = "rcra_tsd")),
  substation = list(prefix = "substation", site_id = "site_id", count = "substation_site_count",
    numeric = list(substation_voltage_available_count = list(field = "max_voltage_kv", fn = "available"), substation_max_voltage_kv = list(field = "max_voltage_kv", fn = "max"),
      substation_mean_max_voltage_kv = list(field = "max_voltage_kv", fn = "mean"), substation_line_count_available_count = list(field = "line_count", fn = "available"),
      substation_total_lines = list(field = "line_count", fn = "sum"), substation_max_lines = list(field = "line_count", fn = "max")),
    nearest = c(nearest_substation_site_id = "site_id", nearest_substation_name = "facility_name", nearest_substation_max_voltage_kv = "max_voltage_kv",
      nearest_substation_min_voltage_kv = "min_voltage_kv", nearest_substation_line_count = "line_count")),
  hospital = list(prefix = "hospital", site_id = "site_id", count = "hospital_site_count", flags = c(open_hospital_count = "hospital_open_flag", trauma_hospital_count = "trauma_designated", helipad_hospital_count = "helipad_flag"),
    numeric = list(hospital_beds_available_count = list(field = "beds", fn = "available"), hospital_total_beds = list(field = "beds", fn = "sum"), hospital_max_beds = list(field = "beds", fn = "max")),
    nearest = c(nearest_hospital_site_id = "site_id", nearest_hospital_name = "hospital_name", nearest_hospital_type = "hospital_type", nearest_hospital_status = "status",
      nearest_hospital_open_flag = "hospital_open_flag", nearest_hospital_beds = "beds", nearest_hospital_trauma = "trauma", nearest_hospital_trauma_designated = "trauma_designated",
      nearest_hospital_helipad = "helipad", nearest_hospital_helipad_flag = "helipad_flag"))
)

# Aggregate one numeric field over sites; values for 'no sites' and 'sites without data' follow explicit rules, never silent zeros
hg_aggregate <- function(v, fn, none = if (fn %in% c("sum", "available")) 0 else NA_real_, unavailable = if (fn == "available") 0 else NA_real_) {
  if (!length(v)) return(none)
  a <- v[!is.na(v)]
  if (fn == "available") return(length(a))
  if (!length(a)) return(unavailable)
  switch(fn, sum = sum(a), max = max(a), mean = mean(a), min = min(a), stop("Unknown aggregate ", fn))
}

# One proximity engine: indexed candidate pairs within the largest buffer, exact distances, nearest features, polygon containment and boundaries
hg_proximity <- function(facilities, layer, spec, buffers, crs, id = "tri_facility_id", empty = list(), facility_registry = NULL, coverage = NULL) {
  buffers <- sort(unique(as.numeric(buffers))); maxb <- max(buffers)
  if (!identical(sf::st_crs(crs)$units_gdal, "metre")) stop("Proximity CRS must use metres")
  f <- hg_transform(if (inherits(facilities, "sf")) facilities else hg_points(facilities), crs)
  if (!nrow(layer)) stop(spec$prefix, " layer is empty; unavailable hazard data cannot be scored as absence")
  l <- hg_transform(layer, crs)
  if (anyNA(f[[id]]) || anyDuplicated(f[[id]])) stop("Facility identifiers must be unique and present")
  if (anyNA(l[[spec$site_id]]) || anyDuplicated(l[[spec$site_id]])) stop(spec$prefix, " site identifiers must be unique and present")
  if (any(sf::st_is_empty(l)) || !all(sf::st_is_valid(l))) stop(spec$prefix, " layer has empty or invalid geometries")
  if (!is.null(spec$require_true) && !all(l[[spec$require_true]] %in% TRUE)) stop(spec$prefix, " layer contains records without ", spec$require_true)
  g <- sf::st_geometry(l); fg <- sf::st_geometry(f); nf <- length(fg); a <- sf::st_drop_geometry(l)
  poly <- !is.null(spec$polygon)
  hit <- sf::st_is_within_distance(f, l, dist = maxb)
  p <- data.frame(i = rep(seq_len(nf), lengths(hit)), j = unlist(hit))
  p$distance_m <- if (nrow(p)) as.numeric(sf::st_distance(fg[p$i], g[p$j], by_element = TRUE)) else numeric()
  if (poly) p$inside <- logical(nrow(p))
  if (poly && nrow(p)) {
    b <- sf::st_boundary(g)
    p$boundary_distance_m <- as.numeric(sf::st_distance(fg[p$i], b[p$j], by_element = TRUE))
    p$inside <- p$distance_m == 0 & vapply(seq_len(nrow(p)), function(k) p$distance_m[k] == 0 && lengths(sf::st_within(fg[p$i[k]], g[p$j[k]]))[1] > 0, logical(1))
  }
  # Colocated sites share the facility registry identifier or lie within the colocation threshold
  if (!is.null(co <- spec$colocation)) {
    reg <- if (is.null(facility_registry)) rep(NA_character_, nf) else as.character(f[[facility_registry]])
    same <- lapply(seq_len(nf), function(i) if (is.na(reg[i])) integer() else which(a[[co$registry]] %in% reg[i]))
    p$colocated <- p$distance_m <= co$threshold_m | mapply(function(i, j) j %in% same[[i]], p$i, p$j)
    colocated_all <- lapply(seq_len(nf), function(i) union(p$j[p$i == i & p$colocated], same[[i]]))
  }
  # Nearest feature: minimum distance, lowest layer row on ties (as which.min over all sites); beyond the largest buffer an indexed search is used
  nearest <- function(rows = seq_len(nrow(l)), pair_ok = rep(TRUE, nrow(p)), exclude = NULL) {
    nn <- rep(NA_integer_, nf); nd <- rep(NA_real_, nf)
    q <- p[pair_ok & p$j %in% rows, , drop = FALSE]
    if (nrow(q)) { q <- q[order(q$i, q$distance_m, q$j), ]; q <- q[!duplicated(q$i), ]; nn[q$i] <- q$j; nd[q$i] <- q$distance_m }
    miss <- which(is.na(nn))
    for (i in miss) {
      r <- if (is.null(exclude)) rows else setdiff(rows, exclude[[i]])
      if (!length(r)) next
      d0 <- as.numeric(sf::st_distance(fg[i], g[r[sf::st_nearest_feature(fg[i], g[r])]]))
      cand <- r[sf::st_is_within_distance(fg[i], g[r], dist = d0 + 1e-6)[[1]]]
      dd <- as.numeric(sf::st_distance(fg[i], g[cand])); nn[i] <- min(cand[dd == min(dd)]); nd[i] <- min(dd)
    }
    list(j = nn, d = nd)
  }
  rule <- function(name, fn) { e <- empty[[name]]; d <- list(none = if (fn %in% c("sum", "available")) 0 else NA_real_, unavailable = if (fn == "available") 0 else NA_real_)
    if (is.null(e)) d else list(none = if (identical(e[1], "zero")) 0 else NA_real_, unavailable = if (identical(e[2], "zero")) 0 else NA_real_) }
  summarise <- function(sites, sp, out) {
    for (k in names(sp$flags)) out[[k]] <- vapply(sites, function(s) sum(a[[sp$flags[[k]]]][s] %in% TRUE), integer(1))
    for (k in names(sp$numeric)) { z <- sp$numeric[[k]]; e <- rule(k, z$fn); out[[k]] <- vapply(sites, function(s) as.numeric(hg_aggregate(a[[z$field]][s], z$fn, e$none, e$unavailable)), numeric(1)) }
    out
  }
  base_near <- nearest()
  res <- lapply(buffers, function(r) {
    s <- p[p$distance_m <= r, , drop = FALSE]
    sites <- split(s$j, factor(s$i, levels = seq_len(nf)))
    out <- data.frame(id = f[[id]], buffer_m = r, stringsAsFactors = FALSE); names(out)[1] <- id
    out[[spec$count]] <- lengths(sites); out[[paste0(spec$prefix, "_any_within_buffer")]] <- lengths(sites) > 0
    if (!is.null(spec$categories)) for (k in names(spec$categories$levels)) out[[k]] <- vapply(sites, function(x) sum(a[[spec$categories$field]][x] %in% spec$categories$levels[[k]]), integer(1))
    out <- summarise(sites, spec, out)
    for (sn in names(spec$subsets)) {
      ss <- spec$subsets[[sn]]
      keep <- if (identical(ss$rule, "not_colocated")) !s$colocated else a[[ss$field]][s$j] %in% TRUE
      sub_sites <- split(s$j[keep], factor(s$i[keep], levels = seq_len(nf)))
      out[[ss$count]] <- lengths(sub_sites); if (!is.null(ss$any)) out[[ss$any]] <- lengths(sub_sites) > 0
      out <- summarise(sub_sites, ss, out)
    }
    for (k in names(spec$complement)) out[[k]] <- out[[spec$count]] - out[[spec$complement[[k]]]]
    if (!is.null(co)) { out[[co$count]] <- lengths(colocated_all); out[[co$any]] <- lengths(colocated_all) > 0
      out[[co$by_registry]] <- ifelse(is.na(reg), NA, vapply(same, length, integer(1)) > 0) }
    if (poly) { ins <- split(s$inside, factor(s$i, levels = seq_len(nf))); out[[spec$polygon[["inside"]]]] <- vapply(ins, any, logical(1)); out[[spec$polygon[["inside_count"]]]] <- vapply(ins, sum, integer(1)) }
    if (!is.null(coverage)) out[[paste0(spec$prefix, "_coverage_complete")]] <- lengths(sf::st_within(sf::st_buffer(fg, r), sf::st_union(hg_transform(coverage, crs)))) > 0
    out
  })
  x <- do.call(rbind, res)
  m <- match(x[[id]], f[[id]])
  x[[paste0("nearest_", spec$prefix, "_distance_m")]] <- base_near$d[m]
  if (poly) { bd <- sf::st_boundary(g); bn <- sf::st_nearest_feature(f, bd); x[[spec$polygon[["boundary"]]]] <- as.numeric(sf::st_distance(fg, bd[bn], by_element = TRUE))[m] }
  for (k in names(spec$nearest)) x[[k]] <- a[[spec$nearest[[k]]]][base_near$j[m]]
  for (sn in names(spec$subsets)) {
    ss <- spec$subsets[[sn]]
    sn_near <- if (identical(ss$rule, "not_colocated")) nearest(pair_ok = !p$colocated, exclude = colocated_all) else nearest(rows = which(a[[ss$field]] %in% TRUE))
    x[[ss$nearest_distance]] <- sn_near$d[m]
    for (k in names(ss$nearest)) x[[k]] <- a[[ss$nearest[[k]]]][sn_near$j[m]]
  }
  if (!is.null(co)) x[[co$threshold_out]] <- co$threshold_m
  if ("snapshot_access_date" %in% names(a)) x[[spec$snapshot %||% paste0(spec$prefix, "_snapshot_access_date")]] <- paste(unique(a$snapshot_access_date), collapse = ";")
  x <- x[order(m, x$buffer_m), ]; rownames(x) <- NULL
  pr <- p; pr[[id]] <- f[[id]][pr$i]; pr$site_id <- a[[spec$site_id]][pr$j]
  for (r in buffers) pr[[paste0("within_", r, "m")]] <- pr$distance_m <= r
  pr <- pr[order(pr$i, pr$distance_m), setdiff(names(pr), c("i", "j"))]; rownames(pr) <- NULL
  qa <- hg_proximity_qa(x, id, spec)
  message(spec$prefix, " proximity: ", nf, " facilities x ", length(buffers), " buffers; ", nrow(pr), " facility-site pairs within ", maxb, " m")
  list(features = x, pairs = pr, qa = qa)
}

# Structural QA: one row per facility and buffer, nondecreasing counts with buffer size, subset counts within totals
hg_proximity_qa <- function(x, id, spec) {
  counts <- grep("^nearest_", grep("_count$", names(x), value = TRUE), value = TRUE, invert = TRUE)
  counts <- setdiff(counts, c(spec$colocation$count))
  mono <- sum(vapply(split(x, x[[id]]), function(d) { d <- d[order(d$buffer_m), ]; sum(vapply(counts, function(k) any(diff(d[[k]]) < 0), logical(1))) }, integer(1)))
  over <- sum(vapply(setdiff(counts, spec$count), function(k) sum(x[[k]] > x[[spec$count]]), integer(1)))
  qa <- rbind(hg_qa(spec$prefix, "duplicate_facility_buffer_rows", sum(duplicated(x[c(id, "buffer_m")])), 0),
              hg_qa(spec$prefix, "nonmonotonic_count_checks", mono, 0), hg_qa(spec$prefix, "subset_counts_above_total", over, 0),
              hg_qa(spec$prefix, "missing_nearest_distance", sum(is.na(x[[paste0("nearest_", spec$prefix, "_distance_m")]])), 0))
  hg_qa_stop(qa)
}

# Settings for one configured proximity variant: empty-value rules, output layout and registry field
hg_proximity_variant <- function(cfg, variant) {
  px <- cfg$profile$proximity; v <- px$variants[[variant]]
  if (is.null(v)) stop("Unknown proximity variant: ", variant)
  list(sources = px$sources, empty = v$empty %||% list(), layouts = if (is.list(v$layout)) v$layout else NULL, facility_registry = px$facility_registry, region = v$region_county_fips)
}

# Frozen output layouts: select and rename canonical features without changing values
hg_proximity_layout <- function(x, layout) {
  miss <- setdiff(unname(unlist(layout)), names(x))
  if (length(miss)) stop("Layout refers to features not produced: ", paste(miss, collapse = ", "))
  out <- x[unname(unlist(layout))]; names(out) <- names(unlist(layout))
  out
}

# Facility-buffer backbone joined with every source; sources never drop facilities
hg_proximity_table <- function(facilities, layers, specs, buffers, crs, id = "tri_facility_id", empty = list(), layouts = NULL, facility_registry = NULL, coverage = NULL) {
  out <- NULL; pairs <- list(); qa <- list()
  for (nm in names(layers)) {
    r <- hg_proximity(facilities, layers[[nm]], specs[[nm]], buffers, crs, id, empty[[nm]] %||% list(), facility_registry, coverage)
    f <- if (is.null(layouts)) r$features else cbind(r$features[c(id, "buffer_m")], hg_proximity_layout(r$features, layouts[[nm]]))
    out <- if (is.null(out)) f else { stopifnot(identical(paste(out[[id]], out$buffer_m), paste(f[[id]], f$buffer_m))); cbind(out, f[setdiff(names(f), c(id, "buffer_m"))]) }
    pairs[[nm]] <- r$pairs; qa[[nm]] <- r$qa
  }
  message("Proximity table: ", nrow(out), " facility-buffer rows from ", length(layers), " sources")
  list(features = out, pairs = pairs, qa = do.call(rbind, qa))
}

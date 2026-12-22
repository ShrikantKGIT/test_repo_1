# 17_sensitivity: Monte Carlo against exact optimization, weighting, beta, ablation, missing candidates and leave-one-out

# Uniform random assignments: top-k membership frequency of the assignment-dependent facilities and turnover of independent pairs
hg_monte_carlo <- function(ce, G, k = 50, n = 5000, seed = 2027) {
  set.seed(seed); pr <- hg_turnover_problem(ce, k)
  if (!length(pr$U) || pr$Kp == 0) return(list(summary = data.frame(target_storm = ce$cert$target_storm[1], formulation = ce$cert$formulation[1], k = k, scenarios = n, pairs = n %/% 2,
    median_sampled = 0, p95_sampled = 0, maximum_sampled = 0, apparent_stable = 0L), frequency = NULL))
  U <- pr$U; cnt <- matrix(0L, n, length(U))   # only assignment-dependent facilities can change places
  for (g in G) { a <- g$rows; f <- match(a$REGISTRY_ID, ce$p$REGISTRY_ID[U])
    for (r in split(seq_len(nrow(a)), a$incident_id)) { s <- f[r[sample.int(length(r), n, TRUE)]]; h <- which(!is.na(s)); cnt[cbind(h, s[h])] <- cnt[cbind(h, s[h])] + 1L } }
  key <- matrix(ce$keys$key(rep(U, each = n), as.vector(cnt)), n)
  top <- t(apply(key, 1, function(v) { o <- order(-v, ce$pos[U], method = "radix"); x <- logical(length(v)); x[o[seq_len(pr$Kp)]] <- TRUE; x }))
  if (length(U) == 1) top <- t(top)
  m <- n %/% 2; tv <- pr$Kp - rowSums(top[2 * seq_len(m) - 1, , drop = FALSE] & top[2 * seq_len(m), , drop = FALSE]); fr <- colMeans(top)
  list(summary = data.frame(target_storm = ce$cert$target_storm[1], formulation = ce$cert$formulation[1], k = k, scenarios = n, pairs = m, median_sampled = stats::median(tv),
                            p95_sampled = unname(stats::quantile(tv, 0.95, type = 1)), maximum_sampled = max(tv), apparent_stable = sum(fr %in% c(0, 1))),
       frequency = data.frame(REGISTRY_ID = ce$p$REGISTRY_ID[U], frequency = fr))
}

# Certification counts under alternative settings of one storm (weightings or beta); each setting supplies its own priority table
hg_cert_counts <- function(ce_list) do.call(rbind, lapply(ce_list, `[[`, "audit"))

# Ablation: nominal top-k overlap when one environmental component is removed from the consequence score
hg_ablation <- function(p, k = c(50, 500)) {
  l <- hg_frac_parse(p$L_nom_exact); n1 <- p$rank_den[1]; full <- hg_rank_exact(p$REGISTRY_ID, p$E_num, p$E_den, l$num, l$den)
  parts <- list(wind = p$w_num, rainfall = p$r_num, population = p$p_num, tri = p$C * n1)
  do.call(rbind, lapply(names(parts), function(nm) { r <- hg_rank_exact(p$REGISTRY_ID, p$E_num - parts[[nm]], 3 * n1, l$num, l$den)
    data.frame(target_storm = p$target_storm[1], removed = nm, k = k, overlap = vapply(k, function(kk) sum(full <= kk & r <= kk), 0), facilities = nrow(p)) }))
}

# Missing candidates: certification when every incident may also match no listed facility
hg_missing_candidates <- function(p, contributions, storm, weighting = "original", ks = c(50, 500)) {
  co <- contributions[contributions$target_storm == storm, ]; has <- any(co$contributes)   # a storm without historical incidents has nothing to miss
  g <- if (has) hg_assignment_graph(co, null_option = TRUE) else NULL
  ce <- hg_certify_storm(p, if (has && nrow(g)) hg_storm_states(g, storm) else list(), weighting, ks)
  ce$audit$scenario <- if (has) "null option for every incident" else "no historical incidents"; ce$audit
}

# Leave one incident out: change of the nominal top-k when each contributing incident is removed (exact fractions)
hg_leave_one_out <- function(p, contributions, k = 50, weighting = "original") {
  co <- contributions[contributions$target_storm == p$target_storm[1], ]; inc <- unique(co$incident_id[co$contributes]); if (!length(inc)) return(NULL)
  l <- hg_frac_parse(p$L_nom_exact); base <- hg_rank_exact(p$REGISTRY_ID, p$E_num, p$E_den, l$num, l$den); top <- p$REGISTRY_ID[base <= k]
  do.call(rbind, lapply(inc, function(x) {
    aff <- unique(co$REGISTRY_ID[co$incident_id == x & co$contributes]); cand <- which(base <= k + length(aff) | p$REGISTRY_ID %in% aff)   # only affected facilities lose score
    q <- hg_priority(p[cand, setdiff(names(p), grep("^L_|uncertainty|S_nom|D_history|weighting|beta", names(p), value = TRUE))], hg_history_bounds(co[co$incident_id != x, ], weighting))
    lq <- hg_frac_parse(q$L_nom_exact); r <- hg_rank_exact(q$REGISTRY_ID, q$E_num, q$E_den, lq$num, lq$den)
    data.frame(target_storm = p$target_storm[1], incident_id = x, top_k_changes = length(setdiff(top, q$REGISTRY_ID[r <= k])))
  }))
}

# Certification study of one cohort: exact certification for every formulation, weighting and beta; for the primary weighting rank intervals, environmental-only
# against history-adjusted top-k, exact turnover against Monte Carlo, inspection budgets, missing candidates, ablation, leave-one-out and solver checks.
# Guarantees are conditional on the scoring model and the candidate options; outcome recall is descriptive while outcome labels stay quarantined.
hg_certification_study <- function(env, contributions, cfg, periods = NULL, positives = NULL, log = message) {
  co <- contributions; ks <- unlist(cfg$ks); pw <- cfg$primary; g_all <- hg_assignment_graph(co)
  sc <- list(consequence = hg_environment_score(env, "consequence", cfg$ready), release = hg_environment_score(env, "release", cfg$ready))
  B <- lapply(stats::setNames(unlist(cfg$weightings), unlist(cfg$weightings)), function(w) hg_history_bounds(co, w))
  one <- function(s) { out <- list(); fac <- list(); G <- if (any(g_all$target_storm == s)) hg_storm_states(g_all, s) else list(); t0 <- Sys.time()
    add <- function(n, x) if (!is.null(x) && nrow(x)) out[[n]] <<- rbind(out[[n]], x[setdiff(names(x), "pos")])
    lim <- function(s, f, w, b, e) add("limitations", data.frame(target_storm = s, formulation = f, weighting = w, beta = b, message = conditionMessage(e)))
    add("solver_states", data.frame(target_storm = s, components = length(G), brute_checked = sum(!is.na(ok <- vapply(G, function(x) hg_states_agree(x, x$rows), NA))), brute_failed = sum(ok %in% FALSE)))
    for (f in names(sc)) { E <- sc[[f]][sc[[f]]$target_storm == s, ]
      for (w in names(B)) { p <- hg_priority(E, B[[w]]); r <- tryCatch(hg_certify_storm(p, G, w, ks), error = function(e) e)
        if (inherits(r, "error")) { lim(s, f, w, 1, r); next }; add("certification", r$audit); if (w != pw) next
        ct <- r$cert; fac[[paste(s, f)]] <- ct; wd <- ct$upper_rank - ct$lower_rank
        add("rank_intervals", data.frame(target_storm = s, formulation = f, facilities = nrow(ct), with_interval = sum(wd > 0), median_width = if (any(wd > 0)) stats::median(wd[wd > 0]) else 0,
          p90_width = if (any(wd > 0)) unname(stats::quantile(wd[wd > 0], 0.9, type = 1)) else 0, max_width = max(wd), nominal_top50_with_interval = sum(wd > 0 & ct$nominal_rank <= 50),
          nominal_top50_max_upper = max(ct$upper_rank[ct$nominal_rank <= 50]), nominal_top500_with_interval = sum(wd > 0 & ct$nominal_rank <= 500), nominal_top500_max_upper = max(ct$upper_rank[ct$nominal_rank <= 500])))
        add("environment_vs_history", do.call(rbind, lapply(ks, function(k) data.frame(target_storm = s, formulation = f, k = k, environmental_nominal_overlap = sum(ct$environmental_rank <= k & ct$nominal_rank <= k),
          entered_with_history = sum(ct$nominal_rank <= k & ct$environmental_rank > k), guaranteed = sum(ct$upper_rank <= k), guaranteed_environmental_topk = sum(ct$upper_rank <= k & ct$environmental_rank <= k)))))
        tk <- cfg$turnover_k; tu <- tryCatch(hg_turnover(r, tk), error = function(e) e)
        if (inherits(tu, "error")) lim(s, f, w, 1, tu) else { mc <- hg_monte_carlo(r, G, tk, cfg$mc_scenarios, cfg$seed)$summary
          add("turnover", cbind(tu$result, replay_agree = hg_replay_turnover(tu, G)$agree, mc[c("scenarios", "pairs", "median_sampled", "p95_sampled", "maximum_sampled", "apparent_stable")],
                                exact_minus_sampled = tu$result$exact_maximum - mc$maximum_sampled)) }
        ex <- which(ct$method == "exact"); ex <- ex[unique(round(seq(1, length(ex), length.out = min(length(ex), cfg$replay_facilities))))]
        if (length(ex)) { rb <- hg_replay_bounds(r, G, ex); add("solver_replay", data.frame(target_storm = s, formulation = f, replayed = nrow(rb), agree = sum(rb$agree))) }
        if (f != "consequence") next
        il <- ex[seq_len(min(length(ex), cfg$ilp_facilities))]
        if (length(il) && requireNamespace("lpSolve", quietly = TRUE)) add("solver_ilp", data.frame(target_storm = s, checked = length(il),
          agree = sum(vapply(il, function(i) hg_ilp_bounds(r, G, i) == ct$lower_rank[i] && hg_ilp_bounds(r, G, i, TRUE) == ct$upper_rank[i], NA))))
        add("policies", hg_policy_summary(ct, unlist(cfg$inspection_budgets)))
        for (b in cfg$betas) { rb <- tryCatch(hg_certify_storm(p, G, w, ks, b[1], b[2]), error = function(e) e); if (inherits(rb, "error")) lim(s, f, w, b[1] / b[2], rb) else add("certification", rb$audit) }
        add("missing_candidates", tryCatch(hg_missing_candidates(p, co, s, w, ks), error = function(e) { lim(s, f, "null option", 1, e); NULL }))
        add("ablation", hg_ablation(p, ks))
        if (isTRUE(cfg$leave_one_out) && nrow(lo <- hg_leave_one_out(p, co, tk, w) %||% data.frame())) add("leave_one_out", data.frame(target_storm = s, incidents = nrow(lo),
          incidents_changing_topk = sum(lo$top_k_changes > 0), max_changes = max(lo$top_k_changes), mean_changes = mean(lo$top_k_changes)))
      } }
    log("Certified ", s, " in ", round(as.numeric(difftime(Sys.time(), t0, units = "secs"))), " s"); out$facility <- do.call(rbind, fac); out }
  storms <- sort(unique(sc$consequence$target_storm)); cores <- min(cfg$cores %||% 1L, length(storms))
  res <- if (cores > 1) parallel::mclapply(storms, one, mc.cores = cores, mc.preschedule = FALSE) else lapply(storms, one)
  bad <- vapply(res, inherits, NA, "try-error"); if (any(bad)) stop("Certification failed for ", paste(storms[bad], collapse = ", "), ": ", as.character(res[[which(bad)[1]]]))
  out <- lapply(stats::setNames(nm = unique(unlist(lapply(res, names)))), function(n) do.call(rbind, lapply(res, `[[`, n)))
  out$lemmas <- hg_lemma_audit(out$certification[out$certification$weighting == pw & out$certification$beta == 1, ], out$turnover, ks)
  if (!is.null(periods)) out$leakage <- tryCatch(hg_leakage_audit(co[co$contributes, ], periods, env), error = function(e) data.frame(target_storm = NA, message = conditionMessage(e)))
  if (!is.null(positives)) { ct <- out$facility[out$facility$formulation == "consequence", ]; m <- c("nominal_rank", "environmental_rank", "lower_rank", "upper_rank")
    pos <- positives[positives$target_storm %in% ct$target_storm, ]; out$recall <- hg_recall(ct, pos, m, ks)
    hit <- ct[paste(ct$target_storm, ct$REGISTRY_ID) %in% paste(pos$target_storm, pos$REGISTRY_ID), ]
    if (nrow(hit)) { out$paired <- do.call(rbind, lapply(ks, function(k) cbind(k = k, comparison = "nominal_vs_environmental", hg_paired_tests(hit$nominal_rank <= k, hit$environmental_rank <= k), metric_state = "quarantined")))
      out$bootstrap <- do.call(rbind, lapply(ks, function(k) cbind(k = k, method = "nominal_rank", hg_cluster_bootstrap(hit, hit$target_storm, function(d) mean(d$nominal_rank <= k), cfg$bootstrap, cfg$seed), metric_state = "quarantined"))) } }
  out
}

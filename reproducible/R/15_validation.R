# 15_validation: leakage audits, inspection policies, baseline comparisons and statistics on outcome sets (descriptive while outcomes are quarantined)

# Temporal leakage audit of the scored history: no option may use evidence dated on or after the target's first fix, and no facility may be registered after it
hg_leakage_audit <- function(contributions, periods, env = NULL) {
  co <- contributions; cut <- periods$storm_start[match(co$target_storm, periods$storm_id)]
  a <- do.call(rbind, lapply(split(seq_len(nrow(co)), co$target_storm), function(k) data.frame(target_storm = co$target_storm[k[1]], options = length(k),
    incident_on_or_after_cutoff = sum(co$incident_date[k] >= cut[k]), storm_end_on_or_after_cutoff = sum(co$storm_end[k] >= cut[k]), target_storm_option = sum(co$storm_id[k] == co$target_storm[k]))))
  if (!is.null(env$registry_date)) { s <- periods$storm_start[match(env$storm_id, periods$storm_id)]; r <- tapply(!is.na(env$registry_date) & env$registry_date > s, env$storm_id, sum)
    a$registered_after_start <- as.integer(r[a$target_storm]); a$registered_after_start[is.na(a$registered_after_start)] <- 0L }
  a$clean <- rowSums(a[setdiff(names(a), c("target_storm", "options"))]) == 0; a
}

# Inspection policies for a budget b: nominal ranking, environmental ranking, or guaranteed facilities first (upper rank <= b), then nominal order
hg_policy <- function(cert, budget, policy = c("nominal", "environmental", "certified_first")) {
  policy <- match.arg(policy)
  o <- switch(policy, nominal = order(cert$nominal_rank), environmental = order(cert$environmental_rank), certified_first = order(cert$upper_rank > budget, cert$nominal_rank))
  cert$REGISTRY_ID[o[seq_len(min(budget, nrow(cert)))]]
}

# Budget table: guaranteed facilities, assignment-dependent places and agreement of the policies for each storm and budget
hg_policy_summary <- function(cert, budgets = c(10, 25, 50, 100, 250, 500)) do.call(rbind, lapply(split(cert, cert$target_storm), function(x) do.call(rbind, lapply(budgets[budgets <= nrow(x)], function(b) {
  nm <- hg_policy(x, b, "nominal"); en <- hg_policy(x, b, "environmental"); cf <- hg_policy(x, b, "certified_first")
  data.frame(target_storm = x$target_storm[1], formulation = x$formulation[1], budget = b, guaranteed = sum(x$upper_rank <= b), assignment_dependent = sum(x$lower_rank <= b & x$upper_rank > b),
             nominal_environmental_overlap = length(intersect(nm, en)), certified_first_nominal_overlap = length(intersect(cf, nm)))
}))))

# Recall at k of outcome positives (facility-storm pairs) under several rankings, with Wilson intervals
hg_recall <- function(ranks, positives, methods, k = c(50, 500), conf = 0.95, state = "quarantined") {
  r <- ranks[paste(ranks$target_storm, ranks$REGISTRY_ID) %in% paste(positives$target_storm, positives$REGISTRY_ID), ]
  do.call(rbind, lapply(methods, function(m) do.call(rbind, lapply(k, function(kk) { h <- sum(r[[m]] <= kk); w <- hg_wilson(h, nrow(r), conf)[c("lower", "upper")]
    data.frame(method = m, k = kk, positives_in_population = nrow(r), positives_listed = nrow(positives), hits = h, recall = if (nrow(r)) h / nrow(r) else NA, lower = unname(w[1]), upper = unname(w[2]), metric_state = state, row.names = NULL) }))))
}

# Exact McNemar test of two rankings on the same positives (discordant pairs, two-sided binomial)
hg_paired_tests <- function(a, b) { x <- sum(a & !b); y <- sum(!a & b); data.frame(a_only = x, b_only = y, p_value = if (x + y) stats::binom.test(x, x + y)$p.value else 1) }

# Cluster bootstrap of a statistic over storms
hg_cluster_bootstrap <- function(x, cluster, stat, B = 2000, seed = 2027, conf = 0.95) {
  set.seed(seed); u <- unique(cluster); v <- vapply(seq_len(B), function(i) stat(x[unlist(lapply(sample(u, length(u), TRUE), function(c) which(cluster == c))), , drop = FALSE]), 0)
  data.frame(estimate = stat(x), lower = unname(stats::quantile(v, (1 - conf) / 2, na.rm = TRUE)), upper = unname(stats::quantile(v, 1 - (1 - conf) / 2, na.rm = TRUE)), clusters = length(u), B = B)
}

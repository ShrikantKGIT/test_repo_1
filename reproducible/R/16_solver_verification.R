# 16_solver_verification: independent enumeration, integer programming, witness replay and guarantee checks

# Component states by exhaustive enumeration of every assignment (independent of the incremental expansion)
hg_bruteforce_states <- function(a, max_assignments = 1e4) {
  g <- split(seq_len(nrow(a)), a$incident_id); if (prod(lengths(g)) > max_assignments) return(NULL)
  ids <- unique(stats::na.omit(a$REGISTRY_ID)); ids <- ids[order(ids, method = "radix")]
  F <- matrix(match(a$REGISTRY_ID, ids)[as.matrix(expand.grid(g, KEEP.OUT.ATTRS = FALSE))], ncol = length(g))
  unique(vapply(seq_along(ids), function(j) rowSums(F == j, na.rm = TRUE), numeric(nrow(F))), MARGIN = 1)
}
hg_states_agree <- function(st, a) { b <- hg_bruteforce_states(a); if (is.null(b)) return(NA); b <- matrix(b, ncol = length(st$ids)); setequal(apply(st$S, 1, paste, collapse = ","), apply(b, 1, paste, collapse = ",")) }

# Rank of every facility under one assignment, recomputed from the option rows alone
hg_replay_ranks <- function(ce, assignment) {
  cnt <- tabulate(match(assignment$REGISTRY_ID, ce$p$REGISTRY_ID), nbins = nrow(ce$p)); key <- ce$keys$key(seq_len(nrow(ce$p)), cnt)
  r <- integer(length(key)); r[order(-key, ce$pos, method = "radix")] <- seq_along(key); r
}

# Replay the exact bounds of selected facilities: the witness states must give the bound rank, by direct ranking
hg_replay_bounds <- function(ce, G, facilities) do.call(rbind, lapply(facilities, function(i) {
  w <- hg_exact_bounds(i, ce$keys$base, ce$owner, ce$KM, ce$pos, which(ce$owner == 0), witness = TRUE)
  lo <- hg_replay_ranks(ce, hg_assignment(G, w$lower_states))[i]; hi <- hg_replay_ranks(ce, hg_assignment(G, w$upper_states))[i]
  data.frame(REGISTRY_ID = ce$p$REGISTRY_ID[i], lower_rank = w$bounds[1], replay_lower = lo, upper_rank = w$bounds[2], replay_upper = hi, agree = lo == w$bounds[1] && hi == w$bounds[2])
}))

# Replay a turnover witness: both assignments ranked directly, the top-k sets compared
hg_replay_turnover <- function(tu, G) {
  if (is.null(tu$witness)) return(data.frame(target_storm = tu$result$target_storm, replayed = 0L, agree = tu$result$exact_maximum == 0))
  ce <- tu$problem$ce; k <- tu$result$k; tops <- lapply(1:2, function(s) which(hg_replay_ranks(ce, hg_assignment(G, tu$witness$states[s, ])) <= k))
  d <- length(setdiff(tops[[1]], tops[[2]])); data.frame(target_storm = tu$result$target_storm, formulation = tu$result$formulation, replayed = d, agree = d == tu$result$exact_maximum && length(setdiff(tops[[2]], tops[[1]])) == d)
}

# Exact rank extrema by integer programming (lpSolve), an independent solver: one binary per option row and per counted facility
hg_ilp_bounds <- function(ce, G, i, worst = FALSE, decompose = TRUE) {   # decompose = FALSE solves one program over all components
  own <- ce$owner[i]; key <- ce$keys$key; pos <- ce$pos; fixed <- which(ce$owner == 0)
  z <- if (own == 0) ce$keys$base[i] else unique(ce$KM[[own]]$K[, match(i, ce$KM[[own]]$f)])
  oj <- own; if (!decompose && length(G)) { G <- list(list(rows = do.call(rbind, lapply(G, `[[`, "rows")))); oj <- as.integer(own > 0) }
  vals <- vapply(z, function(v) {
    r <- 1 + sum(ce$keys$base[fixed] > v | (ce$keys$base[fixed] == v & pos[fixed] < pos[i]))
    for (j in seq_along(G)) {
      a <- G[[j]]$rows; f <- match(a$REGISTRY_ID, ce$p$REGISTRY_ID); fs <- setdiff(unique(stats::na.omit(f)), i)
      inc <- unique(a$incident_id); n <- nrow(a); m <- length(fs); if (!m && oj != j) next
      thr <- vapply(fs, function(x) { c <- 0:sum(f == x, na.rm = TRUE); k <- key(rep(x, length(c)), c); min(c(c[k > v | (k == v & pos[x] < pos[i])], Inf)) }, 0)
      X <- outer(inc, a$incident_id, "==") * 1; Nm <- if (m) outer(fs, f, "==") * 1 else matrix(0, 0, n); Nm[is.na(Nm)] <- 0
      big <- vapply(fs, function(x) sum(f == x, na.rm = TRUE) + 1, 0)
      A <- rbind(cbind(X, matrix(0, length(inc), m)), cbind(Nm, -diag(pmin(thr, big), m)), cbind(Nm, -diag(big, m)))
      dir <- c(rep("=", length(inc)), rep(">=", m), rep("<=", m)); rhs <- c(rep(1, length(inc)), rep(0, m), pmin(thr, big) - 1)
      if (oj == j) { ci <- (f %in% i) * 1; ci[is.na(ci)] <- 0; A <- rbind(A, c(ci, numeric(m))); dir <- c(dir, "="); rhs <- c(rhs, which(key(rep(i, length(0:sum(f == i, na.rm = TRUE))), 0:sum(f == i, na.rm = TRUE)) == v)[1] - 1) }
      fit <- lpSolve::lp(if (worst) "max" else "min", c(numeric(n), rep(1, m)), A, dir, rhs, all.bin = TRUE)
      if (fit$status != 0) return(NA_real_); r <- r + round(fit$objval)
    }
    r
  }, 0)
  if (worst) max(vals, na.rm = TRUE) else min(vals, na.rm = TRUE)
}

# Guarantee checks that must hold for every certified storm
hg_lemma_audit <- function(audit, turnover = NULL, ks = c(50, 500)) {
  x <- audit[c("target_storm", "formulation", "weighting")]
  for (k in ks) { g <- audit[[paste0("guaranteed", k)]]; d <- audit[[paste0("dependent", k)]]
    x[[paste0("guaranteed_within_", k)]] <- g <= k; x[[paste0("places_covered_", k)]] <- g + d >= k | audit$facilities < k }
  if (!is.null(turnover)) { m <- match(paste(x$target_storm, x$formulation, x$weighting), paste(turnover$target_storm, turnover$formulation, turnover$weighting))
    x$turnover_within_bound <- is.na(m) | turnover$exact_maximum[m] <= turnover$certified_upper_bound[m] }
  x$all_hold <- apply(x[setdiff(names(x), c("target_storm", "formulation", "weighting"))], 1, all); x
}

# Ranks of chosen facilities over every joint state of the components (exhaustive replay), when the number of joint states is small enough
hg_exhaustive_ranks <- function(ce, G, facilities, max_joint = 1e4) {
  ns <- vapply(G, function(g) nrow(g$S), 0); if (!length(G) || prod(ns) > max_joint) return(NULL); grid <- as.matrix(expand.grid(lapply(ns, seq_len)))
  R <- matrix(apply(grid, 1, function(s) hg_replay_ranks(ce, hg_assignment(G, s))[facilities]), nrow = length(facilities))
  data.frame(facility = facilities, joint_states = nrow(grid), min_rank = apply(R, 1, min), max_rank = apply(R, 1, max))
}

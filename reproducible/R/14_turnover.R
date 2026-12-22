# 14_turnover: exact maximum top-k turnover between two assignments, by dynamic programming over components, with witness reconstruction

# Turnover problem of one certified storm: assignment-dependent facilities U fill k - G places; thresholds are every attainable (key, position) of U
hg_turnover_problem <- function(ce, k = 50) {
  cls <- ce$cert[[paste0("top", k)]]; U <- which(cls == "assignment_dependent"); Kp <- k - sum(cls == "guaranteed")
  rel <- which(vapply(ce$KM, function(m) nrow(m$K) > 1 && any(m$f %in% U), TRUE))
  fixed <- setdiff(U, unlist(lapply(ce$KM[rel], `[[`, "f"))); fkey <- ce$keys$base[fixed]
  for (m in ce$KM) { x <- intersect(m$f, fixed); if (length(x)) fkey[match(x, fixed)] <- m$K[1, match(x, m$f)] }
  cols <- lapply(ce$KM[rel], function(m) which(m$f %in% U))
  th <- unique(rbind(data.frame(key = fkey, pos = ce$pos[fixed]),
                     do.call(rbind, c(list(data.frame(key = numeric(), pos = integer())), lapply(seq_along(rel), function(j) { m <- ce$KM[[rel[j]]]
                       do.call(rbind, lapply(cols[[j]], function(c) data.frame(key = unique(m$K[, c]), pos = ce$pos[m$f[c]])))})))))
  th <- th[order(-th$key, th$pos), ]
  list(k = k, Kp = Kp, U = U, rel = rel, cols = cols, fixed = fixed, fkey = fkey, fpos = ce$pos[fixed], th = th, bound = max(0, min(Kp, length(U) - Kp)), ce = ce)
}

# Winners of a threshold: facilities at or above it in the (key descending, position ascending) order
hg_wins <- function(pr, t) {
  fw <- pr$fkey > pr$th$key[t] | (pr$fkey == pr$th$key[t] & pr$fpos <= pr$th$pos[t])
  cw <- lapply(seq_along(pr$rel), function(j) { m <- pr$ce$KM[[pr$rel[j]]]; c <- pr$cols[[j]]; K <- m$K[, c, drop = FALSE]
    K > pr$th$key[t] | (K == pr$th$key[t] & matrix(pr$ce$pos[m$f[c]] <= pr$th$pos[t], nrow(K), length(c), byrow = TRUE)) })
  list(fw = fw, cw = cw)
}

# A threshold is feasible when some assignment attains its value (the facility holds that key) and gives it exactly Kp winners, so it is that
# assignment's Kp-th place; every assignment's top set comes from its own Kp-th place, so restricting pairs to these thresholds keeps the maximum exact
hg_feasible_thresholds <- function(pr) vapply(seq_len(nrow(pr$th)), function(t) {
  w <- hg_wins(pr, t); s <- sum(w$fw); if (s > pr$Kp) return(FALSE); a <- s
  for (j in seq_along(w$cw)) { A <- w$cw[[j]]; m <- pr$ce$KM[[pr$rel[j]]]; c <- pr$cols[[j]][match(pr$th$pos[t], pr$ce$pos[m$f[pr$cols[[j]]]])]
    if (!is.na(c)) A <- A[m$K[, c] == pr$th$key[t], , drop = FALSE]
    a <- unique(as.vector(outer(a, unique(rowSums(A)), `+`))); a <- a[a <= pr$Kp]; if (!length(a)) return(FALSE) }
  pr$Kp %in% a
}, TRUE)

# Minimum overlap of two top-k sets with thresholds a and b; with path = TRUE the chosen state pair of each relevant component is returned
hg_turnover_dp <- function(pr, wa, wb, path = FALSE) {
  K <- pr$Kp; ca <- sum(wa$fw); cb <- sum(wb$fw); if (ca > K || cb > K) return(list(overlap = Inf))
  D <- matrix(Inf, K + 1, K + 1); D[ca + 1, cb + 1] <- sum(wa$fw & wb$fw); P <- if (path) array(list(), c(K + 1, K + 1)) else NULL; if (path) P[[ca + 1, cb + 1]] <- integer(0)
  for (j in seq_along(pr$rel)) {
    A <- wa$cw[[j]]; B <- wb$cw[[j]]; x <- rowSums(A); y <- rowSums(B); if (as.numeric(nrow(A)) * nrow(B) > 4e6) stop(sprintf("State pairs of one component exceed 4e6 (%d x %d states)", nrow(A), nrow(B)))
    nx <- length(x); ny <- length(y); xx <- rep(x, times = ny); yy <- rep(y, each = nx); o <- as.vector(A %*% t(B)); kp <- which(xx <= K & yy <= K)
    kp <- kp[order(xx[kp] * (K + 1) + yy[kp], o[kp])]; kp <- kp[!duplicated(xx[kp] * (K + 1) + yy[kp])]
    z <- list(a = (kp - 1) %% nx + 1, b = (kp - 1) %/% nx + 1, x = xx[kp], y = yy[kp], o = o[kp])
    N <- matrix(Inf, K + 1, K + 1); NP <- if (path) array(list(), c(K + 1, K + 1)) else NULL
    for (v in seq_along(z$o)) {
      r <- seq_len(K + 1 - z$x[v]); c <- seq_len(K + 1 - z$y[v]); cand <- D[r, c, drop = FALSE] + z$o[v]; cur <- N[r + z$x[v], c + z$y[v], drop = FALSE]
      better <- cand < cur
      if (any(better)) { N[r + z$x[v], c + z$y[v]][better] <- cand[better]
        if (path) for (e in which(better)) { i <- row(cand)[e]; jj <- col(cand)[e]; NP[[i + z$x[v], jj + z$y[v]]] <- c(P[[i, jj]], z$a[v], z$b[v]) } }
    }
    D <- N; P <- NP
  }
  list(overlap = D[K + 1, K + 1], path = if (path) P[[K + 1, K + 1]] else NULL)
}

# Exact maximum turnover: minimum overlap over all pairs of feasible thresholds, then the witness pair of assignments
hg_turnover <- function(ce, k = 50) {
  t0 <- Sys.time(); pr <- hg_turnover_problem(ce, k)
  res <- data.frame(target_storm = ce$cert$target_storm[1], formulation = ce$cert$formulation[1], weighting = ce$cert$weighting[1], k = k, guaranteed = k - pr$Kp, dependent = length(pr$U),
                    places = pr$Kp, certified_upper_bound = pr$bound, thresholds = nrow(pr$th), feasible_thresholds = 0L, pairs = 0L, exact_maximum = 0L, bound_attained = pr$bound == 0, seconds = NA)
  if (pr$bound == 0) { res$seconds <- as.numeric(difftime(Sys.time(), t0, units = "secs")); return(list(result = res, witness = NULL, problem = pr)) }
  ok <- which(hg_feasible_thresholds(pr)); W <- lapply(ok, function(t) hg_wins(pr, t)); best <- Inf; pair <- NULL; n <- 0L
  for (i in seq_along(ok)) { for (j in i:length(ok)) { n <- n + 1L; o <- hg_turnover_dp(pr, W[[i]], W[[j]])$overlap; if (o < best) { best <- o; pair <- c(i, j) }; if (best == pr$Kp - pr$bound) break }
    if (best == pr$Kp - pr$bound) break }   # the certified bound is attained: no pair can do better
  pa <- hg_turnover_dp(pr, W[[pair[1]]], W[[pair[2]]], path = TRUE)$path
  st <- matrix(1L, 2, length(ce$KM)); if (length(pa)) { st[1, pr$rel] <- pa[c(TRUE, FALSE)]; st[2, pr$rel] <- pa[c(FALSE, TRUE)] }
  res[c("feasible_thresholds", "pairs", "exact_maximum")] <- list(length(ok), n, as.integer(pr$Kp - best)); res$bound_attained <- res$exact_maximum == pr$bound
  res$seconds <- as.numeric(difftime(Sys.time(), t0, units = "secs"))
  list(result = res, witness = list(states = st, thresholds = pr$th[ok[pair], ]), problem = pr)
}

# Assignment (one option row per incident) from chosen component states
hg_assignment <- function(G, states) do.call(rbind, lapply(seq_along(G), function(j) { w <- G[[j]]$W[states[j], ]; G[[j]]$rows[w, c("incident_id", "REGISTRY_ID")] }))

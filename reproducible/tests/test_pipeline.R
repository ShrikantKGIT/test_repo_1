# Integrated verification: test logic for modules 01-18, pipeline structure and module coverage, resume after an interrupted run without recomputing
# finished targets, and regressions of the pipeline outputs against the research references and the committed Phase 5 tables.
# Usage: source("tests/test_pipeline.R"); hg_test_pipeline(store = <targets store>)   Results: <reports>/test_pipeline.csv and test_results.csv.
hg_test_pipeline <- function(root = normalizePath(Sys.getenv("HG_ROOT", ".")), store = Sys.getenv("HG_STORE", ""), out = Sys.getenv("HG_REPORTS", "reports"), logic = TRUE, files = NULL, delta_store = "") {
  res <- list(); add <- function(group, check, passed, detail = "") res[[length(res) + 1]] <<- data.frame(group = group, check = check, passed = isTRUE(passed), detail = paste(detail, collapse = "; "))
  dir.create(out, recursive = TRUE, showWarnings = FALSE); script <- file.path(root, "_targets.R"); Sys.setenv(HG_ROOT = root)
  for (f in sort(list.files(file.path(root, "R"), "\\.R$", full.names = TRUE))) source(f)
  if (logic) {   # test logic of every module, with the 12-storm regressions when the research references are present
    if (!nzchar(Sys.getenv("HG_REFS"))) Sys.setenv(HG_REFS = file.path(Sys.getenv("HG_FIXTURES"), "refs")); if (!nzchar(Sys.getenv("HG_OUT"))) Sys.setenv(HG_OUT = file.path(out, "comparisons"))
    dir.create(Sys.getenv("HG_OUT"), recursive = TRUE, showWarnings = FALSE); lg <- file.path(root, "tests", "logic"); old <- setwd(lg); on.exit(setwd(old), add = TRUE)
    if (!nzchar(Sys.getenv("HG_MOCK_URL")) && nzchar(Sys.which("python3"))) { system(sprintf("nohup python3 mock-service.txt 8765 > %s 2>&1 &", file.path(tempdir(), "mock.log"))); Sys.setenv(HG_MOCK_URL = "http://127.0.0.1:8765"); Sys.sleep(2) }
    source("helper-load.txt"); fs <- sort(list.files(".", "^test-.*\\.txt$")); if (!is.null(files)) fs <- intersect(fs, files)
    tr <- do.call(rbind, lapply(fs, function(f) { r <- tryCatch(as.data.frame(testthat::test_file(f, reporter = "summary", env = new.env(parent = globalenv()))),
      error = function(e) data.frame(test = paste("file error:", conditionMessage(e)), nb = 0, failed = 1, skipped = FALSE, error = TRUE, real = NA))
      if (!nrow(r)) r <- data.frame(test = "whole file skipped", nb = 0, failed = 1, skipped = FALSE, error = TRUE, real = NA); r$file <- f; r[c("file", "test", "nb", "failed", "skipped", "error", "real")] }))
    setwd(old); utils::write.csv(tr, file.path(out, "test_results.csv"), row.names = FALSE)
    add("test logic", "every test block passes", all(tr$failed == 0 & !tr$error), sprintf("%d files, %d blocks, %d failed, %d skipped", length(fs), nrow(tr), sum(tr$failed > 0 | tr$error), sum(tr$skipped)))
  }
  # Pipeline structure: valid script, acyclic graph, dynamic branching, every module reached from a target (08_proximity serves the North Carolina profile only)
  add("structure", "pipeline script is valid", is.null(tryCatch(targets::tar_validate(script = script, callr_function = NULL, envir = globalenv()), error = function(e) e)))
  m <- targets::tar_manifest(script = script, callr_function = NULL, envir = globalenv()); net <- targets::tar_network(script = script, targets_only = FALSE, callr_function = NULL, envir = globalenv())
  g <- igraph::graph_from_data_frame(net$edges, vertices = net$vertices["name"]); tg <- net$vertices$name[net$vertices$type %in% c("stem", "pattern")]
  add("structure", "dependency graph is acyclic", igraph::is_dag(g), sprintf("%d targets, %d dynamic, %d edges between targets", nrow(m), sum(!is.na(m$pattern)), nrow(targets::tar_network(script = script, targets_only = TRUE, callr_function = NULL, envir = globalenv())$edges)))
  up <- unique(unlist(lapply(tg, function(t) names(igraph::subcomponent(g, t, mode = "in")))))
  cov <- vapply(sort(list.files(file.path(root, "R"), "\\.R$", full.names = TRUE)), function(f) { e <- new.env(); sys.source(f, e); sum(ls(e) %in% up) }, 0)
  names(cov) <- basename(names(cov)); add("structure", "every module except 08_proximity feeds a target", all(cov[names(cov) != "08_proximity.R"] > 0), paste(sub("\\.R$", "", names(cov)), cov, sep = ":"))
  # Resume: a run interrupted by an error keeps its finished branches; the rerun builds only the rest; a third run builds nothing
  d <- tempfile("hg_resume"); dir.create(d); flag <- file.path(d, "interrupt"); file.create(flag)
  writeLines(c("library(targets)", sprintf("flag <- '%s'", flag), "list(tar_target(x, 1:4), tar_target(y, { if (x == 3 && file.exists(flag)) stop('interrupted'); x^2 }, pattern = map(x)), tar_target(z, sum(y)))"), file.path(d, "_targets.R"))
  r <- withr::with_dir(d, { a <- tryCatch({ targets::tar_make(reporter = "silent"); "completed" }, error = function(e) "interrupted"); p1 <- targets::tar_progress(); unlink(flag)
    targets::tar_make(reporter = "silent"); p2 <- targets::tar_progress(); targets::tar_make(reporter = "silent"); p3 <- targets::tar_progress()
    list(a = a, p1 = p1, p2 = p2, p3 = p3, z = targets::tar_read(z), out = targets::tar_outdated()) })
  b <- function(p) p$name[p$progress %in% c("built", "completed")]
  add("resume", "an interrupted run resumes without rebuilding finished branches", r$a == "interrupted" && length(intersect(b(r$p1), b(r$p2))) == 0 && r$z == 30,
      sprintf("first run built %d, second %d, third %d", length(b(r$p1)), length(b(r$p2)), length(b(r$p3))))
  add("resume", "an unchanged pipeline rebuilds nothing", length(b(r$p3)) == 0 && length(r$out) == 0)
  if (nzchar(store) && file.exists(file.path(store, "meta", "meta"))) {   # the full run
    o <- targets::tar_outdated(script = script, store = store, callr_function = NULL, envir = globalenv()); add("full run", "no target is outdated after the run", length(o) == 0, head(o, 10))
    p <- targets::tar_progress(store = store); add("full run", "no target errored", !any(p$progress == "errored"))
    dc <- targets::tar_read(delta_check, store = store); add("delta", "delta path equals the full run and corrected records touch later storms only", all(dc$passed), paste(dc$check[!dc$passed]))
    ce <- targets::tar_read(cert, store = store); eq <- function(a, b, k) { a <- a[!grepl("seconds", names(a))]; b <- b[names(a)]; a <- a[do.call(order, unname(a)), ]; b <- b[do.call(order, unname(b)), ]; rownames(a) <- rownames(b) <- NULL; isTRUE(all.equal(a, b, check.attributes = FALSE)) }
    if (nzchar(delta_store) && file.exists(file.path(delta_store, "meta", "meta"))) { de <- targets::tar_read(cert, store = delta_store); af <- targets::tar_read(affected, store = delta_store)
      add("delta", "an end-to-end delta run from the release equals the full run", eq(ce$certification, de$certification, c("target_storm", "formulation", "weighting", "beta")) &&
          eq(ce$turnover, de$turnover, c("target_storm", "formulation")) && eq(ce$facility, de$facility, c("target_storm", "formulation", "REGISTRY_ID")), paste("recomputed:", paste(af, collapse = " "))) }
    if (is.null(targets::tar_read(regression, store = store))) { x <- do.call(rbind, res); utils::write.csv(x, file.path(out, "test_pipeline.csv"), row.names = FALSE); print(x[c("group", "check", "passed")], row.names = FALSE); return(invisible(x)) }
    rg <- targets::tar_read(regression, store = store); add("regression", "12-storm certification and Harvey turnover equal the research tables", all(rg$result == "pass"), sprintf("%d of %d", sum(rg$result == "pass"), nrow(rg)))
    tb <- file.path(root, "tables", "phase5"); rd <- function(f) utils::read.csv(file.path(tb, f))
    k <- c("target_storm", "formulation", "weighting", "beta"); a <- merge(ce$certification, rd("cohort32_certification.csv"), by = k, suffixes = c("", ".ref"))
    v <- c("facilities", "integer_scale", "components", "states", "guaranteed50", "dependent50", "guaranteed500", "dependent500")
    add("regression", "32-storm certification equals the committed Phase 5 table", nrow(a) == nrow(rd("cohort32_certification.csv")) && all(vapply(v, function(x) isTRUE(all.equal(as.numeric(a[[x]]), as.numeric(a[[paste0(x, ".ref")]]))), NA)), sprintf("%d rows", nrow(a)))
    t <- merge(ce$turnover, rd("cohort32_turnover.csv"), by = c("target_storm", "formulation"), suffixes = c("", ".ref"))
    add("regression", "32-storm exact turnover and Monte Carlo equal the committed Phase 5 table", all(t$exact_maximum == t$exact_maximum.ref & t$certified_upper_bound == t$certified_upper_bound.ref & t$maximum_sampled == t$maximum_sampled.ref), sprintf("%d rows", nrow(t)))
    h <- targets::tar_read(headlines, store = store); hr <- rd("headline_findings.csv"); hr <- hr[hr$cohort == "cohort32", ]; j <- match(paste(h$headline, h$finding, h$formulation), paste(hr$headline, hr$finding, hr$formulation))
    add("regression", "32-storm headline values equal the committed headline table", !anyNA(j) && isTRUE(all.equal(h$value, hr$value[j], tolerance = 1e-12)), sprintf("%d headlines", nrow(h)))
  }
  x <- do.call(rbind, res); utils::write.csv(x, file.path(out, "test_pipeline.csv"), row.names = FALSE); print(x[c("group", "check", "passed")], row.names = FALSE); invisible(x)
}

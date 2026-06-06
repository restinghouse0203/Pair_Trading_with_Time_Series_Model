# Johansen test helpers (urca::ca.jo index mapping)
# urca stores teststat[1] for H0: r <= 1 and teststat[n] for H0: r = 0

johansen_rank_indices <- function(teststat) {
  n <- length(teststat)
  list(r0 = n, r1 = n - 1L)
}

interpret_johansen_rank <- function(trace_stats, trace_cvals, alpha = 0.05) {
  idx <- johansen_rank_indices(trace_stats)
  col <- which(colnames(trace_cvals) == paste0(alpha * 100, "pct"))
  if (length(col) == 0) col <- 2L
  reject_r0 <- trace_stats[idx$r0] > trace_cvals[idx$r0, col]
  fail_r1 <- trace_stats[idx$r1] <= trace_cvals[idx$r1, col]
  if (reject_r0 && fail_r1) {
    "exactly_one"
  } else if (!reject_r0) {
    "none"
  } else {
    "two_or_more"
  }
}

run_johansen_bhp_vale <- function(bhp_log, vale_log) {
  xt <- cbind(bhp_log, vale_log)
  colnames(xt) <- c("BHP", "VALE")
  trace <- ca.jo(xt, ecdet = "const", type = "trace", K = 2, spec = "transitory")
  eigen <- ca.jo(xt, ecdet = "const", type = "eigen", K = 2, spec = "transitory")
  idx <- johansen_rank_indices(trace@teststat)
  beta <- trace@V[, 1]
  list(
    trace_stats = trace@teststat,
    trace_cvals = trace@cval,
    eigen_stats = eigen@teststat,
    eigen_cvals = eigen@cval,
    idx = idx,
    rank = interpret_johansen_rank(trace@teststat, trace@cval),
    beta = beta,
    hedge_ratio = -beta[2] / beta[1]
  )
}

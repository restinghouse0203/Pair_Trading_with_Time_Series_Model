# Smoke + integration tests for Johansen logic (matches app.R)
# Run from project root: Rscript tests/test_johansen.R

library(urca)
library(zoo)
library(tseries)

source("R/johansen_helpers.R")
source("R/pair_config.R")

DATA_DIR <- "data"
data_path <- function(filename) file.path(DATA_DIR, filename)

cat("=== JOHANSEN TEST SUITE ===\n\n")

# Load data
bhp_raw <- read.table(data_path("d-bhp0206.txt"), header = TRUE)
vale_raw <- read.table(data_path("d-vale0206.txt"), header = TRUE)
bhp_log <- log(bhp_raw[, 9])
vale_log <- log(vale_raw[, 9])
cat("✓ Data loaded (n =", length(bhp_log), ")\n")

res <- run_johansen_bhp_vale(bhp_log, vale_log)
idx <- res$idx

cat("\n--- Trace test (expected: reject r=0, fail to reject r<=1 → r=1) ---\n")
cat(sprintf("  H0: r = 0  | stat %.4f | 5%% crit %.4f | %s\n",
            res$trace_stats[idx$r0], res$trace_cvals[idx$r0, 2],
            ifelse(res$trace_stats[idx$r0] > res$trace_cvals[idx$r0, 2], "REJECT", "FAIL TO REJECT")))
cat(sprintf("  H0: r <= 1 | stat %.4f | 5%% crit %.4f | %s\n",
            res$trace_stats[idx$r1], res$trace_cvals[idx$r1, 2],
            ifelse(res$trace_stats[idx$r1] > res$trace_cvals[idx$r1, 2], "REJECT", "FAIL TO REJECT")))

cat("\n--- Max eigen test ---\n")
cat(sprintf("  H0: r = 0 | stat %.4f | 5%% crit %.4f\n",
            res$eigen_stats[idx$r0], res$eigen_cvals[idx$r0, 2]))
cat(sprintf("  H0: r = 1 | stat %.4f | 5%% crit %.4f\n",
            res$eigen_stats[idx$r1], res$eigen_cvals[idx$r1, 2]))

cat(sprintf("\n  Rank interpretation: %s\n", res$rank))
cat(sprintf("  Hedge ratio γ: %.4f (expected ~0.717)\n", res$hedge_ratio))

# Assertions vs Rmd knitted reference values
stopifnot(res$rank == "exactly_one")
stopifnot(abs(res$trace_stats[idx$r0] - 47.7741) < 0.01)
stopifnot(abs(res$trace_cvals[idx$r0, 2] - 19.96) < 0.01)
stopifnot(abs(res$trace_stats[idx$r1] - 7.7789) < 0.01)
stopifnot(abs(res$trace_cvals[idx$r1, 2] - 9.24) < 0.01)
stopifnot(abs(res$hedge_ratio - 0.7177) < 0.01)

# KO/PEP educational pair — expect NO cointegration
cat("\n--- KO/PEP (educational: expect rank = none) ---\n")
ko_pep <- load_pair_is_data("ko_pep", DATA_DIR)
res_ko <- run_johansen_bhp_vale(ko_pep$y1_log, ko_pep$y2_log)
cat(sprintf("  Rank: %s (expected: none)\n", res_ko$rank))
cat(sprintf("  OLS R²: %.4f (expected ~0.35)\n", summary(lm(ko_pep$y1_log ~ ko_pep$y2_log))$r.squared))
stopifnot(res_ko$rank == "none")

# OLS sanity check
ols <- lm(bhp_log ~ vale_log)
stopifnot(abs(summary(ols)$r.squared - 0.9899) < 0.001)

cat("\n=== ALL TESTS PASSED ===\n")

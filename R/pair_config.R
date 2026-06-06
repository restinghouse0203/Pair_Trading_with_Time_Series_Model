# Pair definitions and data loaders for Shiny app

PAIR_CATALOG <- list(
  bhp_vale = list(
    id = "bhp_vale",
    label = "BHP vs VALE",
    y1 = "BHP",
    y2 = "VALE",
    is_period = "2002-2006",
    os_period = "2007-2023",
    educational = FALSE,
    defaults = list(gamma = 0.717, mu = 1.829, threshold = 1)
  ),
  ko_pep = list(
    id = "ko_pep",
    label = "KO vs PEP",
    y1 = "KO",
    y2 = "PEP",
    is_period = "2001-2007",
    os_period = "2008-2023",
    educational = TRUE,
    defaults = list(gamma = 0.673, mu = 0.259, threshold = 1)
  )
)

get_pair_config <- function(pair_id) {
  cfg <- PAIR_CATALOG[[pair_id]]
  if (is.null(cfg)) stop("Unknown pair: ", pair_id)
  cfg
}

EDUCATIONAL_WARNING_KO_PEP <- paste(
  "Educational example only: KO and PEP operate in the same beverage sector and may look correlated,",
  "but the Johansen test fails to confirm cointegration (r = 0 at 5%) for 2001-2007.",
  "In-sample OLS R-squared is ~35% (vs ~99% for BHP/VALE) and ADF on residuals does not reject a unit root.",
  "Visual comovement is not a tradable stationary spread — always validate with Johansen before stat arb."
)

load_pair_is_data <- function(pair_id, data_dir = "data") {
  path <- function(f) file.path(data_dir, f)
  cfg <- get_pair_config(pair_id)

  if (pair_id == "bhp_vale") {
    y1_raw <- read.table(path("d-bhp0206.txt"), header = TRUE)
    y2_raw <- read.table(path("d-vale0206.txt"), header = TRUE)
    dates <- as.Date(paste(y1_raw$year, y1_raw$Mon, y1_raw$day, sep = "-"), format = "%Y-%m-%d")
    y1_log <- log(y1_raw[, 9])
    y2_log <- log(y2_raw[, 9])
  } else if (pair_id == "ko_pep") {
    pair <- read.zoo(path("ko_pep_is.csv"), header = TRUE, sep = ",", format = "%Y-%m-%d")
    dates <- as.Date(index(pair))
    y1_log <- as.numeric(log(pair[, 1]))
    y2_log <- as.numeric(log(pair[, 2]))
  } else {
    stop("No loader for pair: ", pair_id)
  }

  list(config = cfg, dates = dates, y1_log = y1_log, y2_log = y2_log)
}

load_pair_os_data <- function(pair_id, data_dir = "data") {
  path <- function(f) file.path(data_dir, f)
  cfg <- get_pair_config(pair_id)

  if (pair_id == "bhp_vale") {
    y1_os <- read.zoo(path("BHP_OS.csv"), header = TRUE, sep = ",", format = "%Y-%m-%d")
    y2_os <- read.zoo(path("VALE_OS.csv"), header = TRUE, sep = ",", format = "%Y-%m-%d")
    y1_adj <- y1_os[, ncol(y1_os)]
    y2_adj <- y2_os[, ncol(y2_os)]
  } else if (pair_id == "ko_pep") {
    y1_os <- read.zoo(path("KO_OS.csv"), header = TRUE, sep = ",", format = "%Y-%m-%d")
    y2_os <- read.zoo(path("PEP_OS.csv"), header = TRUE, sep = ",", format = "%Y-%m-%d")
    y1_adj <- y1_os[, 1]
    y2_adj <- y2_os[, 1]
  } else {
    stop("No OOS loader for pair: ", pair_id)
  }

  os_pair <- merge(y1_adj, y2_adj, all = FALSE)
  colnames(os_pair) <- c("y1", "y2")
  log_pair <- log(os_pair)
  list(config = cfg, log_pair = log_pair, dates = index(log_pair))
}

#' Aligned out-of-sample backtest (avoids xts index length mismatch)
compute_os_backtest <- function(os_log_pair, positions_os, gamma, mu, sd_w, cfg) {
  y1 <- as.numeric(os_log_pair$y1)
  y2 <- as.numeric(os_log_pair$y2)
  dates <- as.Date(index(os_log_pair))
  n <- length(y1)

  ret_y1 <- c(NA, diff(y1))
  ret_y2 <- c(NA, diff(y2))
  pos <- as.numeric(positions_os)

  ok <- complete.cases(ret_y1, ret_y2, pos)
  ret_y1 <- ret_y1[ok]
  ret_y2 <- ret_y2[ok]
  pos <- pos[ok]
  dates_ret <- dates[ok]

  strat_ret <- pos * (ret_y1 - gamma * ret_y2)
  bench_ret <- 0.5 * ret_y1 + 0.5 * ret_y2

  cum_pnl <- cumsum(strat_ret)
  cum_bench <- cumsum(bench_ret)

  list(
    strat_ret = strat_ret,
    bench_ret = bench_ret,
    cum_pnl = cum_pnl,
    cum_bench = cum_bench,
    dates_ret = dates_ret,
    pnl = sum(strat_ret),
    pnl_bench = sum(bench_ret),
    max_dd = min(cum_pnl - cummax(cum_pnl)),
    sharpe = mean(strat_ret) / sd(strat_ret) * sqrt(252),
    sharpe_bench = mean(bench_ret) / sd(bench_ret) * sqrt(252),
    hit_rate = sum(strat_ret > 0) / length(strat_ret[strat_ret != 0]),
    gamma = gamma,
    mu = mu,
    sd_w = sd_w,
    os_period = cfg$os_period,
    pair_label = cfg$label,
    pair_id = cfg$id
  )
}

os_analysis_tags <- function(pair_id) {
  if (pair_id == "ko_pep") {
    tagList(
      h5("Out-of-Sample Challenges (2008-2023) — Educational Contrast Case"),
      tags$ul(
        tags$li(strong("Johansen rejects cointegration:"),
                " Trace stat 10.85 < 5% critical 19.96 (2001-2007); ADF on OLS residuals p ≈ 0.49 — the spread is not reliably stationary."),
        tags$li(strong("Franchise vs integrated retail:"),
                " Coca-Cola (KO) reported ~69% of 2023 net revenue from concentrate sold to bottling partners (asset-light franchise model). PepsiCo (PEP) reported ~55% from beverages and ~45% from Frito-Lay snacks (~$24B snack revenue in FY2023) — an integrated retail/CPG mix. Same aisle, different economics."),
        tags$li(strong("Weak statistical fit:"),
                " In-sample OLS R² ≈ 0.35 vs 0.99 for BHP/VALE; mean-reversion rules have no validated long-run equilibrium."),
        tags$li(strong("Divergent catalysts:"),
                " Health/sugar narratives, energy-drink share gains, and PEP's snack portfolio drove earnings paths apart even when headline correlation looked stable.")
      ),
      h5("Lessons (Why This Pair Failed Validation)"),
      tags$ul(
        tags$li(strong("Test before trading:"), " Require Johansen rank r ≥ 1 — never rely on visual correlation alone."),
        tags$li(strong("Fundamental screen:"), " Pairs with different revenue models (franchise vs retail/snack) often fail cointegration."),
        tags$li(strong("Contrast with BHP/VALE:"), " Use this case to see what a rejected pair looks like versus a confirmed r = 1 relationship."),
        tags$li(strong("Portfolio flag:"), " A pair that fails Johansen is a diversification red flag, not a stat-arb opportunity.")
      )
    )
  } else {
    tagList(
      h5("Out-of-Sample Challenges (2007-2023)"),
      tags$ul(
        tags$li(strong("2008 Financial Crisis:"),
                " Correlations approached 1, but spreads widened unpredictably due to liquidity constraints."),
        tags$li(strong("Vale Dam Disasters:"),
                " Massive structural breaks in 2015 (Mariana) and 2019 (Brumadinho) caused permanent price shifts."),
        tags$li(strong("Regime Changes:"),
                " The cointegration relationship identified in 2002-2006 broke down over the longer horizon."),
        tags$li(strong("Static Parameters:"),
                " Fixed hedge ratio and mean became inappropriate as market conditions evolved.")
      ),
      h5("Recommended Improvements"),
      tags$ul(
        tags$li(strong("Rolling Window Calibration:"), " Recalibrate γ and μ using 1-year rolling windows."),
        tags$li(strong("Stop-Loss Implementation:"), " Hard stop-loss when spread exceeds 3σ threshold."),
        tags$li(strong("Kalman Filter:"), " Dynamic estimation of time-varying parameters."),
        tags$li(strong("Regime Detection:"), " Markov-switching models to identify structural breaks.")
      )
    )
  }
}

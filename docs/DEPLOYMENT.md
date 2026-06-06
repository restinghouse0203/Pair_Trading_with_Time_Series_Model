# Deployment Guide

Live app: [https://tyau0203.shinyapps.io/pair-trading-bhp-vale/](https://tyau0203.shinyapps.io/pair-trading-bhp-vale/)

## shinyapps.io (recommended)

1. Install and authenticate:

```r
install.packages("rsconnect")
# Run the setAccountInfo() command from shinyapps.io Account > Tokens
```

2. Deploy from project root:

```r
source("deploy.R")
```

`deploy.R` uploads `app.R` and all files under `data/`.

## Local run

```r
source("run.R")
```

If Safari blocks HTTP localhost, use Chrome/Firefox or RStudio's viewer pane.

## Required R packages

**Required:** `shiny`, `urca`, `zoo`, `tseries`

**Optional (enables VECM + OOS backtest):** `quantmod`, `tsDyn`, `vars`

```r
install.packages(c("shiny", "urca", "zoo", "tseries", "quantmod", "tsDyn", "vars"))
```

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Johansen button hidden | Ensure data loaded; Johansen needs only `urca` |
| OOS tab empty | Install `quantmod`; confirm `data/BHP_OS.csv` and `data/VALE_OS.csv` exist |
| Safari HTTPS error | Use Chrome/Firefox or disable Safari HTTPS-Only mode |
| Port in use | Change port in `run.R` |

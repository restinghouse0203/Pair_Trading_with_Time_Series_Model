# Pair Trading with VECM: BHP/VALE + KO/PEP Educational Example

Interactive statistical-arbitrage dashboard and R Markdown analysis using Vector Error Correction Models (VECM) and Johansen cointegration tests.

**Live demo:** [https://tyau0203.shinyapps.io/pair-trading-bhp-vale/](https://tyau0203.shinyapps.io/pair-trading-bhp-vale/) *(not yet updated with KO/PEP — deploy locally first)*

**Author:** Tony Au ([restinghouse0203](https://github.com/restinghouse0203))

---

## What this project does

1. **Pair selector** — **BHP/VALE** (confirmed cointegration, r = 1) or **KO/PEP** (educational failed example, r = 0).
2. **Data preparation** — log-transform daily prices; in-sample periods differ by pair.
3. **Preliminary analysis** — OLS hedge ratio, AR(2) residuals, ADF stationarity test.
4. **Cointegration** — Johansen trace/max-eigen tests; VECM estimation (`tsDyn`).
5. **Stat arb strategy** — mean-reversion on spread \(w_t = Y1_t - \gamma \cdot Y2_t\).
6. **Backtest** — in-sample and out-of-sample performance with pair-specific interpretation.

**KO/PEP educational warning:** Same beverage aisle, different economics — KO is a franchise concentrate model (~69% of FY2023 revenue from bottler sales); PEP is integrated beverages + Frito-Lay snacks (~45% of FY2023 revenue from foods). Johansen fails to confirm cointegration; OLS R² ≈ 0.35 vs 0.99 for BHP/VALE.

---

## Quick start

```r
setwd("/path/to/pair-trading-vecm")  # project root
install.packages(c("shiny", "urca", "zoo", "tseries", "quantmod", "tsDyn", "vars"))
source("run.R")
```

Knit the reports:

```r
rmarkdown::render("reports/bhp-vale-analysis.Rmd")
rmarkdown::render("reports/ko-pep-educational.Rmd")
```

Run the Shiny app (run commands on **separate lines** — zsh treats `#` as a comment delimiter):

```bash
Rscript tests/test_johansen.R
Rscript -e 'source("run.R")'
```

Refresh KO/PEP data (optional):

```bash
Rscript scripts/fetch_ko_pep_data.R
```

---

## Repository structure

```
pair-trading-vecm/
├── README.md
├── IMPLEMENTATION_PLAN.md
├── app.R                     # Shiny app with pair selector
├── run.R                     # Local launcher
├── deploy.R                  # shinyapps.io deployment (when ready)
├── .gitignore
│
├── R/
│   ├── johansen_helpers.R    # Johansen index mapping (urca)
│   └── pair_config.R         # Pair definitions, loaders, OS analysis text
│
├── data/
│   ├── d-bhp0206.txt         # BHP in-sample (2002–2006)
│   ├── d-vale0206.txt        # VALE in-sample (2002–2006)
│   ├── BHP_OS.csv            # BHP out-of-sample (2007–2023)
│   ├── VALE_OS.csv           # VALE out-of-sample (2007–2023)
│   ├── ko_pep_is.csv         # KO/PEP in-sample (2001–2007)
│   ├── KO_OS.csv             # KO out-of-sample (2008–2023)
│   └── PEP_OS.csv            # PEP out-of-sample (2008–2023)
│
├── reports/
│   ├── bhp-vale-analysis.Rmd   # BHP/VALE validated case study
│   └── ko-pep-educational.Rmd  # KO/PEP failed-cointegration example
│
├── scripts/
│   └── fetch_ko_pep_data.R   # Regenerate KO/PEP CSVs from Yahoo Finance
│
├── tests/
│   └── test_johansen.R       # BHP/VALE r=1 + KO/PEP r=0 assertions
│
└── docs/
    └── DEPLOYMENT.md
```

---

## Key parameters (defaults)

| Pair | γ | μ | IS period | OOS period | Johansen |
|------|---|---|-----------|------------|----------|
| BHP/VALE | 0.717 | 1.829 | 2002–2006 | 2007–2023 | r = 1 ✓ |
| KO/PEP | 0.673 | 0.259 | 2001–2007 | 2008–2023 | r = 0 ✗ |

---

## Upload to GitHub

### 1. Create the remote repository

1. Go to [https://github.com/new](https://github.com/new)
2. Repository name: `pair-trading-vecm` (or your preference)
3. Visibility: **Public** (for portfolio) or Private
4. Do **not** initialize with README (you already have one locally)
5. Click **Create repository**

### 2. Initialize and push from your machine

```bash
cd "/Users/tyau/Desktop/project/Time series/tsay/ch 8 multi/pair trade"

# Initialize git (skip if already a repo)
git init

# Stage project files (.gitignore excludes .venv, rsconnect, knitted artifacts)
git add README.md IMPLEMENTATION_PLAN.md app.R run.R deploy.R .gitignore \
        R/ data/ reports/ scripts/ tests/ docs/

# Verify what will be committed
git status

# First commit
git commit -m "VECM pair-trading Shiny app: BHP/VALE + KO/PEP educational example"

# Link to GitHub (replace with your username)
git remote add origin https://github.com/restinghouse0203/pair-trading-vecm.git

# Push
git branch -M main
git push -u origin main
```

### 3. After publishing

- Add the repo URL to `pair-trading-vecm.yaml` in your career profile
- Update the live demo only when ready: `source("deploy.R")` from R (requires `rsconnect` auth)

### Do not commit

| Path | Reason |
|------|--------|
| `.venv/`, `rsconnect/` | Local env / deployment credentials |
| `reports/*.html`, `reports/*.pdf` | Regenerate from Rmd |
| `.DS_Store`, `.Rproj.user/` | OS / IDE noise |

---

## Known limitations

- BHP/VALE: in-sample Sharpe ~2.2; OOS ~0.05 (static parameters, structural breaks).
- KO/PEP: **not a tradable pair** in this project — educational contrast only.
- Planned: rolling recalibration, Kalman filter — see `IMPLEMENTATION_PLAN.md`.

---

## License & disclaimer

Educational and research use only. Not investment advice.

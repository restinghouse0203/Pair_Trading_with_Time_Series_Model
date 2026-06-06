# VECM Pair-Trading Project — Implementation Plan

Priority-ranked checklist for the BHP/VALE Shiny dashboard, R Markdown reports, and portfolio extensions.  
**Project:** [Pair Trading Analysis: BHP vs VALE](https://tyau0203.shinyapps.io/pair-trading-bhp-vale/)  
**Related:** `pair-trading-vecm.yaml`, `reports/bhp-vale-analysis.Rmd`, `../coke_vs_pepsi/Pair Trading with Time-Series Model (Coke vs Pepsi).Rmd`

---

## Completed — Repository Cleanup (2026-06-05)

- [x] Trimmed project from 30+ scattered files to 12-path layout (see [Recommended GitHub Repository Structure](#recommended-github-repository-structure)).
- [x] Moved data → `data/`, report → `reports/bhp-vale-analysis.Rmd`, tests → `tests/test_johansen.R`.
- [x] Merged `app_simple.R` UI into single `app.R`; removed duplicate launch/deploy scripts.
- [x] Consolidated deployment docs → `docs/DEPLOYMENT.md`; rewrote `README.md`.
- [x] Removed `.venv/`, `ny-ag-acreage-prediction-NISS-project/`, knitted artifacts, summary markdown files.
- [x] Updated `tests/test_johansen.R` with correct urca index mapping (passes: r = 1 for BHP/VALE).

---

## Priority 1 — Stage 1: Core Fixes & Foundation

Critical path. Complete in order; later items depend on earlier ones.

- [x] **Fix Johansen test statistic indexing** (`app.R`, `R/johansen_helpers.R`)
  - Fixed urca index mapping; shared helpers in `R/johansen_helpers.R`.
  - Assertions in `tests/test_johansen.R` (r = 1 for BHP/VALE).

- [x] **Add Portfolio Management / Diversification framing to Rmd introduction**
  - Added to `reports/bhp-vale-analysis.Rmd` after project outline.

- [x] **Remove `hasAdvancedPackages` gate for Johansen test** (`app.R`)
  - Johansen available after data load; VECM conditional on `tsDyn`.
  - VECM spec aligned with Rmd: `include = "const"`.

- [x] **Add Portfolio Management / Diversification framing to Shiny Introduction tab**
  - Added framing paragraph + Relationship Health callout in `app.R`.

- [x] **Verify locally against Rmd reference** *(web deploy deferred)*
  - `Rscript tests/test_johansen.R` passes (trace r=0: 47.77 > 19.96; r≤1: 7.78 < 9.24; γ ≈ 0.718).
  - Deploy to shinyapps.io after manual UI check: `source("deploy.R")`.

- [ ] **Publish to GitHub repo + README**
  - Initialize repo from the trimmed structure below (see [Recommended GitHub Repository Structure](#recommended-github-repository-structure)).
  - README sections: overview, live demo link, local setup, data sources, methodology summary, portfolio/diversification framing, known limitations (static params, OOS degradation).
  - Update `pair-trading-vecm.yaml` with GitHub link once published.
  - Do **not** commit: `.venv/`, `rsconnect/`, knitted `.html`/`.tex` artifacts, unrelated nested projects.

- [x] **Add KO vs PEP pair selector in Shiny**
  - Pair dropdown; data in `data/ko_pep_is.csv`, `KO_OS.csv`, `PEP_OS.csv`.
  - Educational warning in UI; dynamic OS analysis panel; Rmd appendix.

---

## Priority 2 — LaTeX Slides: VECM & Statistical Arbitrage

Presentation deliverable for interviews and project walkthroughs.

- [ ] Create `vecm-stat-arb-slides.tex` from Beamer template (`~/Library/TeXShop/Templates/BeamerTemplate.tex`).
- [ ] Reuse math macros from Rmd header (`amsmath`, `\bm`, theorem environments).
- [ ] **Part A — Motivation (2 slides):** pairs trading intuition; why log prices + cointegration.
- [ ] **Part B — VECM theory (4 slides):** VAR → VECM; α/β interpretation; Johansen rank; BHP/VALE estimated matrix.
- [ ] **Part C — Stat arb strategy (3 slides):** spread definition; entry/exit rules; IS vs OOS honesty slide (2.2 Sharpe → ~0.05 OOS).
- [ ] **Part D — Extensions (2 slides):** rolling/Kalman preview; portfolio monitoring angle (from Stage 1 framing).
- [ ] **Part E — Demo (1 slide):** Shiny dashboard link + screenshots.
- [ ] Export spread and equity-curve plots from Rmd as PDF/PNG for `\includegraphics`.
- [ ] Compile with `xelatex`; add "failure modes" slide (2008, Vale dam disasters).

---

## Priority 3 — Rolling Window & Kalman Filter

Addresses OOS performance degradation from static γ = 0.717, μ = 1.829 (2002–2006 applied to 2007–2023).

- [ ] Implement rolling-window recalibration in BHP/VALE Rmd first (validate before Shiny).
  - Window W = 252 days; re-estimate γ, μ, σ on trailing window; signals use t−1 parameters.
- [ ] Add 3σ stop-loss toggle (close when cointegration assumption likely violated).
- [ ] Implement Kalman filter for dynamic hedge ratio (packages: `FKF`, `KFAS`, or `stats::KalmanRun`).
  - State: γ_t (random walk); observation: BHP_t = μ_t + γ_t · VALE_t + ν_t.
- [ ] Port rolling + Kalman to Shiny with UI toggles and comparison equity curves (Static vs Rolling vs Kalman).
- [ ] Report parameter-stability metrics: std of rolling γ, Kalman gain, rolling Johansen rank over OOS period.
- [ ] Walk-forward evaluation: no look-ahead bias in parameter estimation.

---

## Priority 4 — Multi-Pair Extension & Live Data

Expand beyond two demo pairs; balance flexibility vs shinyapps.io compute limits.

- [ ] Add pair library dropdown with pre-loaded fallbacks: `{BHP–VALE, KO–PEP, XOM–CVX, GLD–GDX}`.
- [ ] Hybrid data loading: `quantmod` fetch on demand → cache in `reactiveValues`; CSV fallback if API fails.
- [ ] Limit interactive fetch to ≤ 5 years; full history only on explicit "Run Backtest" to respect 45s shinyapps.io timeout.
- [ ] Add loading spinner and error handling for Yahoo Finance rate limits.
- [ ] Evaluate bond-ETF pairs (TLT vs IEF) as educational "weak cointegration" example — lower priority than equities.
- [ ] Avoid full n-dimensional VECM for n > 2 in interactive UI; keep pairwise analysis only.

---

## Priority 5 — Relationship Health Monitor (Portfolio Integration)

Operationalize the Stage 1 diversification framing in the dashboard.

- [ ] Add "Relationship Health" tab in Shiny:
  - Rolling 252-day Johansen rank.
  - Rolling half-life of AR(1) on spread.
  - Alert badge when spread > 3σ for N consecutive days.
- [ ] Distinguish **trading signal** (actionable, short horizon) vs **risk flag** (investigation trigger).
- [ ] Optional demo: simple portfolio (e.g. 60% SPY + 20% BHP + 20% VALE) showing how spread alerts would flag pre-2015 Vale risk.
- [ ] Add Relationship Health section to slides and README.

---

## Priority 6 — Codebase Unification & Documentation

- [x] Extract shared Johansen logic into `R/johansen_helpers.R`.
- [ ] Source shared module from `app.R` and both Rmds (app.R done; Rmd pending).
- [ ] Update career YAML bullet b2 after Johansen fix and GitHub publish.
- [ ] Keep `tests/test_johansen.R` as CI-style smoke test before each deploy.

---

## Recommended GitHub Repository Structure

Use this layout when publishing (already applied locally after folder cleanup):

```
pair-trading-vecm/                    # GitHub repo root
├── README.md                         # Overview, quick start, repo map, limitations
├── IMPLEMENTATION_PLAN.md            # Priority-ranked checklist (this file)
├── app.R                             # Shiny app — sole application entry point
├── run.R                             # Local launcher: source("run.R")
├── deploy.R                          # shinyapps.io deploy: source("deploy.R")
├── .gitignore
│
├── R/
│   └── johansen_helpers.R            # Johansen index mapping (urca::ca.jo)
│
├── data/                             # Committed static data (Shiny reads via data/)
│   ├── d-bhp0206.txt                 # BHP in-sample 2002–2006
│   ├── d-vale0206.txt                # VALE in-sample 2002–2006
│   ├── BHP_OS.csv                    # BHP out-of-sample 2007–2023
│   └── VALE_OS.csv                   # VALE out-of-sample 2007–2023
│
├── reports/
│   └── bhp-vale-analysis.Rmd         # Full analysis report (knit locally)
│
├── tests/
│   └── test_johansen.R               # Smoke test: Rscript tests/test_johansen.R
│
└── docs/
    └── DEPLOYMENT.md                 # shinyapps.io setup, packages, troubleshooting
```

### README sections to include at publish time

1. **Title + live demo link** — shinyapps.io URL  
2. **Motivation** — VECM stat arb + portfolio/diversification framing paragraph  
3. **Quick start** — `install.packages(...)`, `source("run.R")`, `Rscript tests/test_johansen.R`  
4. **Repository structure** — tree diagram above  
5. **Methodology summary** — OLS → Johansen → VECM → spread strategy  
6. **Key results** — in-sample vs out-of-sample metrics (honest OOS degradation)  
7. **Data sources** — Tsay textbook files + Yahoo Finance OOS CSVs  
8. **Related work** — link to `coke_vs_pepsi` analysis (separate folder or future monorepo)  
9. **Known limitations & roadmap** — pointer to `IMPLEMENTATION_PLAN.md`  
10. **Disclaimer** — research/educational use only  

### Do not commit

| Path | Reason |
|------|--------|
| `.venv/`, `venv/` | Unrelated Python environment |
| `rsconnect/` | Local deployment credentials |
| `reports/*.html`, `reports/*.pdf` | Knitted artifacts — regenerate locally |
| `.Rproj.user/`, `.DS_Store` | IDE / OS noise |
| Duplicate apps, launch scripts | Removed in cleanup — use `run.R` only |

### Optional future additions (post–Stage 1)

```
pair-trading-vecm/
├── R/
│   └── strategy_functions.R          # Shared spread, Johansen, backtest logic
├── reports/
│   └── ko-pep-analysis.Rmd           # Copy or symlink from ../coke_vs_pepsi/
└── slides/
    └── vecm-stat-arb-slides.tex      # Beamer presentation (Priority 2)
```

### GitHub init commands

```bash
cd pair-trading-vecm
git init
git add README.md IMPLEMENTATION_PLAN.md app.R run.R deploy.R .gitignore \
        data/ reports/ tests/ docs/
git commit -m "Initial commit: VECM pair-trading Shiny app and analysis"
git remote add origin https://github.com/restinghouse0203/pair-trading-vecm.git
git push -u origin main
```

---

## Reference: Johansen Index Fix (Quick Snippet)

```r
n <- length(trace_stats)
idx_r0 <- n          # H0: r = 0  (for 2-var: index 2)
idx_r1 <- n - 1      # H0: r <= 1 (for 2-var: index 1)

# Reject H0: r = 0 when:
trace_stats[idx_r0] > trace_cvals[idx_r0, 2]

# Exactly r = 1 when:
trace_stats[idx_r0] > trace_cvals[idx_r0, 2] &&
  trace_stats[idx_r1] <= trace_cvals[idx_r1, 2]
```

---

## Reference: Portfolio / Diversification Framing (Draft Paragraph)

> Beyond statistical arbitrage, cointegration-based pair monitoring serves as a **relationship health check** for diversified portfolios. While correlation measures short-run co-movement, cointegration implies a stable long-run equilibrium: a linear combination of prices is stationary. When the spread \(w_t = \text{BHP}_t - \gamma \cdot \text{VALE}_t\) persistently breaches \(\mu \pm 3\sigma\), or rolling Johansen tests fail to confirm rank \(r \geq 1\), this may signal a **correlation breakdown** rather than a trading opportunity — for example, idiosyncratic shocks (Vale dam disasters, 2015/2019) that permanently shift the equilibrium. Portfolio managers can use these signals to flag pairs for deeper investigation, reassess diversification assumptions, and reduce exposure before drawdowns accumulate. The out-of-sample degradation of a static-parameter strategy (Sharpe ~0.05 over 2007–2023 vs 2.2 in-sample) illustrates why adaptive monitoring matters as much as entry rules.

---

*Last updated: 2026-06-05*
